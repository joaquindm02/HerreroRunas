extends Control
## Base de los paneles que se abren encima del juego (inventario, menú, instrucciones).
## Oscurece el fondo, centra un panel y se cierra con Esc o con el botón Cerrar.

signal cerrado

const Tema := preload("res://scripts/ui/tema.gd")

var panel: PanelContainer
var contenido: VBoxContainer
var pausar := false


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.6)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Tema.caja(Color(Tema.PANEL, 0.98), Tema.ACENTO, 2, 10, 28))
	centro.add_child(panel)
	contenido = VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	panel.add_child(contenido)


func _ready() -> void:
	if pausar:
		get_tree().paused = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)


func titulo(texto: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Subtitulo"
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(l)
	return l


func boton(texto: String, accion: Callable, padre: Node = null) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(260, 50)
	b.pressed.connect(accion)
	(padre if padre else contenido).add_child(b)
	return b


func cerrar() -> void:
	if pausar:
		get_tree().paused = false
	cerrado.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_I]:
		get_viewport().set_input_as_handled()
		cerrar()
