extends Minijuego
## LOS LOBOS / LA DEFENSA: los enemigos llegan desde los bordes hacia Asvald.
## Haz clic sobre ellos antes de que te alcancen.
##   modo "lobos":   la manada del bosque de Gisela (Thorgrim ayuda de vez en cuando).
##   modo "defensa": el ejército del norte; cada compañero de viaje derriba
##                   enemigos por su cuenta (más aliados = más ayuda).
## params: modo, total (enemigos a derrotar), vidas, velocidad (px/s),
##         ritmo (segundos entre apariciones), resistentes (probabilidad de que
##         un enemigo aguante dos golpes), ayuda (segundos entre cada ayuda de un aliado)

const CENTRO := Vector2(640, 400)
const RADIO_ALCANCE := 70.0
const FRASES := {
	"thorgrim": "¡Thorgrim!", "klas": "¡Klas!", "gisela": "¡Una flecha de Gisela!",
	"ottavio": "¡Aceite hirviendo de Ottavio!", "calipso": "¡Humo de Calipso!",
	"hakan": "¡Hakan lo convence!", "aisha": "¡Aisha lo distrae!",
}

var modo := "lobos"
var total := 12
var derrotados := 0
var vidas := 3
var vidas_max := 3
var velocidad := 110.0
var ritmo := 1.3
var resistentes := 0.0
var ayuda := 5.0

var enemigos: Array = []      # {pos, vida, golpe (anim), fase}
var ayudantes: Array = []     # {id, espera}
var efectos: Array = []       # {desde, hasta, t, texto}
var _spawn := 0.6
var _tiempo := 0.0
var _decorado: Array = []
var _mordida := 0.0


func _ready() -> void:
	modo = param("modo", "lobos")
	total = maxi(1, int(param("total", 12)))
	vidas_max = int(param("vidas", 3))
	vidas = vidas_max
	velocidad = float(param("velocidad", 110.0))
	ritmo = float(param("ritmo", 1.3))
	resistentes = float(param("resistentes", 0.0))
	ayuda = float(param("ayuda", 5.0))
	var ids: Array = params.get("lista_aliados", []) if modo == "defensa" else ["thorgrim"]
	# Más aliados ayudan más, pero cada uno con menos frecuencia: así la defensa
	# nunca se gana sola sin que el jugador haga nada (6 aliados ≈ 2,2 veces la ayuda de 1).
	ayuda *= 1.0 + 0.35 * maxf(0.0, ids.size() - 1.0)
	for i in ids.size():
		# Escalonados para que no ayuden todos a la vez
		ayudantes.append({"id": ids[i], "espera": ayuda * (0.25 + 0.75 * i / maxf(1.0, ids.size()))})
	precargar_retratos(["asvald"] + ids)
	for i in 30:
		_decorado.append({"p": Vector2(_rng.randf_range(0, 1280), _rng.randf_range(70, 720)), "r": _rng.randf_range(24, 64)})


func texto_controles() -> String:
	var quienes := "los lobos" if modo == "lobos" else "los guerreros"
	return "Controles: clic sobre %s antes de que lleguen hasta ti. Derrota a %d; puedes recibir %d ataques." % [quienes, total, vidas_max - 1]


func texto_bonus() -> String:
	if modo == "defensa" and ayudantes.size() > 0:
		return "Tus %d compañeros luchan contigo: cada uno derriba enemigos por su cuenta." % ayudantes.size()
	if modo == "lobos":
		return "Thorgrim pelea a tu lado y de vez en cuando espanta a un lobo."
	return ""


func _process(delta: float) -> void:
	_tiempo += delta
	aplicar_sacudida(delta)
	_mordida = maxf(0.0, _mordida - delta * 2.0)
	for e in efectos:
		e["t"] -= delta
	efectos = efectos.filter(func(e): return e["t"] > 0)
	for en in enemigos:
		en["golpe"] = maxf(0.0, en["golpe"] - delta * 4.0)
	if activo:
		_spawn -= delta
		# Aparecen los justos para completar el total (los que te alcanzan se reponen)
		if _spawn <= 0.0 and derrotados + enemigos.size() < total:
			var progreso := float(derrotados) / total
			_spawn = ritmo * lerpf(1.0, 0.65, progreso) * _rng.randf_range(0.75, 1.25)
			_aparecer()
		for en in enemigos:
			var hacia: Vector2 = CENTRO - en["pos"]
			var avance := velocidad * delta * (1.0 + 0.15 * sin(_tiempo * 6.0 + en["fase"]))
			en["pos"] += hacia.normalized() * minf(avance, hacia.length())
			if hacia.length() <= RADIO_ALCANCE:
				en["mordio"] = true
		var mordieron := enemigos.filter(func(en): return en.get("mordio", false))
		enemigos = enemigos.filter(func(en): return not en.get("mordio", false))
		for _m in mordieron:
			_recibir_ataque()
			if not activo:
				break
		for a in ayudantes:
			a["espera"] -= delta
			if a["espera"] <= 0.0 and not enemigos.is_empty():
				a["espera"] = ayuda * _rng.randf_range(0.85, 1.15)
				_ayudar(a["id"])
	queue_redraw()


