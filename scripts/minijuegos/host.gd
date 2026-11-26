extends Control
## Muestra un minijuego sobre la novela: introducción -> juego -> resultado.
## Si el jugador pierde, puede reintentar sin castigo tantas veces como quiera,
## y después de varios intentos se le ofrece bajar la dificultad.
## En builds de depuración, F9 gana el minijuego al instante (útil para probar).

signal completado

const Tema := preload("res://scripts/ui/tema.gd")
const ESCENAS := {
	"forja": "res://scenes/minijuegos/forja.tscn",
	"tormenta": "res://scenes/minijuegos/tormenta.tscn",
	"estrellas": "res://scenes/minijuegos/estrellas.tscn",
	"hierbas": "res://scenes/minijuegos/hierbas.tscn",
	"anillos": "res://scenes/minijuegos/anillos.tscn",
	"combate": "res://scenes/minijuegos/combate.tscn",
	"vision": "res://scenes/minijuegos/vision.tscn",
	"sendero": "res://scenes/minijuegos/sendero.tscn",
	"lobos": "res://scenes/minijuegos/lobos.tscn",
	"palabras": "res://scenes/minijuegos/palabras.tscn",
}

## Intentos fallidos antes de ofrecer bajar la dificultad
const FALLOS_PARA_OFRECER_AYUDA := 3

var id_juego := ""
var params: Dictionary = {}
## Entrada de data/mundo.json (para recalcular los parámetros si cambia la dificultad)
var cfg: Dictionary = {}
## Datos que pone la novela (no vienen de mundo.json) y se conservan al cambiar la dificultad
const DATOS_DE_PARTIDA := ["aliados", "vars", "inv", "lista_aliados"]
var fallos_seguidos := 0
var juego: Minijuego
var intentos := 0

var _area: Control
var _velo: ColorRect
var _panel: PanelContainer
var _titulo: Label
var _cuerpo: RichTextLabel
var _botones: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_area = Control.new()
	_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_area.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_area)
	_velo = ColorRect.new()
	_velo.color = Color(Tema.FONDO, 0.72)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_velo)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(720, 0)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	_panel.add_child(v)
	_titulo = Label.new()
	_titulo.theme_type_variation = "Subtitulo"
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titulo)
	_cuerpo = RichTextLabel.new()
	_cuerpo.bbcode_enabled = true
	_cuerpo.fit_content = true
	_cuerpo.scroll_active = false
	_cuerpo.custom_minimum_size = Vector2(680, 0)
	v.add_child(_cuerpo)
	_botones = HBoxContainer.new()
	_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	_botones.add_theme_constant_override("separation", 16)
	v.add_child(_botones)
	Juego.dificultad_cambiada.connect(_al_cambiar_dificultad)


## Prepara el minijuego y muestra su introducción
func iniciar(id: String, datos: Dictionary, config := {}) -> void:
	id_juego = id
	params = datos
	cfg = config
	_crear_juego()
	_titulo.text = params.get("titulo", "Minijuego")
	_mostrar_panel(_texto_intro(), [["Comenzar", _empezar]])


func _texto_intro() -> String:
	var t := "%s\n\n[color=#a8998a]%s[/color]" % [params.get("intro", ""), juego.texto_controles()]
	var bonus := juego.texto_bonus()
	if bonus != "":
		t += "\n[color=#7fbf6a]%s[/color]" % bonus
	if params.has("dificultad"):
		t += "\n[color=#a8998a]Dificultad: [b]%s[/b] (se cambia en el menú Esc)[/color]" % Juego.NOMBRES_DIFICULTAD.get(params["dificultad"], "")
	return t


func _crear_juego() -> void:
	if juego:
		juego.queue_free()
	var escena: PackedScene = load(ESCENAS[id_juego])
	juego = escena.instantiate()
	juego.configurar(params)
	_area.add_child(juego)
	juego.terminado.connect(_al_terminar)


