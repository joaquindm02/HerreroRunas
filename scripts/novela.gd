extends Control
## Novela visual: muestra los pasajes de la historia página por página,
## con fondo, retrato y nombre de quien habla, opciones y minijuegos.

const Tema := preload("res://scripts/ui/tema.gd")
const Host := preload("res://scripts/minijuegos/host.gd")
const PanelInventario := preload("res://scripts/ui/inventario.gd")
const MenuPausa := preload("res://scripts/ui/pausa.gd")

@onready var fondo_a: TextureRect = %FondoA
@onready var fondo_b: TextureRect = %FondoB
@onready var sombra: TextureRect = %Sombra
@onready var etiqueta_fase: Label = %Fase
@onready var boton_inventario: Button = %BotonInventario
@onready var boton_menu: Button = %BotonMenu
@onready var opciones: VBoxContainer = %Opciones
@onready var caja: PanelContainer = %Caja
@onready var marco: PanelContainer = %Marco
@onready var retrato: TextureRect = %Retrato
@onready var nombre: Label = %Nombre
@onready var texto: RichTextLabel = %Texto
@onready var indicador: Label = %Indicador
@onready var avisos: VBoxContainer = %Avisos
@onready var capa: Control = %Capa
@onready var fundido: ColorRect = %Fundido

var pasaje := ""
var datos: Dictionary = {}
var paginas: Array = []
var links: Array = []
var pendientes: Array = []   # minijuegos del pasaje {indice, cfg, hecho}
var indice := 0
var escribiendo := false
var ocupado := true          # transición, minijuego u overlay abierto
var fondo_actual := ""
var _tween_texto: Tween
var _overlay: Control
var _anuncios_pendientes: Callable


func _ready() -> void:
	# Degradado inferior para que el texto se lea bien sobre cualquier fondo
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.04, 0.03, 0.03, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	sombra.texture = gt
	caja.add_theme_stylebox_override("panel", Tema.caja(Color(Tema.PANEL, 0.93), Tema.BORDE, 2, 10, 22))
	marco.add_theme_stylebox_override("panel", Tema.caja(Tema.FONDO, Tema.ACENTO, 2, 4, 2))
	# Contorno para que el indicador de fase se lea sobre fondos claros
	etiqueta_fase.add_theme_constant_override("outline_size", 6)
	etiqueta_fase.add_theme_color_override("font_outline_color", Color(Tema.FONDO, 0.9))
	etiqueta_fase.add_theme_color_override("font_color", Tema.TEXTO)
	boton_inventario.pressed.connect(abrir_inventario)
	boton_menu.pressed.connect(abrir_menu)
	Juego.inventario_cambiado.connect(_actualizar_boton_inventario)
	opciones.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texto.text = ""
	_actualizar_boton_inventario()
	var t := create_tween()
	t.tween_property(fundido, "color:a", 0.0, 0.8)
	var destino := Juego.pasaje_actual if Juego.pasaje_actual != "" else Juego.inicio
	ir_a(destino)


# ============================================================ flujo de pasajes

