extends Minijuego
## LA INFUSIÓN DE CALIPSO
## Fase 1: elegir las tres hierbas correctas según las pistas de Calipso.
## Fase 2: mantener el fuego bajo. "Lo que no cura el fuego del norte, lo cura la paciencia."

const HIERBAS := [
	{"id": "sauce", "nombre": "Corteza de sauce", "rasgos": ["Corteza", "Crece junto al agua"], "color": Color("#8a6a44"), "forma": "corteza"},
	{"id": "menta", "nombre": "Menta", "rasgos": ["Hoja verde", "Crece junto al agua"], "color": Color("#5aa04a"), "forma": "hoja"},
	{"id": "manzanilla", "nombre": "Manzanilla", "rasgos": ["Flor amarilla", "Aroma dulce"], "color": Color("#f0d060"), "forma": "flor"},
	{"id": "adelfa", "nombre": "Adelfa", "rasgos": ["Flor rosada", "Venenosa"], "color": Color("#e07a9a"), "forma": "flor"},
	{"id": "salvia", "nombre": "Salvia", "rasgos": ["Hoja plateada", "Aroma suave"], "color": Color("#a8b8a8"), "forma": "hoja"},
	{"id": "ajenjo", "nombre": "Ajenjo", "rasgos": ["Hoja plateada", "Muy amarga"], "color": Color("#b8c4b0"), "forma": "hoja"},
	{"id": "roble", "nombre": "Corteza de roble", "rasgos": ["Corteza", "Crece en el bosque"], "color": Color("#5a4030"), "forma": "corteza"},
	{"id": "lavanda", "nombre": "Lavanda", "rasgos": ["Flor morada", "Aroma dulce"], "color": Color("#9a7ad0"), "forma": "flor"},
]
const CORRECTAS := ["sauce", "manzanilla", "salvia"]
const PISTAS := [
	"«Una corteza... de las que crecen junto al agua.»",
	"«Una flor amarilla, de aroma dulce.»",
	"«Y una hoja plateada, pero nada amargo: lo amargo no cura.»",
]

var fase := 1
var orden: Array = []
var elegidas: Array = []
var tarjetas: Array = []       # Rect2 por tarjeta
var boton_preparar := Rect2(520, 640, 240, 50)
var aviso := ""
var aviso_t := 0.0
var _hover := -1

# fase 2
var temperatura := 0.3       # 0 frío - 1 hirviendo
var progreso := 0.0
var meta := 8.0
var sobrecalor := 0.0
var _tiempo := 0.0
var _burbujas: Array = []

## Banda de temperatura buena (se puede achicar con el parámetro "banda")
var banda := Vector2(0.45, 0.68)
## Si Calipso dice cuántas hierbas están mal (parámetro "cuantas_malas")
var cuantas_malas := true


func _ready() -> void:
	precargar_retratos(["calipso"])
	meta = float(param("meta", 8.0))
	var b: Array = param("banda", [0.45, 0.68])
	banda = Vector2(float(b[0]), float(b[1]))
	cuantas_malas = bool(param("cuantas_malas", true))
	orden = range(HIERBAS.size())
	orden.shuffle()
	for i in orden.size():
		var col := i % 4
		var fila := floori(i / 4.0)
		tarjetas.append(Rect2(150 + col * 250, 250 + fila * 180, 230, 160))


func texto_controles() -> String:
	return "Controles: clic en las hierbas para elegirlas y en «Preparar». Luego mantén Espacio (o el clic) para avivar el fuego sin dejar que hierva."


