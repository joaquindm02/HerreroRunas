extends Control
## Portada: título, menú principal, instrucciones y créditos.

const Tema := preload("res://scripts/ui/tema.gd")
const Overlay := preload("res://scripts/ui/overlay.gd")
const Opciones := preload("res://scripts/ui/opciones.gd")

var _overlay: Control
var _fundido: ColorRect


func _ready() -> void:
	var fondo := TextureRect.new()
	fondo.texture = Juego.fondo("portada")
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(fondo)
	# Oscurecer arriba (título) y a la izquierda (menú), como en la portada de Twine
	for datos in [[Vector2(0, 0), Vector2(0, 1), Vector2(1280, 300), Vector2.ZERO, 0.9],
			[Vector2(0, 0), Vector2(1, 0), Vector2(560, 720), Vector2.ZERO, 0.75]]:
		var g := Gradient.new()
		g.set_color(0, Color(Tema.FONDO, datos[4]))
		g.set_color(1, Color(Tema.FONDO, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = datos[0]
		gt.fill_to = datos[1]
		var r := TextureRect.new()
		r.texture = gt
		r.position = datos[3]
		r.size = datos[2]
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(r)

	var cab := VBoxContainer.new()
	cab.position = Vector2(0, 28)
	cab.size = Vector2(1280, 200)
	cab.add_theme_constant_override("separation", 2)
	add_child(cab)
	var runas := Label.new()
	runas.theme_type_variation = "Runas"
	runas.text = "ᚠ  ᚢ  ᚦ  ᚨ  ᚱ  ᚲ"
	runas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cab.add_child(runas)
	var t := Label.new()
	t.theme_type_variation = "Titulo"
	t.text = "El Herrero de las Runas\ny las Arenas"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cab.add_child(t)
	var sub := Label.new()
	sub.text = "Una aventura interactiva sobre fuego, hierro y destino"
	sub.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 400))
	sub.add_theme_color_override("font_shadow_color", Color.BLACK)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cab.add_child(sub)

	var menu := VBoxContainer.new()
	menu.position = Vector2(70, 296)
	menu.size = Vector2(300, 380)
	menu.add_theme_constant_override("separation", 10)
	add_child(menu)
	var hay := Juego.hay_partida()
	if hay:
		_boton(menu, "Continuar", _continuar).grab_focus()
	var nueva := _boton(menu, "Nueva partida", _nueva)
	if not hay:
		nueva.grab_focus()
	_boton(menu, "Instrucciones", _instrucciones)
	_boton(menu, "Opciones", _opciones)
	_boton(menu, "Créditos", _creditos)
	if OS.get_name() != "Web":
		_boton(menu, "Salir", func(): get_tree().quit())

	var cred := Label.new()
	cred.theme_type_variation = "Apagado"
	cred.text = "Diego Herrera A · Joaquín Domínguez · César Balladares  —  Creación de Videojuegos"
	cred.position = Vector2(0, 680)
	cred.size = Vector2(1270, 30)
	cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cred.add_theme_color_override("font_shadow_color", Color.BLACK)
	add_child(cred)

	_fundido = ColorRect.new()
	_fundido.color = Tema.FONDO
	_fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fundido)
	create_tween().tween_property(_fundido, "color:a", 0.0, 1.0)
	var a: Dictionary = Juego.mundo.get("audio", {}).get("titulo", {"musica": "music.mp3", "ambiente": {}})
	Audio.ambientar(a.get("musica", ""), a.get("ambiente", {}), 1.0)


func _boton(padre: Node, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(300, 56)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


## Antes de empezar, se elige la dificultad de los minijuegos.
func _nueva() -> void:
	if _saliendo or _overlay != null:
		return
	var o := Overlay.new()
	o.titulo("Nueva partida")
	var l := Label.new()
	l.text = "¿Qué tan duros quieres los minijuegos?"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o.contenido.add_child(l)
	var primero: Button = null
	for nivel in Juego.DIFICULTADES:
		var b := o.boton(Juego.NOMBRES_DIFICULTAD[nivel], func():
			Juego.poner_dificultad(nivel)
			o.cerrar()
			_empezar_partida())
		b.custom_minimum_size = Vector2(560, 50)
		b.tooltip_text = Juego.DESC_DIFICULTAD[nivel]
		var d := Label.new()
		d.theme_type_variation = "Apagado"
		d.add_theme_font_size_override("font_size", 18)
		d.text = Juego.DESC_DIFICULTAD[nivel]
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		o.contenido.add_child(d)
		if nivel == Juego.dificultad():
			primero = b
	var nota := Label.new()
	nota.theme_type_variation = "Apagado"
	nota.add_theme_font_size_override("font_size", 18)
	nota.text = "Puedes cambiarla cuando quieras en Opciones o en el menú Esc."
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o.contenido.add_child(nota)
	o.boton("Volver", o.cerrar).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if primero:
		primero.call_deferred("grab_focus")
	_abrir(o)


func _empezar_partida() -> void:
	if _saliendo:
		return
	Juego.reiniciar()
	Juego.borrar_partida()
	_ir_a_la_novela()


func _continuar() -> void:
	if _saliendo:
		return
	Juego.cargar()
	_ir_a_la_novela()


var _saliendo := false


func _ir_a_la_novela() -> void:
	if _saliendo:
		return
	_saliendo = true
	Audio.parar_todo(0.8)
	_fundido.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fundido, "color:a", 1.0, 0.8)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/novela.tscn")