func ir_a(nombre_pasaje: String) -> void:
	if not Juego.pasajes.has(nombre_pasaje):
		push_error("Pasaje inexistente: " + nombre_pasaje)
		return
	ocupado = true
	_limpiar_opciones()
	# Limpiar la caja para que no quede el texto de la escena anterior
	if _tween_texto:
		_tween_texto.kill()
	texto.text = ""
	nombre.hide()
	marco.hide()
	indicador.modulate.a = 0.0
	pasaje = nombre_pasaje
	var info: Dictionary = Juego.pasajes[pasaje]
	var cambios := Juego.entrar(pasaje)
	datos = Juego.evaluar(pasaje)
	if datos["perder"]:
		Audio.ambientar("", {}, 0.4)
		Audio.sonar("boom.mp3")
	else:
		_ambientar_escena()
	Audio.ejecutar(datos["sonidos"])
	if not datos["perder"] and datos["links"].size() >= 2:
		Juego.ultima_decision = pasaje

	_cambiar_fondo(info.get("fondo", ""))
	var fase := int(info.get("fase", 0))
	etiqueta_fase.text = "Fase %d · %s" % [fase, info.get("fase_nombre", "")]
	var cambio_fase := fase != Juego.fase_actual
	Juego.fase_actual = fase
	# En una derrota se guarda la última decisión: «Continuar» te deja ahí.
	Juego.guardar(Juego.ultima_decision if datos["perder"] else "")

	paginas = datos["paginas"]
	links = datos["links"]
	pendientes = []
	for m in Juego.minijuegos_de(pasaje, paginas):
		m["hecho"] = false
		pendientes.append(m)
	indice = 0
	# Si un minijuego empieza apenas se entra a la escena, el letrero de fase y
	# los avisos de inventario esperan a que termine (si no, quedan tapados).
	var anuncios := func():
		var retraso := 0.6
		if cambio_fase:
			_mostrar_banner_fase(fase, info.get("fase_nombre", ""))
			retraso = 3.0
		_mostrar_avisos(cambios, retraso)
	if pendientes.any(func(m): return m["indice"] == 0):
		_anuncios_pendientes = anuncios
	else:
		anuncios.call()
	await get_tree().create_timer(0.3).timeout
	ocupado = false
	_mostrar_pagina()


func _mostrar_pagina() -> void:
	for m in pendientes:
		if not m["hecho"] and m["indice"] == indice:
			m["hecho"] = true
			_lanzar_minijuego(m["cfg"])
			return
	if indice >= paginas.size():
		_mostrar_opciones()
		return
	caja.show()
	var pg: Dictionary = paginas[indice]
	var quien: String = pg["hablante"]
	if quien != "":
		nombre.text = Juego.nombre_personaje(quien)
		nombre.show()
		var tex := Juego.retrato(quien)
		retrato.texture = tex
		marco.visible = tex != null
	else:
		nombre.hide()
		marco.hide()
	texto.text = pg["texto"]
	texto.visible_ratio = 0.0
	indicador.modulate.a = 0.0
	escribiendo = true
	if _tween_texto:
		_tween_texto.kill()
	var chars := texto.get_total_character_count()
	_tween_texto = create_tween()
	_tween_texto.tween_property(texto, "visible_ratio", 1.0, chars / float(Juego.opciones["velocidad_texto"]))
	_tween_texto.tween_callback(_fin_escritura)


func _fin_escritura() -> void:
	escribiendo = false
	texto.visible_ratio = 1.0
	var t := create_tween().set_loops()
	t.tween_property(indicador, "modulate:a", 1.0, 0.5)
	t.tween_property(indicador, "modulate:a", 0.35, 0.5)
	_tween_texto = t


func avanzar() -> void:
	if ocupado or _overlay != null:
		return
	if escribiendo:
		if _tween_texto:
			_tween_texto.kill()
		_fin_escritura()
		return
	if indice < paginas.size():
		indice += 1
		_mostrar_pagina()