func _process(delta: float) -> void:
	_tiempo += delta
	aviso_t = maxf(0.0, aviso_t - delta)
	if fase == 2 and activo:
		var soplando := Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		var rafaga := sin(_tiempo * 1.7) * 0.04 + sin(_tiempo * 4.3) * 0.03
		temperatura += ((0.55 if soplando else -0.28) + rafaga) * delta
		temperatura = clampf(temperatura, 0.0, 1.0)
		if temperatura >= banda.x and temperatura <= banda.y:
			progreso += delta
		if temperatura > banda.y + 0.12:
			sobrecalor += delta
			if sobrecalor > 1.5:
				perder("El agua hirvió: el fuego del norte quemó las hierbas. Calipso te pide paciencia.")
		else:
			sobrecalor = maxf(0.0, sobrecalor - delta * 0.5)
		if _rng.randf() < temperatura * 0.6:
			_burbujas.append({"p": Vector2(_rng.randf_range(560, 720), 470), "t": 1.0})
		if progreso >= meta:
			ganar("La infusión huele a río y a flores. Calipso sonríe por primera vez.")
	for b in _burbujas:
		b["p"].y -= 60 * delta
		b["t"] -= delta * 1.5
	_burbujas = _burbujas.filter(func(b): return b["t"] > 0)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and fase == 1:
		_hover = -1
		for i in tarjetas.size():
			if tarjetas[i].has_point(event.position):
				_hover = i
	if not activo or fase != 1:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for i in tarjetas.size():
			if tarjetas[i].has_point(event.position):
				var id: String = HIERBAS[orden[i]]["id"]
				if id in elegidas:
					elegidas.erase(id)
				elif elegidas.size() < 3:
					elegidas.append(id)
					Audio.sonar("sword_cut.mp3", 0.25, 1.8)
				else:
					_avisar("Solo caben tres hierbas en la olla.")
				return
		if boton_preparar.has_point(event.position):
			_preparar()


func _preparar() -> void:
	if elegidas.size() < 3:
		_avisar("Calipso: «Necesito tres hierbas.»")
		return
	var malas := 0
	for id in elegidas:
		if not id in CORRECTAS:
			malas += 1
	if malas == 0:
		fase = 2
		Audio.sonar("clang.ogg", 0.4, 1.5)
	else:
		if cuantas_malas:
			_avisar("Calipso, en voz baja: «%s»" % ("Hay una que no es..." if malas == 1 else "Hay %d que no son..." % malas))
		else:
			_avisar("Calipso niega con la cabeza: «Así no...»")


func _avisar(s: String) -> void:
	aviso = s
	aviso_t = 2.5


func _dibujar_hierba(c: Vector2, h: Dictionary, escala := 1.0) -> void:
	var col: Color = h["color"]
	match h["forma"]:
		"hoja":
			for k in 3:
				var a := -0.6 + k * 0.6
				var dir := Vector2(sin(a), -cos(a))
				var base := c + Vector2(0, 20) * escala
				var punta := base + dir * 46 * escala
				var lado := dir.orthogonal() * 12 * escala
				draw_colored_polygon(PackedVector2Array([base, (base + punta) / 2 + lado, punta, (base + punta) / 2 - lado]), col)
				draw_line(base, punta, col.darkened(0.3), 2)
		"flor":
			draw_line(c + Vector2(0, 30) * escala, c, Color("#4a7a3a"), 3)
			for k in 6:
				var a := TAU * k / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * 12 * escala, 9 * escala, col)
			draw_circle(c, 7 * escala, Color("#f8e8a0") if col != Color("#f0d060") else Color("#c08a20"))
		"corteza":
			draw_rect(Rect2(c - Vector2(16, 26) * escala, Vector2(32, 52) * escala), col)
			for k in 4:
				draw_line(c + Vector2(-12 + k * 8, -24) * escala, c + Vector2(-10 + k * 8, 24) * escala, col.darkened(0.35), 2)