func _abrir(o: Control) -> void:
	_overlay = o
	add_child(o)
	move_child(o, _fundido.get_index())
	o.cerrado.connect(func():
		o.queue_free()
		_overlay = null)


func _instrucciones() -> void:
	var o := Overlay.new()
	o.titulo("Cómo jugar")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	o.contenido.add_child(h)
	var img := TextureRect.new()
	img.texture = Juego.retrato("asvald")
	img.custom_minimum_size = Vector2(192, 192)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(img)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(720, 0)
	r.add_theme_font_size_override("normal_font_size", 21)
	r.add_theme_font_size_override("bold_font_size", 21)
	r.text = """Eres [b]Asvald[/b], herrero de una aldea vikinga del norte. Los sueños anuncian el fin del mundo, y quizás seas tú quien deba detenerlo.

[color=#e0803a]•[/color] [b]Lee y elige.[/b] Clic, Espacio o Enter para avanzar el texto. Al final de cada escena elige qué hace Asvald (también con las teclas 1, 2...).
[color=#e0803a]•[/color] [b]El sonido de espada[/b] marca una decisión importante.
[color=#e0803a]•[/color] [b]Minijuegos.[/b] En los momentos clave tendrás que forjar, recordar, navegar, rastrear, leer las estrellas, curar, traducir, abrir mecanismos, pelear y defender tu aldea. Si fallas, reintentas sin castigo. Su dificultad (Fácil, Normal o Difícil) se elige al empezar y se cambia en Opciones.
[color=#e0803a]•[/color] [b]Puedes perder.[/b] Hay varios finales de derrota y tres de victoria, según tus decisiones y los aliados que reúnas.
[color=#e0803a]•[/color] [b]Inventario (I).[/b] Objetos y compañeros que reúnes en el viaje. Tus aliados te dan ventajas en algunos minijuegos.
[color=#e0803a]•[/color] [b]Menú (Esc).[/b] Volumen y velocidad del texto. La partida se guarda sola.
[color=#e0803a]•[/color] [b]Pantalla completa (F11 o Alt+Enter)[/b], en cualquier momento.

[i][color=#a8998a]Un consejo del sabio Ralf: el mundo es más grande que nuestra aldea.[/color][/i]"""
	h.add_child(r)
	o.boton("Cerrar", o.cerrar).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_abrir(o)


func _opciones() -> void:
	var o := Overlay.new()
	o.titulo("Opciones")
	Opciones.agregar(o.contenido)
	var b := o.boton("Cerrar", o.cerrar)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.call_deferred("grab_focus")
	_abrir(o)


func _creditos() -> void:
	var o := Overlay.new()
	o.titulo("Créditos")
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.custom_minimum_size = Vector2(760, 0)
	r.add_theme_font_size_override("normal_font_size", 21)
	r.add_theme_font_size_override("bold_font_size", 21)
	r.text = """[center][b]Historia, diseño y arte original[/b]
Diego Herrera A · Joaquín Domínguez · César Balladares
Ramo Creación de Videojuegos

[b]Motor[/b]
Godot Engine (licencia MIT)

[b]Tipografías[/b] (SIL Open Font License)
Alegreya (Juan Pablo del Peral, Huerta Tipográfica) · Cinzel (Natanael Gama) · Noto Sans Runic (Google)

[b]Música y sonidos[/b]
[color=#a8998a][PENDIENTE: completar fuentes y licencias de los audios del repositorio][/color]

[b]Fondos de escena, retratos secundarios y arte de los minijuegos[/b]
Generados con IA (ChatGPT) a partir del arte original y convertidos a pixel art[/center]"""
	o.contenido.add_child(r)
	o.boton("Cerrar", o.cerrar).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_abrir(o)
