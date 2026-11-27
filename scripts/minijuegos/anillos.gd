extends Minijuego
## EL MECANISMO DE LA TABLA: alinea la runa dorada de cada anillo con la marca.
## Algunos anillos están unidos: al girar uno, arrastra al siguiente.
## params: anillos (2-4), mezcla (movimientos aleatorios), ayudante ("aisha" / "calipso")

const SECTORES := 8
const RUNAS := ["ᚠ", "ᚢ", "ᚦ", "ᚨ", "ᚱ", "ᚲ", "ᚷ", "ᚹ", "ᚺ", "ᚾ", "ᛁ", "ᛃ", "ᛇ", "ᛈ", "ᛉ", "ᛊ", "ᛏ", "ᛒ", "ᛖ", "ᛗ", "ᛚ", "ᛜ", "ᛞ", "ᛟ"]
const CENTRO := Vector2(640, 400)
const FONDO := "res://assets/minijuegos/mj_anillos.png"

var n_anillos := 3
var pos: Array = []          # paso actual de cada anillo (0 = alineado)
var angulo_visual: Array = []
var radios: Array = []
## Grosor de cada anillo: más delgado con 4 anillos para que el interior no quede diminuto
var ancho_banda := 64.0
var runas: Array = []        # runas de cada anillo
var enlaces: Dictionary = {} # anillo -> [[otro, signo]]
var seleccionado := 0
var movimientos := 0
var _resuelto := 0.0
var _tiempo := 0.0
var _fuente_runas: Font


func _ready() -> void:
	_fuente_runas = Tema.FUENTE_RUNAS
	precargar(FONDO)
	n_anillos = clampi(int(param("anillos", 3)), 2, 4)
	ancho_banda = 64.0 if n_anillos <= 3 else 54.0
	precargar_retratos([param("ayudante", "aisha")])
	for i in n_anillos:
		radios.append(280.0 - i * (ancho_banda + 6.0))
		var r := []
		var mezcla := RUNAS.duplicate()
		mezcla.shuffle()
		for k in SECTORES:
			r.append(mezcla[k])
		runas.append(r)
		pos.append(0)
		angulo_visual.append(0.0)
		enlaces[i] = []
	# Cada anillo arrastra al siguiente (alternando el sentido)
	for i in n_anillos - 1:
		enlaces[i].append([i + 1, 1 if i % 2 == 0 else -1])
	# Mezclar desde el estado resuelto: siempre tiene solución
	var veces := int(param("mezcla", 6))
	while _resuelto_logico():
		for k in veces:
			_girar(_rng.randi_range(0, n_anillos - 1), 1 if _rng.randf() < 0.5 else -1, false)
	for i in n_anillos:
		angulo_visual[i] = _angulo_objetivo(i)


func texto_controles() -> String:
	return "Controles: clic izquierdo / derecho sobre un anillo para girarlo, o ↑ ↓ para elegir anillo y ← → para girar."


func texto_bonus() -> String:
	if param("ayudante", "") == "aisha":
		return "Con sus dedos de seda, Aisha te muestra qué anillos están unidos."
	return ""


func _angulo_objetivo(i: int) -> float:
	return pos[i] * TAU / SECTORES


func _girar(i: int, signo: int, animar := true) -> void:
	pos[i] = posmod(pos[i] + signo, SECTORES)
	for e in enlaces[i]:
		pos[e[0]] = posmod(pos[e[0]] + signo * e[1], SECTORES)
	if animar:
		movimientos += 1
		Audio.sonar("clang.ogg", 0.35, 1.6 + i * 0.15)
		if _resuelto_logico():
			_resuelto = 0.001
			Audio.sonar("sword_cut.mp3", 0.6, 0.9)
			var quien := "Aisha" if param("ayudante", "aisha") == "aisha" else "Calipso"
			ganar("Con un clic suave, la tabla se abre: dentro hay un mapa. %d movimientos. %s sonríe." % [movimientos, quien])


func _resuelto_logico() -> bool:
	for v in pos:
		if v != 0:
			return false
	return true


func _process(delta: float) -> void:
	_tiempo += delta
	for i in n_anillos:
		# girar por el camino más corto hacia el objetivo
		var objetivo := _angulo_objetivo(i)
		var dif := wrapf(objetivo - angulo_visual[i], -PI, PI)
		angulo_visual[i] += dif * minf(delta * 12.0, 1.0)
	if _resuelto > 0:
		_resuelto += delta
	queue_redraw()


func _anillo_en(p2: Vector2) -> int:
	var d := p2.distance_to(CENTRO)
	for i in n_anillos:
		if d <= radios[i] and d > radios[i] - ancho_banda:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if not activo:
		return
	if event is InputEventMouseButton and event.pressed:
		var i := _anillo_en(event.position)
		if i == -1:
			return
		accept_event()
		seleccionado = i
		match event.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_UP:
				_girar(i, 1)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_DOWN:
				_girar(i, -1)


