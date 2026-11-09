extends "res://scripts/ui/overlay.gd"
## Menú de pausa: volumen, pantalla completa, velocidad del texto y salir.

signal salir_al_titulo


func _init() -> void:
	pausar = true
	super._init()
	titulo("Pausa")
	var b := boton("Continuar", cerrar)
	b.call_deferred("grab_focus")
	_deslizador("Música", "musica", 0.0, 1.0)
	_deslizador("Efectos y ambiente", "efectos", 0.0, 1.0)
	_deslizador("Velocidad del texto", "velocidad_texto", 20.0, 160.0)
	var pc := CheckBox.new()
	pc.text = "Pantalla completa"
	pc.button_pressed = Juego.opciones["pantalla_completa"]
	pc.toggled.connect(func(v):
		Juego.opciones["pantalla_completa"] = v
		Juego.aplicar_opciones()
		Juego.guardar_opciones())
	contenido.add_child(pc)
	var nota := Label.new()
	nota.theme_type_variation = "Apagado"
	nota.text = "La partida se guarda sola al entrar a cada escena."
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(nota)
	boton("Volver a la portada", func():
		cerrar()
		salir_al_titulo.emit())


func _deslizador(etiqueta: String, clave: String, minimo: float, maximo: float) -> void:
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
