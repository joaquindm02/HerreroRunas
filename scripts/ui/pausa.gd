extends "res://scripts/ui/overlay.gd"
## Menú de pausa: volumen, pantalla completa, velocidad del texto y salir.

signal salir_al_titulo

const Opciones := preload("res://scripts/ui/opciones.gd")


func _init() -> void:
	pausar = true
	super._init()
	titulo("Pausa")
	var b := boton("Continuar", cerrar)
	b.call_deferred("grab_focus")
	Opciones.agregar(contenido)
	var nota := Label.new()
	nota.theme_type_variation = "Apagado"
	nota.text = "La partida se guarda sola al entrar a cada escena."
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contenido.add_child(nota)
	boton("Volver a la portada", func():
		cerrar()
		salir_al_titulo.emit())
