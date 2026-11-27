extends Minijuego
## COMBATE CONTRA THORGRIM: un anillo se cierra sobre la flecha que indica el
## golpe. Presiona esa flecha justo cuando el anillo llega al centro.
##   modo "huida": esquivas mientras avanzas hacia la mano de Aisha (Gisela ayuda con sus flechas).
##   modo "duelo": bloqueas con la espada maestra hasta quebrar el martillo
##                 (cada compañero amplía el margen de reacción).
## params: modo, objetivo, vidas, ventana (margen en segundos), aviso_inicio /
##         aviso_fin (cuánto tarda el anillo al principio y al final), fintas
##         (probabilidad de que Thorgrim amague y cambie de dirección a mitad del golpe)

const DIRECCIONES := {
	"izquierda": {"accion": "ui_left", "flecha": "←", "vec": Vector2(-1, 0)},
	"arriba": {"accion": "ui_up", "flecha": "↑", "vec": Vector2(0, -1)},
	"derecha": {"accion": "ui_right", "flecha": "→", "vec": Vector2(1, 0)},
	"abajo": {"accion": "ui_down", "flecha": "↓", "vec": Vector2(0, 1)},
}
const CENTRO := Vector2(640, 420)
## La huida ocurre en la Forja de Hefesto; el duelo, frente a la aldea en la batalla final.
const FONDO_HUIDA := "res://assets/backgrounds/forja_hefesto.png"
const FONDO_DUELO := "res://assets/backgrounds/batalla.png"
const MARTILLO := "res://assets/minijuegos/sprite_martillo_thorgrim.png"

var modo := "huida"
var objetivo := 8
var aciertos := 0
var vidas := 3
var vidas_max := 3
var ventana := 0.17         # segundos de margen a cada lado del impacto
var duracion_aviso := 1.15
var aviso_inicio := 1.15
var aviso_fin := 0.72
var fintas := 0.0

var _dir := ""
var _t := 0.0               # tiempo dentro del ataque actual
var _esperando := 0.8       # pausa entre ataques
var _resuelto := false
var _efecto := ""
var _efecto_t := 0.0
var _flecha_gisela := 0.0
var _golpe_anim := 0.0
var _grietas: Array = []
var _tiempo := 0.0
var _finta_pendiente := false
var _finta_destello := 0.0


func _ready() -> void:
	modo = param("modo", "huida")
	objetivo = int(param("objetivo", 8))
	vidas_max = int(param("vidas", 3))
	vidas = vidas_max
	ventana = float(param("ventana", 0.17))
	aviso_inicio = float(param("aviso_inicio", 1.15))
	aviso_fin = float(param("aviso_fin", 0.72))
	fintas = float(param("fintas", 0.0))
	precargar_retratos(["thorgrim", "aisha", "asvald"])
	precargar(FONDO_HUIDA)
	precargar(FONDO_DUELO)
	precargar(MARTILLO)
	if modo == "duelo":
		ventana += 0.025 * aliados()


func texto_controles() -> String:
	var verbo := "esquivar" if modo == "huida" else "bloquear"
	var t := "Controles: flechas del teclado (o W A S D). Presiona la flecha indicada cuando el anillo llegue al centro para %s. Puedes recibir %d golpes." % [verbo, vidas_max - 1]
	if fintas > 0.0:
		t += "\n¡Cuidado! Thorgrim amaga: a veces la flecha cambia a mitad del golpe."
	return t


func texto_bonus() -> String:
	if modo == "huida" and params.get("vars", {}).get("gisela", false):
		return "Gisela está contigo: de vez en cuando sus flechas detendrán a Thorgrim."
	if modo == "duelo" and aliados() > 0:
		return "Tus %d compañeros te dan calma: tienes más tiempo para reaccionar." % aliados()
	return ""


func _nuevo_ataque() -> void:
	var claves := DIRECCIONES.keys()
	_dir = claves[_rng.randi_range(0, claves.size() - 1)]
	_t = 0.0
	_resuelto = false
	var progreso := float(aciertos) / objetivo
	duracion_aviso = lerpf(aviso_inicio, aviso_fin, progreso)
	_finta_pendiente = _rng.randf() < fintas