func _aparecer() -> void:
	var ang := _rng.randf() * TAU
	var pos := CENTRO + Vector2(cos(ang) * 720.0, sin(ang) * 440.0)
	var vida := 2 if _rng.randf() < resistentes else 1
	enemigos.append({"pos": pos, "vida": vida, "vida_max": vida, "golpe": 0.0, "fase": _rng.randf() * TAU})


func _derrotar(en: Dictionary) -> void:
	enemigos.erase(en)
	derrotados += 1
	if derrotados >= total:
		if modo == "lobos":
			ganar("La manada huye entre los árboles. Thorgrim se limpia un rasguño: «¿Ves? No necesitábamos a nadie».")
		else:
			ganar("El ejército del norte retrocede. Entre el humo, Thorgrim te busca con la mirada.")


func _recibir_ataque() -> void:
	vidas -= 1
	_mordida = 1.0
	sacudir(18.0)
	Audio.sonar("crash.ogg", 0.8)
	if vidas <= 0:
		if modo == "lobos":
			perder("Los lobos te rodean y tienes que retroceder. Respira y vuelve a intentarlo: atiende primero a los más cercanos.")
		else:
			perder("Son demasiados. Reagrupa a los tuyos y vuelve a intentarlo: atiende primero a los más cercanos.")


func _ayudar(id: String) -> void:
	# El aliado se encarga del enemigo más cercano a Asvald
	var cerca: Dictionary = enemigos[0]
	for en in enemigos:
		if (en["pos"] as Vector2).distance_to(CENTRO) < (cerca["pos"] as Vector2).distance_to(CENTRO):
			cerca = en
	var desde := _pos_ayudante(ayudantes.map(func(a): return a["id"]).find(id))
	efectos.append({"desde": desde, "hasta": cerca["pos"], "t": 0.6, "texto": FRASES.get(id, "¡Ayuda!")})
	Audio.sonar("sword_hit.ogg", 0.5, 1.3)
	_derrotar(cerca)


func _pos_ayudante(i: int) -> Vector2:
	return Vector2(60 + i * 74, 640)


func _gui_input(event: InputEvent) -> void:
	if not activo or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	var p: Vector2 = event.position
	var mejor: Dictionary = {}
	for en in enemigos:
		if (en["pos"] as Vector2).distance_to(p) < 52 and (mejor.is_empty() or (en["pos"] as Vector2).distance_to(p) < (mejor["pos"] as Vector2).distance_to(p)):
			mejor = en
	if mejor.is_empty():
		return
	mejor["vida"] -= 1
	mejor["golpe"] = 1.0
	mejor["pos"] += ((mejor["pos"] as Vector2) - CENTRO).normalized() * 40.0   # retrocede con el golpe
	sacudir(4.0)
	Audio.sonar("sword_hit.ogg", 0.8, _rng.randf_range(0.9, 1.15))
	if mejor["vida"] <= 0:
		_derrotar(mejor)


