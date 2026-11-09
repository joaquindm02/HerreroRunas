extends Control
## Muestra un minijuego sobre la novela: introducción -> juego -> resultado.
## Si el jugador pierde, puede reintentar sin castigo tantas veces como quiera.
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
}

var id_juego := ""
var params: Dictionary = {}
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


## Prepara el minijuego y muestra su introducción
func iniciar(id: String, datos: Dictionary) -> void:
	id_juego = id
	params = datos
	_crear_juego()
	_titulo.text = params.get("titulo", "Minijuego")
	var t := "%s\n\n[color=#a8998a]%s[/color]" % [params.get("intro", ""), juego.texto_controles()]
	var bonus := juego.texto_bonus()
	if bonus != "":
		t += "\n[color=#7fbf6a]%s[/color]" % bonus
	_mostrar_panel(t, [["Comenzar", _empezar]])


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
		var msg := juego.mensaje if juego.mensaje != "" else "No pasa nada: puedes intentarlo otra vez."
		_titulo.text = "Todavía no..."
		_mostrar_panel(msg + "\n[color=#a8998a]Reintenta sin castigo, todas las veces que necesites.[/color]",
				[["Reintentar", _reintentar]])


func _reintentar() -> void:
	_crear_juego()
	_empezar()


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
