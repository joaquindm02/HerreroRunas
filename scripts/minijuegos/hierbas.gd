extends Minijuego
## LA INFUSIÓN DE CALIPSO
## Fase 1: elegir las tres hierbas correctas según las pistas de Calipso.
## Fase 2: mantener el fuego bajo. "Lo que no cura el fuego del norte, lo cura la paciencia."

const HIERBAS := [
	{"id": "sauce", "nombre": "Corteza de sauce", "rasgos": ["Corteza", "Crece junto al agua"]},
	{"id": "menta", "nombre": "Menta", "rasgos": ["Hoja verde", "Crece junto al agua"]},
	{"id": "manzanilla", "nombre": "Manzanilla", "rasgos": ["Flor amarilla", "Aroma dulce"]},
	{"id": "adelfa", "nombre": "Adelfa", "rasgos": ["Flor rosada", "Venenosa"]},
	{"id": "salvia", "nombre": "Salvia", "rasgos": ["Hoja plateada", "Aroma suave"]},
	{"id": "ajenjo", "nombre": "Ajenjo", "rasgos": ["Hoja plateada", "Muy amarga"]},
	{"id": "roble", "nombre": "Corteza de roble", "rasgos": ["Corteza", "Crece en el bosque"]},
	{"id": "lavanda", "nombre": "Lavanda", "rasgos": ["Flor morada", "Aroma dulce"]},
]
const CORRECTAS := ["sauce", "manzanilla", "salvia"]
const FONDO := "res://assets/minijuegos/mj_hierbas.png"
const OLLA := "res://assets/minijuegos/sprite_olla.png"
## Centro del caldero en pantalla y boca del caldero (de donde salen las burbujas)
const POS_OLLA := Vector2(640, 440)
const BOCA_OLLA := Vector2(640, 372)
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
	precargar(FONDO)
	precargar(OLLA)
	for h in HIERBAS:
		precargar(_ruta_hierba(h["id"]))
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
			_burbujas.append({"p": BOCA_OLLA + Vector2(_rng.randf_range(-60, 60), 0), "t": 1.0})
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


func _ruta_hierba(id: String) -> String:
	return "res://assets/minijuegos/hierba_%s.png" % id


func _draw() -> void:
	dibujar_fondo(FONDO, 0.15)
	dibujar_franja_titulo()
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
			dibujar_sprite(_ruta_hierba(h["id"]), r.position + Vector2(r.size.x / 2, 56), 3.0)
			texto(r.position + Vector2(0, 124), h["nombre"], 21, Color("#2a1a10"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, Tema.fuente_negrita())
			texto(r.position + Vector2(0, 148), " · ".join(h["rasgos"]), 17, Color("#5a4630"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
		var listo := elegidas.size() == 3
		draw_rect(boton_preparar, Tema.ACENTO if listo else Color("#8a7458"))
		texto(boton_preparar.position + Vector2(0, 34), "Preparar (%d/3)" % elegidas.size(), 24, Tema.FONDO, HORIZONTAL_ALIGNMENT_CENTER, boton_preparar.size.x, Tema.fuente_negrita())
	else:
		draw_texture_rect(calipso, Rect2(120, 140, 160, 160), false)
		draw_rect(Rect2(120, 140, 160, 160), Tema.BORDE, false, 3)
		draw_rect(Rect2(80, 314, 330, 40), Color(Tema.FONDO, 0.8))
		texto(Vector2(92, 342), "«Despacio... sin que hierva.»", 22, Tema.TEXTO)
		# Caldero y fuego (las llamas van delante, lamiendo el fondo del caldero)
		dibujar_sprite(OLLA, POS_OLLA, 4.0)
		var llama := 0.4 + temperatura
		brillo_suave(Vector2(640, 580), 150, Color(1.0, 0.5, 0.15, 0.5 * llama))
		for k in 9:
			var x := 560 + k * 20.0
			var h := (30 + sin(_tiempo * 9 + k) * 10) * llama
			draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 592), Vector2(x, 592 - h * 1.6), Vector2(x + 12, 592)]),
					Color(1.0, 0.4 + 0.3 * (1 - temperatura), 0.1, 0.9))
		for b in _burbujas:
			draw_arc(b["p"], 5, 0, TAU, 10, Color(1, 1, 1, b["t"] * 0.7), 2)
		if temperatura > banda.y + 0.12:
			texto_con_fondo(640, 300, "¡Está hirviendo!", 30, Tema.MALO)
		# Termómetro
		var termo := Rect2(880, 180, 50, 420)
		draw_rect(Rect2(866, 160, 200, 460), Color(Tema.FONDO, 0.7))
		draw_rect(termo, Color("#2a201a"))
		var y_band_top := termo.end.y - banda.y * termo.size.y
		var y_band_bot := termo.end.y - banda.x * termo.size.y
		draw_rect(Rect2(termo.position.x, y_band_top, termo.size.x, y_band_bot - y_band_top), Color("#5a9a4a"))
		draw_rect(Rect2(termo.position.x, termo.position.y, termo.size.x, (1 - banda.y - 0.12) * termo.size.y), Color(Tema.MALO, 0.5))
		var y_t := termo.end.y - temperatura * termo.size.y
		draw_rect(Rect2(termo.position.x - 14, y_t - 4, termo.size.x + 28, 8), Tema.TEXTO)
		draw_rect(termo, Tema.BORDE, false, 3)
		texto(Vector2(950, y_band_top + 30), "Tibio", 22, Tema.BUENO)
		texto(Vector2(950, termo.position.y + 30), "Hirviendo", 22, Tema.MALO)
		# Progreso
		var barra := Rect2(440, 646, 400, 26)
		draw_rect(Rect2(420, 614, 440, 70), Color(Tema.FONDO, 0.8))
		draw_rect(barra, Color("#2a201a"))
		draw_rect(Rect2(barra.position, Vector2(barra.size.x * progreso / meta, barra.size.y)), Color("#7fbf6a"))
		draw_rect(barra, Tema.BORDE, false, 2)
		texto(barra.position + Vector2(0, -8), "Infusión", 20, Tema.TEXTO)
	if aviso_t > 0:
		draw_rect(Rect2(240, 594, 800, 42), Color(Tema.FONDO, 0.85 * minf(aviso_t, 1)))
		texto_centrado(640, 623, aviso, 22, Color(Tema.TEXTO, minf(aviso_t, 1)))