func _unhandled_input(event: InputEvent) -> void:
	if not activo:
		return
	if event.is_action_pressed("ui_up"):
		seleccionado = posmod(seleccionado - 1, n_anillos)
	elif event.is_action_pressed("ui_down"):
		seleccionado = posmod(seleccionado + 1, n_anillos)
	elif event.is_action_pressed("ui_right"):
		_girar(seleccionado, 1)
	elif event.is_action_pressed("ui_left"):
		_girar(seleccionado, -1)
	else:
		return
	get_viewport().set_input_as_handled()


func _draw() -> void:
	dibujar_fondo(FONDO, 0.2)
	# Tabla de metal
	draw_circle(CENTRO, 320, Color("#4a3a2a"))
	draw_circle(CENTRO, 312, Color("#6a5236"))
	draw_arc(CENTRO, 300, 0, TAU, 96, Color("#8a6a44"), 3)
	var brillo_final := clampf(_resuelto * 2.0, 0.0, 1.0)
	for i in n_anillos:
		var r_ext: float = radios[i]
		var r_int := r_ext - ancho_banda
		var sel := i == seleccionado and activo
		var base := Color("#5a4630").lerp(Color("#7a5e3c"), float(i) / n_anillos)
		draw_circle(CENTRO, r_ext, base.lightened(0.08 if sel else 0.0))
		draw_arc(CENTRO, r_ext, 0, TAU, 96, Tema.ACENTO_CLARO if sel else Color("#2a1e14"), 4 if sel else 3)
		draw_circle(CENTRO, r_int, Color("#3a2c1e"))
		for k in SECTORES:
			var a: float = angulo_visual[i] + k * TAU / SECTORES - PI / 2.0
			var dir := Vector2(cos(a), sin(a))
			var radial_a := a + PI / SECTORES
			draw_line(CENTRO + Vector2(cos(radial_a), sin(radial_a)) * r_int, CENTRO + Vector2(cos(radial_a), sin(radial_a)) * r_ext, Color("#2a1e14"), 2)
			var es_clave := k == 0
			var col := Color("#ffd27a") if es_clave else Color("#d8c8a8", 0.75)
			if brillo_final > 0:
				col = col.lerp(Color("#fff2c0"), brillo_final)
			var p2 := CENTRO + dir * (r_ext - ancho_banda / 2.0)
			draw_set_transform(p2, a + PI / 2.0)
			if es_clave:
				draw_circle(Vector2.ZERO, 22, Color(1, 0.7, 0.2, 0.25 + 0.1 * sin(_tiempo * 4)))
			draw_string(_fuente_runas, Vector2(-20, 12), runas[i][k], HORIZONTAL_ALIGNMENT_CENTER, 40, 34, col)
			draw_set_transform(Vector2.ZERO)
	# Centro
	draw_circle(CENTRO, radios[n_anillos - 1] - ancho_banda, Color("#2a1e14"))
	draw_circle(CENTRO, 30, Color("#8a6a44"))
	# Marca superior
	var y_marca: float = CENTRO.y - radios[0] - 18
	draw_colored_polygon(PackedVector2Array([Vector2(CENTRO.x - 18, y_marca - 22), Vector2(CENTRO.x + 18, y_marca - 22), Vector2(CENTRO.x, y_marca + 6)]), Tema.ACENTO)
	if brillo_final > 0:
		draw_rect(Rect2(CENTRO.x - 3, y_marca, 6, radios[0] - 40), Color(1, 0.85, 0.5, 0.5 * brillo_final))
	# Pista de los enlaces
	var mostrar_enlaces: bool = param("ayudante", "") == "aisha" or movimientos >= 4
	if mostrar_enlaces:
		for i in enlaces:
			for e in enlaces[i]:
				var y1: float = CENTRO.y + radios[i] - ancho_banda / 2.0
				var y2: float = CENTRO.y + radios[e[0]] - ancho_banda / 2.0
				var x := CENTRO.x + 360
				draw_line(Vector2(x, y1), Vector2(x, y2), Color("#ffd27a", 0.7), 3)
				draw_circle(Vector2(x, y1), 6, Color("#ffd27a"))
				draw_circle(Vector2(x, y2), 6, Color("#ffd27a"))
				draw_rect(Rect2(x + 8, (y1 + y2) / 2 - 12, 104, 28), Color(Tema.FONDO, 0.8))
				texto(Vector2(x + 14, (y1 + y2) / 2 + 8), "arrastra " + ("→" if e[1] > 0 else "←"), 18, Color("#ffd27a"))
	# HUD
	dibujar_franja_titulo()
	texto(Vector2(940, 42), "Movimientos: %d" % movimientos, 22, Tema.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	var ayudante: String = param("ayudante", "aisha")
	var tex := retrato(ayudante)
	if tex:
		draw_texture_rect(tex, Rect2(40, 520, 140, 140), false)
		draw_rect(Rect2(40, 520, 140, 140), Tema.BORDE, false, 3)
		var frase := "«Gira el de afuera primero...»" if ayudante == "aisha" else "«Creo que... uno mueve al otro.»"
		if movimientos < 4 and ayudante == "calipso":
			frase = "«Déjame intentarlo...»"
		draw_rect(Rect2(30, 664, 330, 38), Color(Tema.FONDO, 0.8))
		texto(Vector2(40, 690), frase, 20, Tema.TEXTO)
