extends Minijuego
## LA TORMENTA: guía el barco entre rocas y olas hasta que pase la tormenta.
## params: duracion (segundos), vidas, ritmo_rocas (multiplica cuántas rocas
##         aparecen), velocidad_rocas (multiplica su velocidad), apuntar
##         (probabilidad de que una roca venga hacia el barco), invulnerable
##         (segundos de gracia después de un choque), victoria (mensaje al ganar)

var duracion := 30.0
var tiempo := 0.0
var vidas := 3
var vidas_max := 3

var barco_x := 640.0
var barco_vel := 0.0
var invulnerable := 0.0
var rocas: Array = []     # {pos, r, puntos}
var olas: Array = []      # {y, dir, fuerza}
var lluvia: Array = []
var _spawn_roca := 0.0
var _spawn_ola := 2.0
var _rayo := 0.0
var _proximo_rayo := 3.0
var _desplazamiento_mar := 0.0
var _remo := 0.0
var ritmo_rocas := 1.0
var velocidad_rocas := 1.0
var apuntar := 0.35
var gracia := 1.4

const Y_BARCO := 560.0
const ORILLA := 150.0


func _ready() -> void:
	duracion = float(param("duracion", 30))
	vidas_max = int(param("vidas", 3))
	vidas = vidas_max
	ritmo_rocas = maxf(0.2, float(param("ritmo_rocas", 1.0)))
	velocidad_rocas = float(param("velocidad_rocas", 1.0))
	apuntar = float(param("apuntar", 0.35))
	gracia = float(param("invulnerable", 1.4))
	for i in 160:
		lluvia.append(Vector2(_rng.randf_range(0, 1280), _rng.randf_range(0, 720)))


func texto_controles() -> String:
	return "Controles: ← → (o A / D) para mover el barco. Sobrevive %d segundos. Las olas te empujan de lado." % int(duracion)


func _process(delta: float) -> void:
	aplicar_sacudida(delta)
	_rayo = maxf(0.0, _rayo - delta * 2.5)
	_desplazamiento_mar += delta * (260.0 + tiempo * 6.0)
	for i in lluvia.size():
		var g: Vector2 = lluvia[i]
		g += Vector2(-160, 900) * delta
		if g.y > 720:
			g = Vector2(_rng.randf_range(0, 1400), -10)
		lluvia[i] = g
	if not activo:
		queue_redraw()
		return

	tiempo += delta
	var dificultad := tiempo / duracion
	var entrada := Input.get_axis("ui_left", "ui_right")
	if Input.is_physical_key_pressed(KEY_A):
		entrada -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		entrada += 1.0
	entrada = clampf(entrada, -1.0, 1.0)
	_remo += delta * (6.0 if entrada != 0.0 else 2.0)
	barco_vel = lerpf(barco_vel, entrada * 520.0, minf(delta * 5.0, 1.0))
	# Olas que empujan
	for o in olas:
		o["y"] += (300.0 + dificultad * 160.0) * delta
		if abs(o["y"] - Y_BARCO) < 40:
			barco_vel += o["dir"] * o["fuerza"] * delta
	olas = olas.filter(func(o): return o["y"] < 800)
	barco_x = clampf(barco_x + barco_vel * delta, ORILLA + 40, 1280 - ORILLA - 40)

	# Rocas
	_spawn_roca -= delta
	if _spawn_roca <= 0:
		_spawn_roca = lerpf(1.1, 0.45, dificultad) * _rng.randf_range(0.7, 1.3) / ritmo_rocas
		var r := _rng.randf_range(28, 56)
		var puntos := PackedVector2Array()
		for k in 9:
			var a := TAU * k / 9.0
			puntos.append(Vector2(cos(a), sin(a)) * r * _rng.randf_range(0.7, 1.15))
		# A veces apunta al barco para que no se pueda quedar quieto
		var x := barco_x + _rng.randf_range(-60, 60) if _rng.randf() < apuntar else _rng.randf_range(ORILLA + 30, 1280 - ORILLA - 30)
		rocas.append({"pos": Vector2(x, -60), "r": r, "puntos": puntos})
	for roca in rocas:
		roca["pos"].y += (280.0 + dificultad * 200.0) * velocidad_rocas * delta
		if invulnerable <= 0 and roca["pos"].distance_to(Vector2(barco_x, Y_BARCO)) < roca["r"] + 30:
			_chocar()
	rocas = rocas.filter(func(rr): return rr["pos"].y < 800)
	invulnerable = maxf(0.0, invulnerable - delta)

	_spawn_ola -= delta
	if _spawn_ola <= 0:
		_spawn_ola = _rng.randf_range(2.0, 3.5)
		olas.append({"y": -20.0, "dir": 1.0 if _rng.randf() < 0.5 else -1.0, "fuerza": 900.0 + dificultad * 600})

	_proximo_rayo -= delta
	if _proximo_rayo <= 0:
		_proximo_rayo = _rng.randf_range(3.0, 6.0)
		_rayo = 1.0
		Audio.sonar("crash.ogg", 0.35, 0.6)

	if tiempo >= duracion:
		ganar(param("victoria", "Lo peor de la tormenta quedó atrás... aunque el casco crujió más de una vez."))
	queue_redraw()


