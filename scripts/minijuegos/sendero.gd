extends Minijuego
## EL SENDERO DE GISELA: Gisela avanza por el bosque y deja huellas que se
## borran con el tiempo. Síguelas hasta el roble: fuera del sendero hay trampas
## para lobos. Si te quedas atrás, las huellas desaparecen y tendrás que adivinar.
## params: columnas, filas, paso (segundos que tarda Gisela en cada casilla),
##         huella (segundos que dura una huella), espera (Gisela te espera si
##         te saca más de N casillas de ventaja; 0 = nunca espera), vidas,
##         ayuda (tras caer en una trampa, las huellas vuelven a aparecer)

var origen := Vector2(240, 104)
var columnas := 9
var filas := 7
var tam := 80.0
var paso := 0.9
var duracion_huella := 5.0
var espera := 4
var vidas := 3
var vidas_max := 3
var ayuda := true

var camino: Array = []        # casillas (Vector2i) en orden, de abajo hacia el roble
var huellas: Dictionary = {}  # Vector2i -> segundos restantes
var trampas: Dictionary = {}  # Vector2i -> segundos de animación (trampas descubiertas)
var jugador := Vector2i.ZERO
var indice_jugador := 0       # casilla del camino más avanzada que pisó el jugador
var gisela := 0               # índice de Gisela en el camino
var _t_gisela := 0.0
var _arboles: Array = []
var _tiempo := 0.0
var _aviso := ""
var _aviso_t := 0.0


func _ready() -> void:
	columnas = clampi(int(param("columnas", 9)), 5, 11)
	filas = clampi(int(param("filas", 7)), 4, 8)
	tam = minf(800.0 / columnas, 560.0 / filas)
	origen = Vector2(640.0 - columnas * tam / 2.0, 104.0 + (560.0 - filas * tam) / 2.0)
	paso = float(param("paso", 0.9))
	duracion_huella = float(param("huella", 5.0))
	espera = int(param("espera", 4))
	vidas_max = int(param("vidas", 3))
	vidas = vidas_max
	ayuda = bool(param("ayuda", true))
	precargar_retratos(["gisela", "asvald"])
	_generar_camino()
	jugador = camino[0]
	huellas[camino[0]] = duracion_huella
	for i in 26:
		_arboles.append({"p": Vector2(_rng.randf_range(0, 1280), _rng.randf_range(60, 720)), "r": _rng.randf_range(30, 70)})


## Camino aleatorio de la fila de abajo a la de arriba, con desvíos laterales.
func _generar_camino() -> void:
	var c := Vector2i(int(columnas / 2.0), filas - 1)
	camino = [c]
	var laterales := 0
	while c.y > 0:
		var opciones: Array = []
		if laterales < 2:
			for dx in [-1, 1]:
				var n := Vector2i(c.x + dx, c.y)
				if n.x >= 0 and n.x < columnas and not n in camino:
					opciones.append(n)
		if opciones.is_empty() or _rng.randf() < 0.45:
			c = Vector2i(c.x, c.y - 1)
			laterales = 0
		else:
			c = opciones[_rng.randi_range(0, opciones.size() - 1)]
			laterales += 1
		camino.append(c)


func texto_controles() -> String:
	var t := "Controles: flechas (o W A S D) o clic en una casilla vecina. Pisa solo donde Gisela dejó huellas: se borran en %d segundos. Puedes caer en %d trampas." % [int(duracion_huella), vidas_max - 1]
	if ayuda:
		t += "\nSi caes en una trampa, Gisela vuelve a marcarte el camino."
	return t


func _process(delta: float) -> void:
	_tiempo += delta
	aplicar_sacudida(delta)
	_aviso_t = maxf(0.0, _aviso_t - delta)
	for k in huellas.keys():
		huellas[k] -= delta
		if huellas[k] <= 0.0:
			huellas.erase(k)
	for k in trampas.keys():
		trampas[k] = maxf(0.0, trampas[k] - delta)
	if activo and gisela < camino.size() - 1:
		_t_gisela += delta
		var lejos := espera > 0 and gisela - indice_jugador >= espera
		if _t_gisela >= paso and not lejos:
			_t_gisela = 0.0
			gisela += 1
			huellas[camino[gisela]] = duracion_huella
	queue_redraw()


