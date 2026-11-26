extends Node
## Herramienta de desarrollo: saca capturas de pantalla.
##   godot --path . res://tools/captura.tscn -- --pasaje="La aldea de Klas" --pagina=2 --salida=/tmp/x.png
##   godot --path . res://tools/captura.tscn -- --minijuego=forja --segundos=2 --salida=/tmp/x.png
##   godot --path . res://tools/captura.tscn -- --escena=titulo --salida=/tmp/x.png
##   godot --path . res://tools/captura.tscn -- --escena=titulo --abrir=nueva --salida=/tmp/x.png   (nueva / opciones / creditos)
##   godot --path . res://tools/captura.tscn -- --minijuego=combate --dificultad=dificil --intro --salida=/tmp/x.png

var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var partes := a.trim_prefix("--").split("=", true, 1)
		args[partes[0]] = partes[1] if partes.size() > 1 else "1"
	var salida: String = args.get("salida", "/tmp/captura.png")
	if args.has("escena"):
		var e: Node = load("res://scenes/%s.tscn" % args["escena"]).instantiate()
		add_child(e)
		await _esperar(float(args.get("segundos", "1.5")))
		if args.has("abrir"):
			e.call("_" + args["abrir"])
			await _esperar(0.6)
	elif args.has("minijuego"):
		var host = preload("res://scripts/minijuegos/host.gd").new()
		add_child(host)
		var cfg: Dictionary = {}
		for c in Juego.mundo["minijuegos"]:
			if c["juego"] == args["minijuego"] and (not args.has("modo") or c["params"].get("modo", "") == args["modo"]) \
					and (not args.has("pasaje") or c["pasaje"] == args["pasaje"]):
				cfg = c
				break
		var p: Dictionary = Juego.params_minijuego(cfg, args.get("dificultad", ""))
		p["aliados"] = int(args.get("aliados", "4"))
		p["vars"] = {"gisela": true, "klas": true}
		p["lista_aliados"] = ["klas", "gisela", "calipso", "aisha"]
		host.iniciar(cfg["juego"], p, cfg)
		if args.has("intro"):
			await _esperar(0.8)
		else:
			await _esperar(0.3)
			host._empezar()
			if args.has("fase2"):
				host.juego.elegidas = ["sauce", "manzanilla", "salvia"]
				host.juego._preparar()
			if args.has("elegir"):
				host.juego.elegidas = ["sauce", "menta"]
			await _esperar(float(args.get("segundos", "1.5")))
	else:
		Juego.reiniciar()
		var nombre: String = args.get("pasaje", Juego.inicio)
		for k in args:
			if Juego.vars.has(k):
				Juego.vars[k] = args[k] == "1"
		if args.has("decision"):
			Juego.entrar(args["decision"])
			Juego.evaluar(args["decision"])
			Juego.ultima_decision = args["decision"]
		Juego.pasaje_actual = nombre
		var nov: Node = load("res://scenes/novela.tscn").instantiate()
		add_child(nov)
		for id in args.get("inv", "").split(",", false):
			Juego.inv.append(id)
		for id in args.get("aliados", "").split(",", false):
			Juego.aliados.append(id)
		await _esperar(1.2)
		for i in int(args.get("pagina", "0")):
			nov.avanzar()
			nov.avanzar()
			await _esperar(0.05)
		nov.avanzar()
		await _esperar(float(args.get("segundos", "0.6")))
		if args.has("inventario"):
			nov.abrir_inventario()
			await _esperar(0.5)
		if args.has("menu"):
			nov.abrir_menu()
			await _esperar(0.5)
	get_viewport().get_texture().get_image().save_png(salida)
	get_tree().quit()


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
