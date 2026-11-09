extends Node
## Regenera assets/tema.tres a partir de scripts/ui/tema.gd.
##   godot --headless --path . res://tools/generar_tema.tscn
## (El tema queda registrado en Proyecto > Configuración > GUI > Tema.)

func _ready() -> void:
	var t: Theme = preload("res://scripts/ui/tema.gd").crear()
	var err := ResourceSaver.save(t, "res://assets/tema.tres")
	print("Tema guardado: ", err == OK)
	get_tree().quit()
