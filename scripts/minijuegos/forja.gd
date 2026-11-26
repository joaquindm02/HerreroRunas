extends Minijuego
## LA FORJA: golpea el metal cuando el indicador pase por la zona dorada.
## Se usa al inicio (tutorial) y para forjar la espada maestra, donde cada
## compañero de viaje hace más amplia la zona dorada.
##
## params: golpes, velocidad, zona (0-1), fallos, bono_por_aliado, maestra,
##         aceleracion (cuánto se acelera el indicador con cada golpe certero)

const BARRA := Rect2(240, 560, 800, 34)

var golpes_necesarios := 6
var golpes := 0
var fallos := 0
var fallos_max := 4
var velocidad := 0.85
var zona_ancho := 0.22
var zona_centro := 0.5
var cursor := 0.0
var direccion := 1.0
var calor := 1.0
var maestra := false
var aceleracion := 1.05

var _martillo := 0.0      # 0 = arriba, 1 = golpeando
var _chispas: Array = []
var _destello := 0.0
var _textos: Array = []   # textos flotantes {pos, s, color, t}
var _tiempo := 0.0


func _ready() -> void:
	golpes_necesarios = int(param("golpes", 6))
	fallos_max = int(param("fallos", 4))
	velocidad = float(param("velocidad", 0.85))
	maestra = bool(param("maestra", false))
	aceleracion = float(param("aceleracion", 1.05))
	zona_ancho = float(param("zona", 0.22)) + float(param("bono_por_aliado", 0.0)) * aliados()
	zona_ancho = clamp(zona_ancho, 0.05, 0.5)
	precargar_retratos(params.get("lista_aliados", []))
	_nueva_zona()


func texto_controles() -> String:
	return "Controles: Espacio o clic para golpear. Necesitas %d golpes certeros; puedes fallar %d veces." % [golpes_necesarios, fallos_max - 1]


func texto_bonus() -> String:
	var bono := float(param("bono_por_aliado", 0.0))
	if bono > 0.0:
		return "Te acompañan %d compañeros: la zona dorada es %d%% más ancha." % [aliados(), int(round(bono * aliados() / float(param("zona", 0.2)) * 100))]
	return ""


func _nueva_zona() -> void:
	var margen := zona_ancho / 2.0 + 0.03
	zona_centro = _rng.randf_range(margen, 1.0 - margen)