func _process(delta: float) -> void:
	_tiempo += delta
	aplicar_sacudida(delta)
	_efecto_t = maxf(0.0, _efecto_t - delta)
	_golpe_anim = maxf(0.0, _golpe_anim - delta * 3.0)
	_flecha_gisela = maxf(0.0, _flecha_gisela - delta * 2.0)
	_finta_destello = maxf(0.0, _finta_destello - delta * 3.0)
	if activo:
		if _dir == "":
			_esperando -= delta
			if _esperando <= 0.0:
				_nuevo_ataque()
		else:
			_t += delta
			# Finta: a mitad del aviso el golpe cambia de dirección
			if _finta_pendiente and not _resuelto and _t > duracion_aviso * 0.45:
				_finta_pendiente = false
				var otras: Array = DIRECCIONES.keys().filter(func(d): return d != _dir)
				_dir = otras[_rng.randi_range(0, otras.size() - 1)]
				_finta_destello = 1.0
				Audio.sonar("sword_hit.ogg", 0.35, 1.5)
			# Flecha de Gisela: a veces detiene el ataque por ti
			if modo == "huida" and params.get("vars", {}).get("gisela", false) and not _resuelto \
					and _t > duracion_aviso * 0.5 and aciertos % 3 == 2 and _rng.randf() < delta * 2.0:
				_flecha_gisela = 1.0
				_acierto("¡Una flecha de Gisela lo frena!")
			elif not _resuelto and _t > duracion_aviso + ventana:
				_fallo("¡Te alcanzó el martillo!")
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not activo or _dir == "" or _resuelto:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var presionada := ""
	for d in DIRECCIONES:
		if event.is_action_pressed(DIRECCIONES[d]["accion"]):
			presionada = d
	match event.physical_keycode:
		KEY_A: presionada = "izquierda"
		KEY_W: presionada = "arriba"
		KEY_D: presionada = "derecha"
		KEY_S: presionada = "abajo"
	if presionada == "":
		return
	get_viewport().set_input_as_handled()
	var margen := absf(_t - duracion_aviso)
	if presionada == _dir and margen <= ventana:
		_acierto("¡Perfecto!" if margen < ventana / 3.0 else ("¡Esquivado!" if modo == "huida" else "¡Bloqueado!"))
	elif presionada != _dir:
		_fallo("Hacia el otro lado...")
	else:
		_fallo("¡Demasiado pronto!" if _t < duracion_aviso else "¡Demasiado tarde!")


func _acierto(texto_efecto: String) -> void:
	_resuelto = true
	aciertos += 1
	_efecto = texto_efecto
	_efecto_t = 0.9
	_golpe_anim = 1.0
	sacudir(5.0)
	Audio.sonar("clang.ogg" if modo == "duelo" else "sword_hit.ogg", 0.9, _rng.randf_range(0.9, 1.15))
	if modo == "duelo":
		_grietas.append([Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-24, 24)), _rng.randf() * TAU])
	_terminar_ataque()
	if aciertos >= objetivo:
		if modo == "huida":
			ganar("Alcanzas la mano de Aisha justo a tiempo y ella te arrastra detrás de la columna.")
		else:
			ganar("Su martillo choca contra la espada maestra... y es el martillo el que se quiebra.")


func _fallo(texto_efecto: String) -> void:
	_resuelto = true
	vidas -= 1
	_efecto = texto_efecto
	_efecto_t = 0.9
	sacudir(20.0)
	Audio.sonar("crash.ogg", 0.8)
	_terminar_ataque()
	if vidas <= 0:
		if modo == "huida":
			perder("Thorgrim es demasiado fuerte para enfrentarlo de frente. Mira sus golpes con calma y vuelve a intentarlo.")
		else:
			perder("La rabia de Thorgrim te supera. Respira: la calma que aprendiste en el viaje es tu mejor arma.")


func _terminar_ataque() -> void:
	_dir = ""
	_esperando = _rng.randf_range(0.35, 0.7)


