extends Minijuego
## LAS PALABRAS DE HAKAN: memorice de runas. En la tabla, cada runa aparece dos
## veces; encuentra los pares para que Hakan pueda traducirla. Al formar un par,
## Hakan dice a qué letra corresponde.
## params: parejas (3-12), vistazo (segundos que se ven todas al empezar; 0 = nada),
##         intentos (pares fallidos permitidos; 0 = sin límite), mostrar (segundos
##         que quedan visibles dos cartas que no coinciden)

const RUNAS := {"ᚠ": "F", "ᚢ": "U", "ᚦ": "TH", "ᚨ": "A", "ᚱ": "R", "ᚲ": "K", "ᚷ": "G", "ᚹ": "W",
		"ᚺ": "H", "ᚾ": "N", "ᛁ": "I", "ᛃ": "J", "ᛈ": "P", "ᛉ": "Z", "ᛊ": "S", "ᛏ": "T",
		"ᛒ": "B", "ᛖ": "E", "ᛗ": "M", "ᛚ": "L", "ᛜ": "NG", "ᛞ": "D", "ᛟ": "O", "ᛇ": "EI"}
const TAM_CARTA := Vector2(118, 150)
const SEPARACION := 14.0

var parejas := 6
var vistazo := 2.5
var intentos_max := 0
var mostrar := 1.0

var cartas: Array = []        # {runa, rect, arriba (0-1 animación), resuelta}
var elegidas: Array = []      # índices de las cartas boca arriba sin resolver
var fallidos := 0
var resueltas := 0
var _espera := 0.0            # tiempo que quedan visibles dos cartas distintas
var _vistazo_t := 0.0
var _hover := -1
var _dicho := ""
var _dicho_t := 0.0


func _ready() -> void:
	parejas = clampi(int(param("parejas", 6)), 3, 12)
	vistazo = float(param("vistazo", 2.5))
	intentos_max = int(param("intentos", 0))
	mostrar = float(param("mostrar", 1.0))
	precargar_retratos(["hakan"])
	var claves: Array = RUNAS.keys()
	claves.shuffle()
	var mazo: Array = []
	for i in parejas:
		mazo.append(claves[i])
		mazo.append(claves[i])
	mazo.shuffle()
	var filas := 2 if mazo.size() <= 16 else 3
	var cols := ceili(mazo.size() / float(filas))
	var ancho := cols * TAM_CARTA.x + (cols - 1) * SEPARACION
	var alto := filas * TAM_CARTA.y + (filas - 1) * SEPARACION
	var origen := Vector2(700 - ancho / 2.0, 380 - alto / 2.0)
	for i in mazo.size():
		var c := i % cols
		var f := floori(i / float(cols))
		var pos := origen + Vector2(c * (TAM_CARTA.x + SEPARACION), f * (TAM_CARTA.y + SEPARACION))
		cartas.append({"runa": mazo[i], "rect": Rect2(pos, TAM_CARTA), "arriba": 0.0, "resuelta": false})


func texto_controles() -> String:
	var t := "Controles: clic para dar vuelta dos runas. Si son iguales, quedan descubiertas. Encuentra los %d pares." % parejas
	if intentos_max > 0:
		t += " Puedes fallar %d veces." % (intentos_max - 1)
	if vistazo > 0:
		t += "\nAl empezar, Hakan te deja mirar la tabla %s segundos." % str(snappedf(vistazo, 0.1))
	return t


func _comenzar() -> void:
	_vistazo_t = vistazo


func _process(delta: float) -> void:
	_dicho_t = maxf(0.0, _dicho_t - delta)
	if _vistazo_t > 0.0:
		_vistazo_t -= delta
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			elegidas = []
	for i in cartas.size():
		var c: Dictionary = cartas[i]
		var visible: bool = c["resuelta"] or i in elegidas or (_vistazo_t > 0.0 and activo)
		c["arriba"] = move_toward(c["arriba"], 1.0 if visible else 0.0, delta * 6.0)
	queue_redraw()