func _process(delta: float) -> void:
	_tiempo += delta
	aplicar_sacudida(delta)
	if activo:
		cursor += direccion * velocidad * delta
		if cursor > 1.0:
			cursor = 2.0 - cursor
			direccion = -1.0
		elif cursor < 0.0:
			cursor = -cursor
			direccion = 1.0
		calor = lerp(calor, 0.55 + 0.45 * float(golpes) / golpes_necesarios, delta)
	_martillo = max(0.0, _martillo - delta * 4.0)
	_destello = max(0.0, _destello - delta * 3.0)
	for c in _chispas:
		c["v"].y += 900 * delta
		c["p"] += c["v"] * delta
		c["t"] -= delta
	_chispas = _chispas.filter(func(c): return c["t"] > 0)
	for t in _textos:
		t["pos"].y -= 40 * delta
		t["t"] -= delta
	_textos = _textos.filter(func(t): return t["t"] > 0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_golpear()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		_golpear()
		get_viewport().set_input_as_handled()


func _golpear() -> void:
	if not activo or _martillo > 0.6:
		return
	_martillo = 1.0
	var distancia: float = abs(cursor - zona_centro)
	var punta := Vector2(640, 430)
	if distancia <= zona_ancho / 2.0:
		golpes += 1
		var perfecto := distancia <= zona_ancho / 6.0
		Audio.sonar("clang.ogg", 1.0, _rng.randf_range(0.95, 1.1))
		_destello = 1.0
		sacudir(6.0)
		for i in (26 if perfecto else 14):
			_chispas.append({"p": punta, "v": Vector2(_rng.randf_range(-420, 420), _rng.randf_range(-620, -160)), "t": _rng.randf_range(0.4, 0.9)})
		_textos.append({"pos": punta + Vector2(0, -90), "s": "¡Perfecto!" if perfecto else "¡Bien!", "color": Tema.ACENTO_CLARO, "t": 0.8})
		velocidad *= aceleracion
		_nueva_zona()
		if golpes >= golpes_necesarios:
			if maestra:
				ganar("El acero canta bajo el martillo. Ahora falta templarlo.")
			else:
				ganar("La espada de Hippo queda lista. Tu padre te llama desde la casa.")
	else:
		fallos += 1
		Audio.sonar("clang.ogg", 0.5, 0.6)
		sacudir(12.0)
		_textos.append({"pos": punta + Vector2(0, -90), "s": "Fuera de ritmo", "color": Tema.MALO, "t": 0.8})
		if fallos >= fallos_max:
			perder("El metal se enfrió antes de tomar forma. Hay que volver a calentarlo.")


func _draw() -> void:
	draw_set_transform(desplazamiento())
	# Taller
	fondo_degradado(Color("#1a1210"), Color("#3a2218"))
	var brillo_forja := 0.5 + 0.08 * sin(_tiempo * 6.0) + 0.05 * sin(_tiempo * 13.0)
	draw_circle(Vector2(200, 380), 260, Color(1.0, 0.45, 0.15, 0.10 * brillo_forja * 2))
	draw_rect(Rect2(90, 300, 220, 200), Color("#2a1c16"))
	draw_rect(Rect2(120, 330, 160, 110), Color(1.0, 0.45 + 0.1 * brillo_forja, 0.12))
	draw_rect(Rect2(120, 330, 160, 110), Color("#120c0a"), false, 6)
	draw_rect(Rect2(0, 500, size.x, size.y - 500), Color("#1c1310"))
	# Yunque
	var yunque := PackedVector2Array([Vector2(480, 440), Vector2(820, 440), Vector2(780, 470), Vector2(700, 480),
			Vector2(720, 520), Vector2(580, 520), Vector2(600, 480), Vector2(520, 470)])
	draw_colored_polygon(yunque, Color("#3c3c44"))
	draw_line(Vector2(480, 440), Vector2(820, 440), Color("#6a6a76"), 4)
	# Hoja sobre el yunque: pasa de rojo a acero según el progreso
	var progreso := float(golpes) / golpes_necesarios
	var caliente := Color(1.0, 0.55, 0.2).lerp(Color(1.0, 0.85, 0.5), _destello * 0.6)
	var acero := Color("#9aa4b0") if not maestra else Color("#c8ccd6")
	var c_hoja := caliente.lerp(acero, progreso * 0.75)
	var largo := 200.0 + 160.0 * progreso
	var hoja := PackedVector2Array([Vector2(640 - largo / 2, 432), Vector2(640 + largo / 2 - 30, 424),
			Vector2(640 + largo / 2, 430), Vector2(640 + largo / 2 - 30, 438)])
	draw_colored_polygon(hoja, c_hoja)
	draw_rect(Rect2(640 - largo / 2 - 46, 426, 46, 10), Color("#4a3020"))
	draw_rect(Rect2(640 - largo / 2 - 6, 416, 8, 30), Color("#6a5a40"))
	if maestra and progreso > 0.2:
		# ondas de Aisha sobre el acero
		var pts := PackedVector2Array()
		for i in 40:
			var x := 640 - largo / 2 + 10 + i * (largo - 50) / 40.0
			pts.append(Vector2(x, 431 + sin(i * 0.9 + _tiempo) * 2.5))
		draw_polyline(pts, Color(1, 1, 1, 0.5 * progreso), 1.5)
	if _destello > 0:
		draw_circle(Vector2(640, 430), 60 * _destello, Color(1, 0.8, 0.4, 0.35 * _destello))
	# Martillo
	var ang := lerpf(0.9, -0.02, _martillo)
	draw_set_transform(Vector2(905, 412) + desplazamiento(), ang)
	draw_rect(Rect2(-250, -8, 260, 16), Color("#6b4a2c"))
	draw_rect(Rect2(-290, -34, 56, 68), Color("#55555e"))
	draw_rect(Rect2(-290, -34, 56, 68), Color("#2a2a30"), false, 3)
	draw_set_transform(desplazamiento())
	# Chispas
	for c in _chispas:
		draw_circle(c["p"], 2.5, Color(1.0, 0.75, 0.3, clamp(c["t"] * 2, 0, 1)))
	# Barra de ritmo
	draw_rect(BARRA.grow(6), Color(Tema.FONDO, 0.9))
	draw_rect(BARRA, Color("#2a201a"))
	var zx := BARRA.position.x + (zona_centro - zona_ancho / 2) * BARRA.size.x
	draw_rect(Rect2(zx, BARRA.position.y, zona_ancho * BARRA.size.x, BARRA.size.y), Color("#c89a3a"))
	draw_rect(Rect2(zx + zona_ancho * BARRA.size.x / 3, BARRA.position.y, zona_ancho * BARRA.size.x / 3, BARRA.size.y), Color("#ffd27a"))
	var cx := BARRA.position.x + cursor * BARRA.size.x
	draw_rect(Rect2(cx - 4, BARRA.position.y - 14, 8, BARRA.size.y + 28), Tema.TEXTO)
	draw_rect(BARRA.grow(6), Tema.BORDE, false, 3)
	# Marcador
	texto_centrado(640, 70, params.get("titulo", "La forja"), 34, Tema.ACENTO, Tema.fuente_titulo())
	texto(Vector2(BARRA.position.x, 640), "Golpes: %d / %d" % [golpes, golpes_necesarios], 24, Tema.TEXTO)
	texto(Vector2(BARRA.end.x - 300, 640), "Fallos: %d / %d" % [fallos, fallos_max - 1], 24, Tema.MALO if fallos > 0 else Tema.APAGADO, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	for t in _textos:
		texto_centrado(t["pos"].x, t["pos"].y, t["s"], 30, Color(t["color"], clamp(t["t"] * 2, 0, 1)), Tema.fuente_negrita())
	# Compañeros que ayudan en la espada maestra
	var ids: Array = params.get("lista_aliados", [])
	if maestra and ids.size() > 0:
		texto(Vector2(40, 140), "Forjan contigo:", 20, Tema.APAGADO)
		for i in ids.size():
			draw_texture_rect(retrato(ids[i]), Rect2(40 + i * 60, 152, 52, 52), false)
			draw_rect(Rect2(40 + i * 60, 152, 52, 52), Tema.BORDE, false, 2)