func _chocar() -> void:
	vidas -= 1
	invulnerable = gracia
	sacudir(18.0)
	Audio.sonar("crash.ogg", 0.9)
	if vidas <= 0:
		perder("El barco no resistió. Thorgrim tenía razón: contra este mar no se gana a la fuerza... pero puedes intentarlo otra vez.")


func _draw() -> void:
	draw_set_transform(desplazamiento())
	# Mar visto desde arriba
	fondo_degradado(Color("#0c1620"), Color("#14283a"))
	var paso := 46.0
	var off := fmod(_desplazamiento_mar, paso)
	for i in 18:
		var y := -paso + i * paso + off
		for x in range(0, 1280, 80):
			var ox := sin((y + x) * 0.02 + tiempo) * 12
			draw_line(Vector2(x + ox, y), Vector2(x + ox + 34, y), Color("#2a4a62"), 2)
	# Acantilados a los lados
	for lado in [0, 1]:
		var pts := PackedVector2Array()
		var x0 := 0.0 if lado == 0 else 1280.0
		pts.append(Vector2(x0, -10))
		for k in 13:
			var y := -10 + k * 62.0
			var ancho := ORILLA + sin((y + _desplazamiento_mar) * 0.013 + lado * 3) * 26
			pts.append(Vector2(ancho if lado == 0 else 1280 - ancho, y))
		pts.append(Vector2(x0, 760))
		draw_colored_polygon(pts, Color("#1c1c22"))
		draw_polyline(pts.slice(1, pts.size() - 1), Color("#d8e4ee", 0.6), 3)
	# Olas
	for o in olas:
		var col := Color("#cfe2f0", 0.85)
		for x in range(int(ORILLA), int(1280 - ORILLA), 24):
			var y: float = o["y"] + sin(x * 0.05) * 6
			draw_line(Vector2(x, y), Vector2(x + 16, y - 4 * o["dir"]), col, 4)
		var flecha_x: float = 640.0 + o["dir"] * 200
		texto_centrado(flecha_x, o["y"] - 14, "»»»" if o["dir"] > 0 else "«««", 28, Color("#e8f2fa", 0.8))
	# Rocas
	for roca in rocas:
		var pts: PackedVector2Array = roca["puntos"]
		var t := Transform2D(0, roca["pos"])
		draw_colored_polygon(t * pts, Color("#3a3a40"))
		draw_polyline(t * (pts + PackedVector2Array([pts[0]])), Color("#e0ecf4", 0.7), 3)
	# Barco
	if invulnerable <= 0 or int(invulnerable * 10) % 2 == 0:
		_dibujar_barco(Vector2(barco_x, Y_BARCO), barco_vel / 520.0 * 0.25)
	# Lluvia
	for g in lluvia:
		draw_line(g, g + Vector2(-6, 18), Color("#9fb4c8", 0.45), 1)
	if _rayo > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.85, 0.9, 1.0, 0.35 * _rayo))
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.75))
	texto(Vector2(30, 42), params.get("titulo", "La tormenta"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	dibujar_corazones(Vector2(1120, 20), vidas, vidas_max)
	var barra := Rect2(460, 24, 360, 20)
	draw_rect(barra, Color("#2a201a"))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * clampf(tiempo / duracion, 0, 1), barra.size.y)), Tema.ACENTO)
	draw_rect(barra, Tema.BORDE, false, 2)
	texto_centrado(640, 40, "Tormenta: %d s" % int(ceil(maxf(duracion - tiempo, 0))), 18, Tema.TEXTO)


func _dibujar_barco(c: Vector2, inclinacion: float) -> void:
	var t := Transform2D(inclinacion, c)
	var casco := PackedVector2Array([Vector2(0, -78), Vector2(22, -40), Vector2(26, 30), Vector2(0, 70),
			Vector2(-26, 30), Vector2(-22, -40)])
	draw_colored_polygon(t * casco, Color("#5a3a24"))
	draw_polyline(t * (casco + PackedVector2Array([casco[0]])), Color("#2a1a10"), 3)
	# Escudos
	for i in 5:
		var y := -30 + i * 16.0
		for lado in [-1, 1]:
			draw_circle(t * Vector2(lado * 24, y), 6, Color("#b03a2e") if i % 2 == 0 else Color("#d8c8a0"))
	# Vela
	draw_colored_polygon(t * _rect(-30, -8, 60, 14), Color("#e8dcc8"))
	for i in 4:
		draw_colored_polygon(t * _rect(-30 + i * 16, -8, 8, 14), Color("#b03a2e"))
	# Remos
	var r := sin(_remo) * 10
	for i in 3:
		var y := -10 + i * 20.0
		draw_line(t * Vector2(-24, y), t * Vector2(-54, y + r), Color("#8a6a44"), 3)
		draw_line(t * Vector2(24, y), t * Vector2(54, y + r), Color("#8a6a44"), 3)


func _rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])