func _draw() -> void:
	draw_set_transform(desplazamiento())
	dibujar_fondo(FONDO_HUIDA if modo == "huida" else FONDO_DUELO, 0.35)
	if modo == "huida":
		draw_rect(Rect2(0, 626, 1280, 94), Color(Tema.FONDO, 0.75))   # camino hacia Aisha
	# Thorgrim
	var thor := retrato("thorgrim")
	var empuje := Vector2.ZERO
	if _dir != "":
		var tt := clampf(_t / duracion_aviso, 0, 1)
		empuje = DIRECCIONES[_dir]["vec"] * -18.0 * tt
	var r_thor := Rect2(Vector2(CENTRO.x - 120, 80) + empuje, Vector2(240, 240))
	draw_rect(r_thor.grow(6), Tema.BORDE)
	draw_texture_rect(thor, r_thor, false)
	draw_rect(Rect2(r_thor.position.x, r_thor.end.y + 6, r_thor.size.x, 38), Color(Tema.FONDO, 0.85))
	texto_centrado(r_thor.get_center().x, r_thor.end.y + 34, "Thorgrim", 24, Tema.ACENTO, Tema.fuente_titulo())
	# Martillo (en duelo, con grietas)
	var pos_martillo := Vector2(CENTRO.x + 210, 190)
	dibujar_sprite(MARTILLO, pos_martillo, 3.0)
	var cabeza := pos_martillo + Vector2(0, -62)   # centro de la cabeza del martillo
	for g in _grietas:
		var c: Vector2 = cabeza + g[0] * Vector2(1.4, 0.8)
		var a: float = g[1]
		draw_polyline(PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * 18, c + Vector2(cos(a + 0.6), sin(a + 0.6)) * 30]), Color("#120c0a"), 2)
	# Indicador del ataque
	var c_ind := Vector2(CENTRO.x, 480)
	draw_circle(c_ind, 56, Color(Tema.FONDO, 0.8))
	draw_arc(c_ind, 56, 0, TAU, 48, Tema.BORDE, 3)
	if _dir != "":
		var tt := clampf(_t / duracion_aviso, 0, 1.2)
		var r := lerpf(190.0, 56.0, minf(tt, 1.0))
		var en_ventana := absf(_t - duracion_aviso) <= ventana
		draw_arc(c_ind, r, 0, TAU, 64, Tema.ACENTO_CLARO if en_ventana else Tema.ACENTO, 5)
		texto_centrado(c_ind.x, c_ind.y + 26, DIRECCIONES[_dir]["flecha"], 72, Tema.TEXTO.lerp(Tema.MALO, _finta_destello), Tema.fuente_negrita())
		if _finta_destello > 0:
			texto_centrado(c_ind.x, c_ind.y - 72, "¡Finta!", 26, Color(Tema.MALO, _finta_destello), Tema.fuente_negrita())
		# rastro del golpe desde la dirección del ataque
		var desde: Vector2 = c_ind + DIRECCIONES[_dir]["vec"] * 260
		draw_line(desde, desde.lerp(c_ind, minf(tt, 1.0)), Color(1, 0.6, 0.3, 0.35), 10)
	if _efecto_t > 0:
		var col := Tema.ACENTO_CLARO if (_efecto.begins_with("¡P") or _efecto.begins_with("¡E") or _efecto.begins_with("¡B") or _efecto.begins_with("¡U")) else Tema.MALO
		texto_centrado(CENTRO.x, c_ind.y + 110, _efecto, 30, Color(col, minf(_efecto_t * 2, 1)), Tema.fuente_negrita())
	if _golpe_anim > 0:
		draw_circle(c_ind, 70 + 60 * (1 - _golpe_anim), Color(1, 0.85, 0.5, 0.4 * _golpe_anim))
	if _flecha_gisela > 0:
		var x := lerpf(0, 1280, 1 - _flecha_gisela)
		draw_line(Vector2(x - 60, 260), Vector2(x, 250), Color("#d8c8a0"), 4)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 244), Vector2(x + 14, 250), Vector2(x, 256)]), Color("#c8c8d0"))
	# HUD
	draw_rect(Rect2(0, 0, 1280, 64), Color(Tema.FONDO, 0.8))
	texto(Vector2(30, 42), params.get("titulo", "Combate"), 30, Tema.ACENTO, HORIZONTAL_ALIGNMENT_LEFT, -1, Tema.fuente_titulo())
	dibujar_corazones(Vector2(1120, 20), vidas, vidas_max)
	var barra := Rect2(440, 24, 400, 20)
	draw_rect(barra, Color("#2a201a"))
	draw_rect(Rect2(barra.position, Vector2(barra.size.x * float(aciertos) / objetivo, barra.size.y)), Tema.BUENO if modo == "huida" else Tema.ACENTO)
	draw_rect(barra, Tema.BORDE, false, 2)
	var etiqueta := "Hacia Aisha" if modo == "huida" else "Martillo de Thorgrim"
	texto_centrado(640, 58, etiqueta, 14, Tema.APAGADO)
	if modo == "huida":
		var aisha := retrato("aisha")
		draw_texture_rect(aisha, Rect2(1180, 638, 72, 72), false)
		draw_rect(Rect2(1180, 638, 72, 72), Tema.BORDE, false, 3)
		var asv := retrato("asvald")
		var x_a := lerpf(30, 1096, float(aciertos) / objetivo)
		draw_texture_rect(asv, Rect2(x_a, 638, 72, 72), false)
		draw_rect(Rect2(x_a, 638, 72, 72), Tema.BORDE, false, 3)