func _draw() -> void:
	fondo_degradado(Color("#c8b890"), Color("#7a6848"))
	for i in 7:
		var x := 60 + i * 200.0
		draw_rect(Rect2(x, 40, 34, 200), Color("#e8e0d0", 0.35))
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.85))
	texto(Vector2(30, 42), params.get("titulo", "La infusión de Calipso"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	var calipso := retrato("calipso")
	if fase == 1:
		draw_texture_rect(calipso, Rect2(150, 86, 140, 140), false)
		draw_rect(Rect2(150, 86, 140, 140), Tema.BORDE, false, 3)
		draw_rect(Rect2(306, 86, 830, 140), Color(Tema.PANEL, 0.92))
		for i in PISTAS.size():
			texto(Vector2(326, 124 + i * 38), PISTAS[i], 23, Tema.TEXTO)
		for i in tarjetas.size():
			var h: Dictionary = HIERBAS[orden[i]]
			var r: Rect2 = tarjetas[i]
			var sel: bool = h["id"] in elegidas
			draw_rect(r, Color("#f2e8d2") if not sel else Color("#ffe6b0"))
			draw_rect(r, Tema.ACENTO if sel else (Tema.ACENTO_CLARO if i == _hover else Color("#8a7458")), false, 4 if sel else 2)
			_dibujar_hierba(r.position + Vector2(r.size.x / 2, 54), h)
			texto(r.position + Vector2(0, 112), h["nombre"], 21, Color("#2a1a10"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, Tema.fuente_negrita())
			texto(r.position + Vector2(0, 140), " · ".join(h["rasgos"]), 17, Color("#5a4630"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var listo := elegidas.size() == 3
		draw_rect(boton_preparar, Tema.ACENTO if listo else Color("#8a7458"))
		texto(boton_preparar.position + Vector2(0, 34), "Preparar (%d/3)" % elegidas.size(), 24, Tema.FONDO, HORIZONTAL_ALIGNMENT_CENTER, boton_preparar.size.x, Tema.fuente_negrita())
	else:
		draw_texture_rect(calipso, Rect2(120, 140, 160, 160), false)
		draw_rect(Rect2(120, 140, 160, 160), Tema.BORDE, false, 3)
		texto(Vector2(90, 340), "«Despacio... sin que hierva.»", 22, Color("#2a1a10"))
		# Olla y fuego
		var llama := 0.4 + temperatura
		for k in 9:
			var x := 560 + k * 20.0
			var h := (30 + sin(_tiempo * 9 + k) * 10) * llama
			draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 600), Vector2(x, 600 - h * 1.6), Vector2(x + 12, 600)]),
					Color(1.0, 0.4 + 0.3 * (1 - temperatura), 0.1, 0.9))
		draw_colored_polygon(PackedVector2Array([Vector2(520, 460), Vector2(760, 460), Vector2(730, 580), Vector2(550, 580)]), Color("#3a3a42"))
		draw_rect(Rect2(510, 450, 260, 16), Color("#55555e"))
		draw_rect(Rect2(530, 452, 220, 10), Color("#7a9a60").lerp(Color("#c8a040"), progreso / meta))
		for b in _burbujas:
			draw_arc(b["p"], 5, 0, TAU, 10, Color(1, 1, 1, b["t"] * 0.7), 2)
		if temperatura > banda.y + 0.12:
			texto_centrado(640, 420, "¡Está hirviendo!", 30, Tema.MALO, Tema.fuente_negrita())
		# Termómetro
		var termo := Rect2(880, 180, 50, 420)
		draw_rect(termo, Color("#2a201a"))
		var y_band_top := termo.end.y - banda.y * termo.size.y
		var y_band_bot := termo.end.y - banda.x * termo.size.y
		draw_rect(Rect2(termo.position.x, y_band_top, termo.size.x, y_band_bot - y_band_top), Color("#5a9a4a"))
		draw_rect(Rect2(termo.position.x, termo.position.y, termo.size.x, (1 - banda.y - 0.12) * termo.size.y), Color(Tema.MALO, 0.5))
		var y_t := termo.end.y - temperatura * termo.size.y
		draw_rect(Rect2(termo.position.x - 14, y_t - 4, termo.size.x + 28, 8), Tema.TEXTO)
		draw_rect(termo, Tema.BORDE, false, 3)
		texto(Vector2(950, y_band_top + 30), "Tibio", 22, Color("#2a1a10"))
		texto(Vector2(950, termo.position.y + 30), "Hirviendo", 22, Tema.MALO)
		# Progreso
		var barra := Rect2(440, 640, 400, 26)
		draw_rect(barra, Color("#2a201a"))
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * progreso / meta, barra.size.y)), Color("#7fbf6a"))
		draw_rect(barra, Tema.BORDE, false, 2)
		texto(barra.position + Vector2(0, -10), "Infusión", 20, Color("#2a1a10"))
	if aviso_t > 0:
		draw_rect(Rect2(240, 594, 800, 42), Color(Tema.FONDO, 0.85 * minf(aviso_t, 1)))
		texto_centrado(640, 623, aviso, 22, Color(Tema.TEXTO, minf(aviso_t, 1)))
