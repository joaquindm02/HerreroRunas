extends "res://scripts/ui/overlay.gd"
## Panel de inventario: objetos y compañeros reunidos en el viaje.


func _init() -> void:
	super._init()
	titulo("Inventario")
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 28)
	contenido.add_child(columnas)
	_columna(columnas, "Objetos", Juego.inv, true, "No llevas nada.")
	_columna(columnas, "Compañeros", Juego.aliados, false, "Viajas solo... por ahora.")
	var pie := Label.new()
	pie.theme_type_variation = "Apagado"
	pie.text = "Algunos objetos y compañeros te ayudarán en los minijuegos y en el final."
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(pie)
	var b := boton("Cerrar (I)", cerrar)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.call_deferred("grab_focus")


func _columna(padre: Node, nombre: String, ids: Array, son_objetos: bool, vacio: String) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	padre.add_child(v)
	var l := Label.new()
	l.theme_type_variation = "Nombre"
	l.text = "%s (%d)" % [nombre, ids.size()]
	v.add_child(l)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 10)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	if ids.is_empty():
		var e := Label.new()
		e.theme_type_variation = "Apagado"
		e.text = vacio
		lista.add_child(e)
	for id in ids:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		lista.add_child(fila)
		var marco := PanelContainer.new()
		marco.add_theme_stylebox_override("panel", Tema.caja(Tema.FONDO, Tema.BORDE, 2, 4, 2))
		fila.add_child(marco)
		var img := TextureRect.new()
		img.texture = Juego.icono_objeto(id) if son_objetos else Juego.retrato(id)
		img.custom_minimum_size = Vector2(64, 64)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marco.add_child(img)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 0)
		fila.add_child(info)
		var n := Label.new()
		n.text = Juego.nombre_objeto(id) if son_objetos else Juego.nombre_personaje(id)
		n.add_theme_font_override("font", Tema.fuente_negrita())
		n.add_theme_font_size_override("font_size", 22)
		info.add_child(n)
		var d := Label.new()
		d.theme_type_variation = "Apagado"
		d.add_theme_font_size_override("font_size", 18)
		d.text = Juego.desc_objeto(id) if son_objetos else Juego.desc_personaje(id)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(380, 0)
		info.add_child(d)