func _mostrar_opciones() -> void:
	_limpiar_opciones()
	indicador.modulate.a = 0.0
	if _tween_texto:
		_tween_texto.kill()
	# [texto, acción, color]
	var lista := []
	if datos["perder"] and Juego.ultima_decision != "" and Juego.ultima_decision != pasaje:
		lista.append(["Volver a la última decisión: «%s»" % Juego.ultima_decision,
				_elegir.bind(Juego.ultima_decision), Tema.ACENTO_CLARO])
	for l in links:
		lista.append([l["text"], _elegir.bind(l["to"]), Tema.MALO if datos["perder"] else Color(0, 0, 0, 0)])
	if datos["ganar"] or datos["perder"]:
		lista.append(["Volver a la portada", _volver_al_titulo, Color(0, 0, 0, 0)])
	for i in lista.size():
		var b := Button.new()
		b.text = "%d.  %s" % [i + 1, lista[i][0]]
		b.custom_minimum_size = Vector2(0, 54)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if lista[i][2].a > 0:
			b.add_theme_color_override("font_color", lista[i][2])
		b.pressed.connect(lista[i][1])
		opciones.add_child(b)
	# Las opciones aparecen deshabilitadas un instante y sin preseleccionar: si el
	# jugador venía apretando Espacio para pasar el texto, no elige sin querer.
	for i in opciones.get_child_count():
		var b: Button = opciones.get_child(i)
		b.modulate.a = 0.0
		b.disabled = true
		b.focus_mode = Control.FOCUS_ALL
		create_tween().tween_property(b, "modulate:a", 1.0, 0.25).set_delay(0.08 * i)
	await get_tree().create_timer(0.45).timeout
	for b in opciones.get_children():
		if is_instance_valid(b):
			b.disabled = false


func _limpiar_opciones() -> void:
	for b in opciones.get_children():
		b.queue_free()


func _elegir(destino: String) -> void:
	if ocupado:
		return
	if datos.get("decision", false):
		Audio.sonar("sword_cut.mp3", 0.7)
	ir_a(destino)


# ============================================================ minijuegos

func _lanzar_minijuego(cfg: Dictionary) -> void:
	ocupado = true
	var t := create_tween()
	t.tween_property(caja, "modulate:a", 0.0, 0.25)
	await t.finished
	caja.hide()
	caja.modulate.a = 1.0
	var p: Dictionary = Juego.params_minijuego(cfg)
	p["aliados"] = Juego.numero_companeros()
	p["vars"] = Juego.vars.duplicate()
	p["inv"] = Juego.inv.duplicate()
	var lista := []
	for id in Juego.COMPANEROS:
		if Juego.vars.get(id, false):
			lista.append(id)
	p["lista_aliados"] = lista
	if cfg.has("audio"):
		Audio.ambientar(cfg["audio"].get("musica", ""), cfg["audio"].get("ambiente", {}), 0.8)
	var host := Host.new()
	capa.add_child(host)
	host.modulate.a = 0.0
	create_tween().tween_property(host, "modulate:a", 1.0, 0.3)
	host.iniciar(cfg["juego"], p, cfg)
	await host.completado
	host.queue_free()
	Juego.marcar_minijuego_superado(cfg)
	if cfg.has("audio"):
		_ambientar_escena()
	ocupado = false
	if _anuncios_pendientes.is_valid():
		_anuncios_pendientes.call()
		_anuncios_pendientes = Callable()
	_mostrar_pagina()


func _ambientar_escena() -> void:
	var a := Juego.audio_de(pasaje)
	Audio.ambientar(a["musica"], a["ambiente"])


# ============================================================ fondo, avisos, banner

func _cambiar_fondo(id: String) -> void:
	if id == fondo_actual or id == "":
		return
	fondo_actual = id
	var tex := Juego.fondo(id)
	if fondo_a.texture == null:
		fondo_a.texture = tex
		return
	fondo_b.texture = tex
	fondo_b.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(fondo_b, "modulate:a", 1.0, 0.8)
	t.tween_callback(func():
		fondo_a.texture = tex
		fondo_b.modulate.a = 0.0)


func _mostrar_avisos(cambios: Dictionary, retraso: float) -> void:
	var lista := []
	for id in cambios["nuevos"]:
		lista.append([Juego.icono_objeto(id), "Obtienes: [b]%s[/b]" % Juego.nombre_objeto(id), false])
	for id in cambios["perdidos"]:
		lista.append([Juego.icono_objeto(id), "Pierdes: [b]%s[/b]" % Juego.nombre_objeto(id), true])
	for id in cambios["se_unen"]:
		lista.append([Juego.retrato(id), "[b]%s[/b] se une al viaje" % Juego.nombre_personaje(id), false])
	for id in cambios["se_van"]:
		lista.append([Juego.retrato(id), "[b]%s[/b] ya no está de tu lado" % Juego.nombre_personaje(id), true])
	for i in lista.size():
		_aviso(lista[i][0], lista[i][1], lista[i][2], retraso + i * 0.5)