func _draw() -> void:
	draw_set_transform(desplazamiento())
	if modo == "lobos":
		fondo_degradado(Color("#060c08"), Color("#142018"))
		for d in _decorado:
			draw_circle(d["p"], d["r"], Color("#0a160e"))
	else:
		fondo_degradado(Color("#3a1210"), Color("#1a1210"))
		for d in _decorado:
			var p: Vector2 = d["p"]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-d["r"], 0), p + Vector2(0, -d["r"] * 0.8), p + Vector2(d["r"], 0)]), Color("#2a1a14"))
			draw_rect(Rect2(p + Vector2(-d["r"] * 0.8, 0), Vector2(d["r"] * 1.6, d["r"] * 0.7)), Color("#22140f"))
	# Asvald en el centro
	draw_circle(CENTRO, RADIO_ALCANCE + 8, Color(Tema.MALO, 0.35 * _mordida))
	draw_arc(CENTRO, RADIO_ALCANCE, 0, TAU, 48, Color(Tema.BORDE, 0.8), 2)
	var r := Rect2(CENTRO - Vector2(48, 48), Vector2(96, 96))
	draw_texture_rect(retrato("asvald"), r, false)
	draw_rect(r, Tema.ACENTO, false, 3)
	# Enemigos
	for en in enemigos:
		_dibujar_enemigo(en)
	# Ayudas de los aliados
	for e in efectos:
		var a: float = clampf(e["t"] / 0.6, 0.0, 1.0)
		draw_line(e["desde"], e["hasta"], Color(1, 0.9, 0.6, a), 3)
		draw_circle(e["hasta"], 40 * (1.0 - a) + 10, Color(1, 0.85, 0.5, 0.5 * a))
		texto_centrado(e["hasta"].x, e["hasta"].y - 50, e["texto"], 22, Color(Tema.BUENO, a), Tema.fuente_negrita())
	for i in ayudantes.size():
		var p := _pos_ayudante(i)
		var rr := Rect2(p - Vector2(32, 32), Vector2(64, 64))
		draw_texture_rect(retrato(ayudantes[i]["id"]), rr, false)
		var listo := 1.0 - clampf(ayudantes[i]["espera"] / ayuda, 0.0, 1.0)
		draw_rect(rr, Tema.BUENO if listo > 0.95 else Tema.BORDE, false, 3)
		draw_rect(Rect2(rr.position.x, rr.end.y + 4, rr.size.x * listo, 5), Tema.BUENO)
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.8))
	texto(Vector2(30, 42), params.get("titulo", "Los lobos"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	var barra := Rect2(440, 24, 400, 20)
	draw_rect(barra, Color("#2a201a"))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(derrotados) / total, barra.size.y)), Tema.BUENO)
	draw_rect(barra, Tema.BORDE, false, 2)
	texto_centrado(640, 58, "%d / %d" % [derrotados, total], 14, Tema.APAGADO)
	dibujar_corazones(Vector2(1100, 18), vidas, vidas_max)


func _dibujar_enemigo(en: Dictionary) -> void:
	var p: Vector2 = en["pos"]
	var dir: Vector2 = (CENTRO - p).normalized()
	var lado := dir.orthogonal()
	var golpe: float = en["golpe"]
	var herido: bool = en["vida"] < en["vida_max"]
	if modo == "lobos":
		var pelaje := Color("#6a6a70").lerp(Color.WHITE, golpe * 0.6)
		if en["vida_max"] > 1 and not herido:
			pelaje = Color("#3a3a40").lerp(Color.WHITE, golpe * 0.6)   # lobo negro: aguanta dos golpes
		var paso := sin(_tiempo * 14.0 + en["fase"]) * 5.0
		for k in [-1, 1]:
			draw_line(p + lado * 12 * k - dir * 10, p + lado * (16 + paso * k) * k - dir * 26, pelaje.darkened(0.3), 5)
		draw_colored_polygon(PackedVector2Array([p - dir * 34 + lado * 14, p + dir * 10 + lado * 16, p + dir * 10 - lado * 16, p - dir * 34 - lado * 14]), pelaje)
		draw_line(p - dir * 34, p - dir * 56 + lado * sin(_tiempo * 8.0 + en["fase"]) * 8, pelaje, 6)
		var cabeza := p + dir * 22
		draw_circle(cabeza, 15, pelaje)
		draw_colored_polygon(PackedVector2Array([cabeza + lado * 6, cabeza + dir * 22, cabeza - lado * 6]), pelaje.darkened(0.15))
		for k in [-1, 1]:
			draw_colored_polygon(PackedVector2Array([cabeza + lado * 6 * k - dir * 4, cabeza + lado * 14 * k - dir * 16, cabeza + lado * 13 * k]), pelaje.darkened(0.2))
			draw_circle(cabeza + dir * 4 + lado * 6 * k, 2.5, Color("#ffd040"))
	else:
		var capa := Color("#7a2a20") if en["vida_max"] == 1 or herido else Color("#3a3a48")
		capa = capa.lerp(Color.WHITE, golpe * 0.6)
		draw_circle(p, 22, capa)
		draw_circle(p + dir * 6, 12, Color("#d8b090").lerp(Color.WHITE, golpe * 0.6))
		draw_arc(p + dir * 6, 13, dir.angle() + PI * 0.6, dir.angle() + PI * 1.4, 10, Color("#8a8a90"), 5)   # casco
		draw_circle(p + lado * 22, 13, Color("#5a3a20"))   # escudo
		draw_arc(p + lado * 22, 13, 0, TAU, 16, Color("#2a1a10"), 3)
		draw_line(p - lado * 16, p - lado * 16 + dir * 38, Color("#b0b0b8"), 4)   # hacha