func _dar_vuelta(i: int) -> void:
	if not activo or i < 0 or _vistazo_t > 0.0 or _espera > 0.0:
		return
	var c: Dictionary = cartas[i]
	if c["resuelta"] or i in elegidas:
		return
	elegidas.append(i)
	Audio.sonar("sword_cut.mp3", 0.2, 1.9)
	if elegidas.size() < 2:
		return
	var a: Dictionary = cartas[elegidas[0]]
	var b: Dictionary = cartas[elegidas[1]]
	if a["runa"] == b["runa"]:
		a["resuelta"] = true
		b["resuelta"] = true
		elegidas = []
		resueltas += 1
		_decir("«%s»... se lee %s." % [a["runa"], RUNAS[a["runa"]]])
		Audio.sonar("clang.ogg", 0.4, 1.5)
		if resueltas >= parejas:
			ganar("Hakan recorre la tabla con el dedo, runa por runa, y sonríe: «Ahora sí puedo leerla».")
	else:
		fallidos += 1
		_espera = mostrar
		sacudir(4.0)
		if intentos_max > 0 and fallidos >= intentos_max:
			perder("Las runas se confunden unas con otras. Hakan sonríe: «Con calma, amigo. Miremos la tabla de nuevo».")


func _decir(s: String) -> void:
	_dicho = s
	_dicho_t = 2.2


func _carta_en(p: Vector2) -> int:
	for i in cartas.size():
		if (cartas[i]["rect"] as Rect2).has_point(p):
			return i
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover = _carta_en(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_dar_vuelta(_carta_en(event.position))


func _draw() -> void:
	draw_set_transform(desplazamiento())
	fondo_degradado(Color("#1a1410"), Color("#2e2216"))
	# Estantes de la biblioteca
	for y in [150, 330, 510]:
		draw_rect(Rect2(0, y, 1280, 10), Color("#3a2a1a"))
		for k in 40:
			var x := k * 32.0 + float(y % 7)
			draw_rect(Rect2(x, y - 40 - (k * 7) % 14, 22, 40 + (k * 7) % 14), Color("#2a2018").lightened(0.04 * (k % 3)))
	draw_rect(Rect2(0, 0, 1280, 720), Color(0, 0, 0, 0.35))
	for i in cartas.size():
		_dibujar_carta(i)
	# Hakan
	var r := Rect2(30, 470, 140, 140)
	draw_rect(r.grow(4), Tema.BORDE)
	draw_texture_rect(retrato("hakan"), r, false)
	if _dicho_t > 0:
		texto(Vector2(30, 650), "Hakan: " + _dicho, 22, Color(Tema.BUENO, minf(_dicho_t, 1.0)))
	elif _vistazo_t > 0 and activo:
		texto(Vector2(30, 650), "Hakan: «Mira bien la tabla...»", 22, Tema.TEXTO)
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.85))
	texto(Vector2(30, 42), params.get("titulo", "Las palabras de Hakan"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	texto(Vector2(820, 40), "Pares: %d / %d" % [resueltas, parejas], 22, Tema.TEXTO)
	if intentos_max > 0:
		var quedan := intentos_max - 1 - fallidos
		texto(Vector2(1000, 40), "Fallos: %d / %d" % [fallidos, intentos_max - 1], 22,
				Tema.MALO if quedan <= 2 else Tema.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 250)


func _dibujar_carta(i: int) -> void:
	var c: Dictionary = cartas[i]
	var r: Rect2 = c["rect"]
	var arriba: float = c["arriba"]
	# Animación de giro: la carta se angosta y se vuelve a abrir del otro lado
	var escala := absf(cos(arriba * PI))
	var cara := arriba > 0.5
	var rr := Rect2(r.position + Vector2(r.size.x * (1.0 - escala) / 2.0, 0), Vector2(r.size.x * escala, r.size.y))
	if rr.size.x < 2:
		return
	if cara:
		var fondo := Color("#c8b48a") if not c["resuelta"] else Color("#b8c8a0")
		draw_rect(rr, fondo)
		draw_rect(rr, Tema.BUENO if c["resuelta"] else Color("#6a5236"), false, 3)
		if escala > 0.6:
			texto_centrado(rr.get_center().x, rr.position.y + 92, c["runa"], 64, Color("#2a1a10"), Tema.FUENTE_RUNAS)
			if c["resuelta"]:
				texto_centrado(rr.get_center().x, rr.end.y - 14, RUNAS[c["runa"]], 20, Color("#3a5a2a"), Tema.fuente_negrita())
	else:
		draw_rect(rr, Color("#5a5a62"))
		draw_rect(rr.grow(-8), Color("#6a6a74"))
		draw_rect(rr, Tema.ACENTO_CLARO if (_hover == i and activo) else Color("#2a2a30"), false, 3)
		if escala > 0.6:
			draw_arc(rr.get_center(), 16, 0, TAU, 20, Color("#8a8a96"), 3)
			draw_circle(rr.get_center(), 5, Color("#8a8a96"))
