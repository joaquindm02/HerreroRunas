extends Minijuego
## LA VISIÓN: Asvald le cuenta a Ralf su pesadilla en el orden en que la vio.
## Las piedras rúnicas se encienden en secuencia; el jugador la repite. Cada
## ronda la secuencia crece en uno.
## params: runas (piedras, 3-8), rondas (rondas para ganar), velocidad (segundos
##         que dura encendida cada piedra), errores (equivocaciones permitidas + 1),
##         repetir (true: tras un error se repite la misma secuencia; false: una nueva)

const RUNAS := ["ᚠ", "ᚱ", "ᚦ", "ᚨ", "ᚷ", "ᛟ", "ᛉ", "ᛞ"]
const VISIONES := ["Ciudades extrañas", "El cielo rojo", "Templos que caen", "La aldea en llamas",
		"Un martillo", "El mar furioso", "Lobos en la nieve", "Un sol que se apaga"]
const COLORES := [Color("#e0803a"), Color("#c0503a"), Color("#d8b050"), Color("#e86a30"),
		Color("#8a9ab0"), Color("#5a8ab0"), Color("#b8c0c8"), Color("#a07ad0")]
## Escala mayor: cada piedra suena con una nota distinta
const NOTAS := [1.0, 1.12, 1.26, 1.33, 1.5, 1.68, 1.89, 2.0]
const CENTRO := Vector2(640, 380)

var n_runas := 4
var rondas := 4
var velocidad := 0.8
var errores_max := 3
var repetir := true

var secuencia: Array = []
var ronda := 1
var errores := 0
var entrada := 0             # cuántas piedras de la secuencia ya repitió el jugador
var estado := "pausa"        # pausa / mostrando / turno
var _t := 0.0
var _paso := 0
var _encendida := -1
var _brillo: Array = []
var _hover := -1
var _aviso := ""
var _aviso_t := 0.0
var _tiempo := 0.0


func _ready() -> void:
	n_runas = clampi(int(param("runas", 4)), 3, RUNAS.size())
	rondas = maxi(1, int(param("rondas", 4)))
	velocidad = float(param("velocidad", 0.8))
	errores_max = maxi(1, int(param("errores", 3)))
	repetir = bool(param("repetir", true))
	precargar_retratos(["ralf"])
	for i in n_runas:
		_brillo.append(0.0)


func texto_controles() -> String:
	return "Controles: clic sobre las piedras o teclas 1 a %d. Mira el orden en que se encienden y repítelo. Son %d rondas; puedes equivocarte %d veces." % [n_runas, rondas, errores_max - 1]


func _comenzar() -> void:
	_nueva_secuencia()
	_mostrar(1.0)


func _nueva_secuencia() -> void:
	secuencia = []
	for i in rondas + 1:
		secuencia.append(_rng.randi_range(0, n_runas - 1))


func _largo() -> int:
	return ronda + 1


func _mostrar(espera: float) -> void:
	estado = "pausa"
	entrada = 0
	_t = -espera
	_paso = -1
	_encendida = -1


func _pos_piedra(i: int) -> Vector2:
	# En semicírculo alrededor del fuego de Ralf
	var a := lerpf(PI * 1.1, PI * 1.9, float(i) / maxf(1.0, n_runas - 1.0))
	return CENTRO + Vector2(cos(a) * 400.0, sin(a) * 230.0 + 200.0)


func _process(delta: float) -> void:
	_tiempo += delta
	aplicar_sacudida(delta)
	_aviso_t = maxf(0.0, _aviso_t - delta)
	for i in _brillo.size():
		_brillo[i] = maxf(0.0, _brillo[i] - delta * 3.0)
	if activo and estado != "turno":
		_t += delta
		if _t >= 0.0:
			estado = "mostrando"
			var ciclo := velocidad * 1.35   # encendida + un hueco para distinguir repeticiones
			var paso := floori(_t / ciclo)
			if paso >= _largo():
				estado = "turno"
				_encendida = -1
				_avisar("Tu turno: cuéntale a Ralf lo que viste.")
			elif fmod(_t, ciclo) < velocidad:
				if paso != _paso:
					_paso = paso
					_encender(secuencia[paso])
				if _encendida >= 0:
					_brillo[_encendida] = 1.0
			else:
				_encendida = -1
	queue_redraw()


func _encender(i: int) -> void:
	_encendida = i
	_brillo[i] = 1.0
	Audio.sonar("clang.ogg", 0.45, NOTAS[i])