func _aviso(icono: Texture2D, bbcode: String, malo: bool, retraso: float) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", Tema.caja(Tema.PANEL, Tema.MALO if malo else Tema.ACENTO, 2, 6, 10))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	panel.add_child(h)
	var img := TextureRect.new()
	img.texture = icono
	img.custom_minimum_size = Vector2(48, 48)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(img)
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text = bbcode
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	panel.modulate.a = 0.0
	avisos.add_child(panel)
	var t := panel.create_tween()
	t.tween_interval(retraso)
	t.tween_property(panel, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.2)
	t.tween_property(panel, "modulate:a", 0.0, 0.5)
	t.tween_callback(panel.queue_free)


func _mostrar_banner_fase(fase: int, titulo: String) -> void:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	v.offset_top = 130.0
	v.offset_bottom = 330.0
	var runas := Label.new()
	runas.theme_type_variation = "Runas"
	runas.text = "ᚠ ᚢ ᚦ ᚨ ᚱ ᚲ"
	runas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(runas)
	var l1 := Label.new()
	l1.theme_type_variation = "Subtitulo"
	l1.text = "Fase %d" % fase
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l1)
	var l2 := Label.new()
	l2.theme_type_variation = "Titulo"
	l2.add_theme_font_size_override("font_size", 46)
	l2.text = titulo
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l2)
	add_child(v)
	move_child(v, capa.get_index())
	v.modulate.a = 0.0
	var t := v.create_tween()
	t.tween_property(v, "modulate:a", 1.0, 0.6)
	t.tween_interval(1.6)
	t.tween_property(v, "modulate:a", 0.0, 0.8)
	t.tween_callback(v.queue_free)


func _actualizar_boton_inventario() -> void:
	boton_inventario.text = "Inventario (%d)" % (Juego.inv.size() + Juego.aliados.size())


# ============================================================ overlays

func abrir_inventario() -> void:
	if _overlay != null:
		return
	_overlay = PanelInventario.new()
	capa.add_child(_overlay)
	_overlay.cerrado.connect(_cerrar_overlay)


func abrir_menu() -> void:
	if _overlay != null:
		return
	_overlay = MenuPausa.new()
	capa.add_child(_overlay)
	_overlay.cerrado.connect(_cerrar_overlay)
	_overlay.salir_al_titulo.connect(_volver_al_titulo)


func _cerrar_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
	_overlay = null


var _saliendo := false


func _volver_al_titulo() -> void:
	if _saliendo:
		return
	_saliendo = true
	ocupado = true
	get_tree().paused = false
	Audio.parar_todo(0.6)
	var t := create_tween()
	t.tween_property(fundido, "color:a", 1.0, 0.5)
	await t.finished
	Juego.pasaje_actual = ""
	get_tree().change_scene_to_file("res://scenes/titulo.tscn")


# ============================================================ entrada

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		avanzar()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if _overlay == null:
			abrir_menu()
		get_viewport().set_input_as_handled()
		return
	if _overlay != null or ocupado:
		return
	if event.keycode in [KEY_UP, KEY_DOWN] and opciones.get_child_count() > 0 and get_viewport().gui_get_focus_owner() == null:
		(opciones.get_child(0) as Button).grab_focus()
	elif event.keycode == KEY_I:
		abrir_inventario()
	elif event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and opciones.get_child_count() == 0:
		avanzar()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9 and indice >= paginas.size():
		var i: int = event.keycode - KEY_1
		if i < opciones.get_child_count():
			var b: Button = opciones.get_child(i)
			if not b.disabled:
				b.pressed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