func _mover(dir: Vector2i) -> void:
	if not activo:
		return
	var destino := jugador + dir
	if destino.x < 0 or destino.x >= columnas or destino.y < 0 or destino.y >= filas:
		return
	var i := camino.find(destino)
	if i == -1 or i > gisela:
		# Fuera del sendero (o más adelante que Gisela): trampa
		trampas[destino] = 1.0
		vidas -= 1
		sacudir(16.0)
		Audio.sonar("crash.ogg", 0.8, 1.2)
		if vidas <= 0:
			perder("Una trampa para lobos se cierra en tu bota. Gisela te ayuda a soltarte: «Mira dónde piso, vikingo».")
			return
		_avisar("¡Una trampa! Vuelves atrás con cuidado.")
		if ayuda:
			for k in range(indice_jugador, gisela + 1):
				huellas[camino[k]] = maxf(huellas.get(camino[k], 0.0), 2.5)
		return
	jugador = destino
	indice_jugador = maxi(indice_jugador, i)
	Audio.sonar("sword_cut.mp3", 0.12, 2.2)
	if i == camino.size() - 1:
		ganar("Llegan al roble más viejo del bosque. En su corteza hay un mensaje grabado.")


func _avisar(s: String) -> void:
	_aviso = s
	_aviso_t = 2.0


func _casilla_en(p: Vector2) -> Vector2i:
	var q := ((p - origen) / tam).floor()
	return Vector2i(int(q.x), int(q.y))


func _rect(c: Vector2i) -> Rect2:
	return Rect2(origen + Vector2(c) * tam, Vector2(tam, tam))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var d := _casilla_en(event.position) - jugador
		if absi(d.x) + absi(d.y) == 1:
			_mover(d)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var d := Vector2i.ZERO
	if event.is_action_pressed("ui_left") or event.physical_keycode == KEY_A:
		d = Vector2i.LEFT
	elif event.is_action_pressed("ui_right") or event.physical_keycode == KEY_D:
		d = Vector2i.RIGHT
	elif event.is_action_pressed("ui_up") or event.physical_keycode == KEY_W:
		d = Vector2i.UP
	elif event.is_action_pressed("ui_down") or event.physical_keycode == KEY_S:
		d = Vector2i.DOWN
	if d != Vector2i.ZERO:
		_mover(d)
		get_viewport().set_input_as_handled()


func _draw() -> void:
	draw_set_transform(desplazamiento())
	fondo_degradado(Color("#0a120c"), Color("#16241a"))
	for a in _arboles:
		draw_circle(a["p"], a["r"], Color("#0c1a10"))
	# Tablero: suelo del bosque
	for y in filas:
		for x in columnas:
			var c := Vector2i(x, y)
			var r := _rect(c).grow(-3)
			var tono := 0.04 * float((x * 7 + y * 3) % 3)
			draw_rect(r, Color(0.13 + tono, 0.19 + tono, 0.12, 1.0))
	# Roble al final del camino
	var fin: Vector2 = _rect(camino[-1]).get_center()
	draw_circle(fin + Vector2(0, -tam * 0.1), tam * 0.42, Color("#2a4a22"))
	draw_rect(Rect2(fin + Vector2(-8, 0), Vector2(16, tam * 0.4)), Color("#4a3020"))
	# Huellas (se desvanecen)
	for c in huellas:
		var a := clampf(huellas[c] / 1.5, 0.0, 1.0)
		var centro := _rect(c).get_center()
		for lado in [-1, 1]:
			var p: Vector2 = centro + Vector2(lado * tam * 0.12, lado * tam * 0.1)
			draw_set_transform(p + desplazamiento(), 0.0, Vector2(0.6, 1.0))
			draw_circle(Vector2.ZERO, tam * 0.11, Color(0.85, 0.75, 0.5, 0.8 * a))
		draw_set_transform(desplazamiento())
	# Trampas descubiertas
	for c in trampas:
		var centro := _rect(c).get_center()
		var abierta: float = trampas[c]
		draw_arc(centro, tam * 0.3, 0, TAU, 20, Color("#8a8a90"), 4)
		for k in 8:
			var ang := TAU * k / 8.0
			draw_line(centro + Vector2(cos(ang), sin(ang)) * tam * 0.18, centro + Vector2(cos(ang), sin(ang)) * tam * 0.3, Color("#b0b0b8"), 3)
		if abierta > 0:
			draw_circle(centro, tam * 0.45 * abierta, Color(Tema.MALO, 0.4 * abierta))
	# Gisela y Asvald
	var rg := _rect(camino[gisela]).grow(-tam * 0.18)
	draw_texture_rect(retrato("gisela"), rg, false)
	draw_rect(rg, Tema.BUENO, false, 3)
	var rj := _rect(jugador).grow(-tam * 0.12)
	draw_texture_rect(retrato("asvald"), rj, false)
	draw_rect(rj, Tema.ACENTO_CLARO, false, 3)
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.85))
	texto(Vector2(30, 42), params.get("titulo", "El sendero de Gisela"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	dibujar_corazones(Vector2(1100, 18), vidas, vidas_max)
	if espera > 0 and gisela - indice_jugador >= espera and gisela < camino.size() - 1:
		texto_centrado(640, 700, "Gisela se detiene y te espera...", 20, Tema.APAGADO)
	if _aviso_t > 0:
		texto_centrado(640, 90, _aviso, 22, Color(Tema.MALO, minf(_aviso_t, 1.0)))