func _mostrar_panel(bbcode: String, botones: Array) -> void:
	_cuerpo.text = "[center]%s[/center]" % bbcode
	for b in _botones.get_children():
		b.queue_free()
	var primero: Button = null
	for par in botones:
		var b := Button.new()
		b.text = par[0]
		b.custom_minimum_size = Vector2(200, 52)
		b.pressed.connect(par[1])
		b.disabled = true   # se habilita en un instante (evita pulsaciones accidentales)
		_botones.add_child(b)
		if primero == null:
			primero = b
	_velo.show()
	_panel.show()
	_panel.modulate.a = 0.0
	await get_tree().process_frame
	_panel.reset_size()
	_panel.position = (size - _panel.size) / 2.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(0.5).timeout
	for b in _botones.get_children():
		if is_instance_valid(b):
			b.disabled = false
	if primero and is_instance_valid(primero):
		primero.grab_focus()


func _empezar() -> void:
	_velo.hide()
	_panel.hide()
	intentos += 1
	juego.comenzar()


func _al_terminar(exito: bool) -> void:
	await get_tree().create_timer(0.7).timeout
	if exito:
		Audio.sonar("sword_cut.mp3", 0.6)
		var msg := juego.mensaje if juego.mensaje != "" else "La historia continúa."
		_titulo.text = "¡Lo lograste!"
		_mostrar_panel(msg, [["Continuar", _salir]])
	else:
		fallos_seguidos += 1
		var msg := juego.mensaje if juego.mensaje != "" else "No pasa nada: puedes intentarlo otra vez."
		_titulo.text = "Todavía no..."
		var botones := [["Reintentar", _reintentar]]
		var menor := _dificultad_menor()
		if menor != "" and fallos_seguidos >= FALLOS_PARA_OFRECER_AYUDA:
			msg += "\n[color=#a8998a]¿Se está poniendo duro? Puedes bajar la dificultad de los minijuegos.[/color]"
			botones.append(["Bajar a %s" % Juego.NOMBRES_DIFICULTAD[menor], _bajar_dificultad.bind(menor)])
		else:
			msg += "\n[color=#a8998a]Reintenta sin castigo, todas las veces que necesites.[/color]"
		_mostrar_panel(msg, botones)


func _reintentar() -> void:
	_rehacer_params()
	_crear_juego()
	_empezar()


## Nivel inmediatamente más fácil que el de este minijuego ("" si ya es Fácil)
func _dificultad_menor() -> String:
	if cfg.is_empty():
		return ""
	var i := Juego.DIFICULTADES.find(params.get("dificultad", "facil"))
	return Juego.DIFICULTADES[i - 1] if i > 0 else ""


func _bajar_dificultad(nivel: String) -> void:
	Juego.poner_dificultad(nivel)
	fallos_seguidos = 0
	_reintentar()


## Si la dificultad cambió (en el menú Esc o con «Bajar»), recalcula los
## parámetros conservando los datos de la partida (aliados, vars, inventario).
func _rehacer_params() -> void:
	if cfg.is_empty() or params.get("dificultad", "") == Juego.dificultad():
		return
	var nuevos := Juego.params_minijuego(cfg)
	for k in DATOS_DE_PARTIDA:
		if params.has(k):
			nuevos[k] = params[k]
	params = nuevos


## Cambiaron la dificultad en el menú Esc: si el minijuego no está en curso
## (introducción o resultado), se prepara de nuevo con los parámetros nuevos.
func _al_cambiar_dificultad(_nivel: String) -> void:
	if juego == null or juego.activo or cfg.is_empty():
		return
	_rehacer_params()
	_crear_juego()
	if intentos == 0:
		_cuerpo.text = "[center]%s[/center]" % _texto_intro()
		await get_tree().process_frame
		_panel.reset_size()
		_panel.position = (size - _panel.size) / 2.0


func _salir() -> void:
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	await tw.finished
	completado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		if juego and juego.activo:
			juego.ganar("(Atajo de depuración F9)")
			get_viewport().set_input_as_handled()
