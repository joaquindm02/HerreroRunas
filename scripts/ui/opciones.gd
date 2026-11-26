extends RefCounted
## Controles de opciones (dificultad, volumen, velocidad del texto, pantalla completa).
## Los comparten el menú de pausa y el botón «Opciones» de la portada.


static func agregar(contenido: Container) -> void:
	selector_dificultad(contenido)
	_deslizador(contenido, "Música", "musica", 0.0, 1.0)
	_deslizador(contenido, "Efectos y ambiente", "efectos", 0.0, 1.0)
	_deslizador(contenido, "Velocidad del texto", "velocidad_texto", 20.0, 160.0)
	var pc := CheckBox.new()
	pc.text = "Pantalla completa  (F11 o Alt+Enter)"
	# La casilla muestra el estado real de la ventana, no lo guardado: si el
	# jugador salió con Esc del navegador, aparece desmarcada.
	pc.button_pressed = Juego.es_pantalla_completa()
	pc.toggled.connect(Juego.poner_pantalla_completa)
	Juego.pantalla_completa_cambiada.connect(pc.set_pressed_no_signal)
	contenido.add_child(pc)


## Fila con los tres niveles de dificultad (botones de alternancia) y su descripción.
static func selector_dificultad(contenido: Container) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	contenido.add_child(h)
	var l := Label.new()
	l.text = "Minijuegos"
	l.custom_minimum_size = Vector2(240, 0)
	h.add_child(l)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	h.add_child(fila)
	var desc := Label.new()
	desc.theme_type_variation = "Apagado"
	desc.add_theme_font_size_override("font_size", 18)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(516, 0)
	desc.text = Juego.DESC_DIFICULTAD[Juego.dificultad()]
	contenido.add_child(desc)
	var grupo := ButtonGroup.new()
	for nivel in Juego.DIFICULTADES:
		var b := Button.new()
		b.text = Juego.NOMBRES_DIFICULTAD[nivel]
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(84, 40)
		b.button_pressed = nivel == Juego.dificultad()
		b.pressed.connect(func():
			Juego.poner_dificultad(nivel)
			desc.text = Juego.DESC_DIFICULTAD[nivel])
		fila.add_child(b)


static func _deslizador(contenido: Container, etiqueta: String, clave: String, minimo: float, maximo: float) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	contenido.add_child(h)
	var l := Label.new()
	l.text = etiqueta
	l.custom_minimum_size = Vector2(240, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = 0.01 if maximo <= 1.0 else 1.0
	s.value = Juego.opciones[clave]
	s.custom_minimum_size = Vector2(260, 30)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v):
		Juego.opciones[clave] = v
		Juego.aplicar_opciones()
		Juego.guardar_opciones())
	h.add_child(s)