func _elegir(i: int) -> void:
	if not activo or estado != "turno" or i < 0 or i >= n_runas:
		return
	_brillo[i] = 1.0
	Audio.sonar("clang.ogg", 0.45, NOTAS[i])
	if secuencia[entrada] == i:
		entrada += 1
		if entrada >= _largo():
			if ronda >= rondas:
				ganar("Ralf escucha en silencio hasta la última imagen. Cuando terminas, te mira fijamente.")
				return
			ronda += 1
			_avisar("Ralf asiente. «Sigue... ¿qué más viste?»")
			_mostrar(1.0)
	else:
		errores += 1
		sacudir(10.0)
		Audio.sonar("crash.ogg", 0.5, 0.8)
		if errores >= errores_max:
			perder("Las imágenes se mezclan en tu cabeza. Ralf te pide que cierres los ojos y lo intentes de nuevo.")
			return
		if not repetir:
			_nueva_secuencia()
		_avisar("No... no fue en ese orden. Ralf te pide que lo recuerdes otra vez.")
		_mostrar(1.2)


func _avisar(s: String) -> void:
	_aviso = s
	_aviso_t = 2.5


func _piedra_en(p: Vector2) -> int:
	for i in n_runas:
		if p.distance_to(_pos_piedra(i)) < 58:
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _piedra_en(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_elegir(_piedra_en(event.position))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if k >= KEY_1 and k <= KEY_8:
			_elegir(k - KEY_1)
			get_viewport().set_input_as_handled()
		elif k >= KEY_KP_1 and k <= KEY_KP_8:
			_elegir(k - KEY_KP_1)
			get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_set_transform(desplazamiento())
	fondo_degradado(Color("#120c0c"), Color("#2a1810"))
	# Fuego de Ralf
	var llama := 0.5 + 0.1 * sin(_tiempo * 7.0) + 0.06 * sin(_tiempo * 13.0)
	draw_circle(Vector2(640, 600), 220, Color(1.0, 0.45, 0.15, 0.10 * llama * 2))
	for k in 5:
		var x := 600.0 + k * 20.0
		var alto := 60.0 + 30.0 * sin(_tiempo * 5.0 + k * 1.3)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 14, 640), Vector2(x + 14, 640), Vector2(x, 640 - alto)]),
				Color(1.0, 0.55 + 0.1 * k / 5.0, 0.15, 0.85))
	draw_rect(Rect2(560, 636, 160, 14), Color("#3a2418"))
	# Ralf
	var r := Rect2(40, 150, 150, 150)
	draw_rect(r.grow(4), Tema.BORDE)
	draw_texture_rect(retrato("ralf"), r, false)
	texto(Vector2(40, 330), "Ralf escucha", 20, Tema.APAGADO)
	# Piedras rúnicas
	for i in n_runas:
		var c := _pos_piedra(i)
		var b: float = _brillo[i]
		var col: Color = COLORES[i]
		if b > 0:
			draw_circle(c, 70 + 20 * b, Color(col, 0.25 * b))
		draw_circle(c, 52, Color("#3a3430").lerp(col, b * 0.8))
		draw_arc(c, 52, 0, TAU, 40, Tema.ACENTO_CLARO if (_hover == i and estado == "turno") else Color("#1a1412"), 4)
		texto_centrado(c.x, c.y + 18, RUNAS[i], 46, Tema.TEXTO.lerp(Color.WHITE, b), Tema.FUENTE_RUNAS)
		texto_centrado(c.x, c.y + 84, str(i + 1), 18, Tema.APAGADO)
		if b > 0.3:
			texto_centrado(c.x, c.y - 70, VISIONES[i], 20, Color(Tema.TEXTO, b))
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.8))
	texto(Vector2(30, 42), params.get("titulo", "La visión"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	texto(Vector2(900, 40), "Ronda %d / %d" % [ronda, rondas], 22, Tema.TEXTO)
	dibujar_corazones(Vector2(1100, 18), errores_max - errores, errores_max)
	# Progreso de la ronda
	for k in _largo():
		var x := 640 - _largo() * 14 + k * 28
		var lleno := (k < entrada) if estado == "turno" else (estado == "mostrando" and k <= _paso)
		draw_circle(Vector2(x, 100), 8, Tema.ACENTO if lleno else Color(Tema.BORDE, 0.9))
	var estado_txt := "Recuerda..." if estado != "turno" else "Tu turno"
	texto_centrado(640, 140, estado_txt, 24, Tema.ACENTO_CLARO if estado == "turno" else Tema.APAGADO)
	if _aviso_t > 0:
		texto_centrado(640, 690, _aviso, 22, Color(Tema.TEXTO, minf(_aviso_t, 1.0)))
