extends Minijuego
## LA ESTRELLA QUE NO SE MUEVE: todas las estrellas giran alrededor de la
## estrella polar. Haz clic en la única que se queda quieta.
## Si tardas, Klas da pistas y empiezan a dibujarse las estelas de las estrellas.
## params: tiempo (segundos), giro (velocidad de giro: más lento es más difícil),
##         senuelos (estrellas tan brillantes como la polar), castigo (segundos
##         por clic equivocado), pista1 / pista2 / estela (segundo en que aparece
##         cada ayuda; -1 = nunca)

var tiempo_max := 40.0
var tiempo := 0.0
var polar := Vector2.ZERO
var estrellas: Array = []    # {r, a, brillo, fase}
var velocidad_giro := 0.16
var errores: Array = []      # {pos, t}
var _encontrada := 0.0
var _pista := ""
var senuelos := 8
var castigo := 3.0
var t_pista1 := 12.0
var t_pista2 := 22.0
var t_estela := 18.0

const FONDO := "res://assets/minijuegos/mj_estrellas.png"
## Perfil de la aldea y las montañas del fondo (x, y): las estrellas que bajan de esta
## línea quedan ocultas detrás del paisaje.
const HORIZONTE := [Vector2(0, 470), Vector2(70, 440), Vector2(280, 470), Vector2(330, 555),
		Vector2(480, 572), Vector2(640, 578), Vector2(1280, 572)]


func _ready() -> void:
	tiempo_max = float(param("tiempo", 40))
	velocidad_giro = float(param("giro", 0.16))
	senuelos = int(param("senuelos", 8))
	castigo = float(param("castigo", 3.0))
	t_pista1 = float(param("pista1", 12.0))
	t_pista2 = float(param("pista2", 22.0))
	t_estela = float(param("estela", 18.0))
	precargar(FONDO)
	polar = Vector2(_rng.randf_range(380, 900), _rng.randf_range(230, 420))
	for i in 130:
		var pos := Vector2(_rng.randf_range(20, 1260), _rng.randf_range(80, 700))
		var off := pos - polar
		if off.length() < 50:
			continue
		var brillo := _rng.randf_range(0.35, 1.0)
		if i < senuelos:
			brillo = 1.0   # señuelos tan brillantes como la polar
		estrellas.append({"r": off.length(), "a": off.angle(), "brillo": brillo, "fase": _rng.randf() * TAU})


func texto_controles() -> String:
	return "Controles: clic sobre la estrella. Un clic equivocado resta %d segundos. Tienes %d segundos." % [int(castigo), int(tiempo_max)]


func _process(delta: float) -> void:
	if _encontrada > 0.0:
		_encontrada += delta
		queue_redraw()
		return
	for e in estrellas:
		e["fase"] += delta * 3.0
	for er in errores:
		er["t"] -= delta
	errores = errores.filter(func(er): return er["t"] > 0)
	if activo:
		tiempo += delta
		for e in estrellas:
			e["a"] += velocidad_giro * delta
		if t_pista1 >= 0 and tiempo > t_pista1:
			_pista = "Klas: «Mira una sola estrella... ahora mira a cuál le da la vuelta»."
		if t_pista2 >= 0 and tiempo > t_pista2:
			_pista = "Klas: «¿Ves las estelas? Todas dibujan círculos... ¿alrededor de quién?»."
		if tiempo >= tiempo_max:
			perder("Amaneció antes de encontrarla. Esta noche lo volveremos a intentar.")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not activo or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	var pos: Vector2 = event.position
	if pos.distance_to(polar) < 26:
		_encontrada = 0.001
		Audio.sonar("sword_cut.mp3", 0.5, 1.4)
		ganar("La estrella polar: todas giran a su alrededor y ella nunca se mueve. Si le das la espalda, vas hacia el sur.")
	else:
		tiempo = minf(tiempo + castigo, tiempo_max)
		errores.append({"pos": pos, "t": 1.0})
		Audio.sonar("clang.ogg", 0.3, 0.5)


func _pos_estrella(e: Dictionary, a: float) -> Vector2:
	return polar + Vector2(cos(a), sin(a)) * e["r"]


func _horizonte_en(x: float) -> float:
	for i in HORIZONTE.size() - 1:
		var a: Vector2 = HORIZONTE[i]
		var b: Vector2 = HORIZONTE[i + 1]
		if x <= b.x:
			return lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return HORIZONTE[-1].y


func _visible(p2: Vector2) -> bool:
	return p2.y < _horizonte_en(p2.x) - 4.0


func _draw() -> void:
	dibujar_fondo(FONDO)
	# Estelas como pista (aparecen poco a poco desde el segundo t_estela)
	var estela := clampf((tiempo - t_estela) / 14.0, 0.0, 1.0) if t_estela >= 0 else 0.0
	if estela > 0.0:
		for i in range(0, estrellas.size(), 2):
			var e: Dictionary = estrellas[i]
			var largo := 0.9 * estela
			var col := Color(0.7, 0.75, 1.0, 0.18 * e["brillo"])
			var previo := Vector2.INF
			for k in 25:
				var p2 := _pos_estrella(e, e["a"] - largo + largo * k / 24.0)
				if _visible(p2):
					if previo != Vector2.INF:
						draw_line(previo, p2, col, 1.5)
					previo = p2
				else:
					previo = Vector2.INF
	for e in estrellas:
		var p2 := _pos_estrella(e, e["a"])
		if not _visible(p2):
			continue
		var b: float = e["brillo"] * (0.75 + 0.25 * sin(e["fase"]))
		draw_circle(p2, 1.2 + 2.0 * e["brillo"], Color(1, 1, 0.92, b))
		if e["brillo"] > 0.9:
			draw_line(p2 - Vector2(6, 0), p2 + Vector2(6, 0), Color(1, 1, 0.9, b * 0.6), 1)
			draw_line(p2 - Vector2(0, 6), p2 + Vector2(0, 6), Color(1, 1, 0.9, b * 0.6), 1)
	# La polar: igual de brillante que los señuelos, para que no se note a simple vista
	draw_circle(polar, 3.2, Color(1, 1, 0.92, 0.95))
	draw_line(polar - Vector2(6, 0), polar + Vector2(6, 0), Color(1, 1, 0.9, 0.55), 1)
	draw_line(polar - Vector2(0, 6), polar + Vector2(0, 6), Color(1, 1, 0.9, 0.55), 1)
	if _encontrada > 0:
		var r := 20 + _encontrada * 80
		draw_arc(polar, r, 0, TAU, 48, Color(1, 0.85, 0.4, maxf(0, 1 - _encontrada)), 3)
		draw_circle(polar, 10, Color(1, 0.85, 0.4, 0.5))
	for er in errores:
		draw_arc(er["pos"], 18, 0, TAU, 24, Color(Tema.MALO, er["t"]), 3)
		texto_centrado(er["pos"].x, er["pos"].y - 26, "Esa se movió...", 20, Color(Tema.MALO, er["t"]))
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.75))
	texto(Vector2(30, 42), params.get("titulo", "La estrella polar"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	var barra := Rect2(900, 24, 340, 18)
	draw_rect(barra, Color("#2a201a"))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * (1.0 - tiempo / tiempo_max), barra.size.y)), Color("#8aa0d8"))
	draw_rect(barra, Tema.BORDE, false, 2)
	if _pista != "" and activo:
		draw_rect(Rect2(140, 610, 1000, 56), Color(Tema.FONDO, 0.8))
		texto_centrado(640, 646, _pista, 22, Tema.TEXTO)
