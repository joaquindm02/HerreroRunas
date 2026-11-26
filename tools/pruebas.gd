extends Node
## Pruebas automáticas. Ejecutar con:
##   godot --headless --path . res://tools/pruebas.tscn                 (rápidas, ~1 min)
##   godot --headless --path . res://tools/pruebas.tscn -- --completo   (todas, ~8 min)
## Revisa que todos los pasajes se evalúen sin errores, que todos los finales se
## puedan alcanzar, que cada minijuego se active donde corresponde y que cada
## minijuego pueda ganarse y perderse.

var errores := 0
var caminos := {}
## Escenas por las que el bot debe pasar sí o sí (caminos donde el audio del Twine fallaba)
const PASAR_POR := ["Calipso", "Por la fuerza", "Atravesar la tormenta", "Sin espada", "Adios Klas",
		"No gracias Aisha", "Matar a Thorgrim"]
var caminos_por := {}
## El bot juega con el tiempo acelerado (fundidos, transiciones y temporizadores)
const ACELERAR := 5.0


func _ready() -> void:
	await get_tree().process_frame
	# Las pruebas no deben depender ni ensuciar lo que el jugador ya superó
	var vistos_previos: Array = Juego.opciones["minijuegos_vistos"].duplicate()
	Juego.opciones["minijuegos_vistos"] = []
	_probar_scripts("res://scripts")
	_probar_retroceso()
	_probar_pasajes()
	_recorridos_aleatorios()
	await _probar_minijuegos()
	await _probar_escenas()
	for final in (["El fin", "El fin solitario", "El fin con Aisha"] if "--completo" in OS.get_cmdline_user_args() else ["El fin"]):
		Juego.opciones["minijuegos_vistos"] = []
		await _jugar_camino(caminos.get(final, []), final)
	var completo := "--completo" in OS.get_cmdline_user_args()
	for clave in (PASAR_POR if completo else []):
		Juego.opciones["minijuegos_vistos"] = []
		var c: Array = caminos_por.get(clave, [])
		await _jugar_camino(c, c[-1] if not c.is_empty() else clave)
	await _probar_volver_a_decision()
	Juego.opciones["minijuegos_vistos"] = vistos_previos
	Juego.guardar_opciones()
	print("\n==== RESULTADO: %s (%d errores) ====" % ["OK" if errores == 0 else "FALLÓ", errores])
	get_tree().quit(1 if errores > 0 else 0)


func fallo(msg: String) -> void:
	errores += 1
	printerr("  [X] " + msg)


func _probar_scripts(carpeta: String) -> void:
	for archivo in DirAccess.get_files_at(carpeta):
		if archivo.ends_with(".gd"):
			var s: GDScript = load(carpeta + "/" + archivo)
			if s == null or not s.can_instantiate():
				fallo("Script con errores: %s/%s" % [carpeta, archivo])
	for sub in DirAccess.get_directories_at(carpeta):
		_probar_scripts(carpeta + "/" + sub)


func _probar_pasajes() -> void:
	print("== Pasajes: %d" % Juego.pasajes.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for nombre in Juego.pasajes:
		for intento in 30:
			Juego.reiniciar()
			for k in Juego.vars:
				if Juego.vars[k] is bool:
					Juego.vars[k] = rng.randf() < 0.5
				else:
					Juego.vars[k] = rng.randi_range(0, 6)
			var r := Juego.evaluar(nombre)
			if r["paginas"].is_empty():
				fallo("%s sin texto" % nombre)
				break
			if r["links"].is_empty():
				fallo("%s sin opciones (vars=%s)" % [nombre, Juego.vars])
				break
			for l in r["links"]:
				if not Juego.pasajes.has(l["to"]):
					fallo("%s -> link roto %s" % [nombre, l["to"]])
			for pg in r["paginas"]:
				if "@@" in pg["texto"] or "(if:" in pg["texto"] or "(set:" in pg["texto"] or "[[" in pg["texto"]:
					fallo("%s: texto sin procesar: %s" % [nombre, pg["texto"].left(60)])


func _recorridos_aleatorios() -> void:
	# Búsqueda exhaustiva: recorre TODOS los caminos posibles de la historia
	# (estado = pasaje + variables), así que si un final no aparece, es inalcanzable.
	var finales := {}
	var visitados := {}
	var minijuegos_vistos := {}
	var ejemplo := {}
	var vistos_estado := {}
	Juego.reiniciar()
	var pila := [[Juego.inicio, _foto(), []]]
	while not pila.is_empty():
		var item: Array = pila.pop_back()
		var actual: String = item[0]
		_restaurar(item[1])
		var camino: Array = item[2] + [actual]
		Juego.entrar(actual)
		var r := Juego.evaluar(actual)
		var clave := actual + JSON.stringify(Juego.vars)
		if vistos_estado.has(clave):
			continue
		vistos_estado[clave] = true
		visitados[actual] = true
		for m in Juego.minijuegos_de(actual, r["paginas"]):
			minijuegos_vistos["%s@%s" % [actual, m["cfg"].get("antes_de", "")]] = true
		var tags: Array = Juego.pasajes[actual]["tags"]
		if "GANAR" in tags or "PERDER" in tags or r["perder"]:
			finales[actual] = finales.get(actual, 0) + 1
			if not ejemplo.has(actual) or camino.size() < ejemplo[actual].size():
				ejemplo[actual] = camino
			for escena in PASAR_POR:
				if escena in camino and (not caminos_por.has(escena) or camino.size() < caminos_por[escena].size()):
					caminos_por[escena] = camino
			continue
		var foto := _foto()
		for l in r["links"]:
			pila.append([l["to"], foto, camino])
	print("== Finales (estados distintos que llegan a cada uno, búsqueda exhaustiva de %d estados):" % vistos_estado.size())
	for f in finales:
		print("   %5d  %s" % [finales[f], f])
	caminos = ejemplo
	if ejemplo.has("El fin"):
		print("   Camino más corto a 'El fin': %d escenas" % ejemplo["El fin"].size())
	for nombre in Juego.pasajes:
		if not visitados.has(nombre):
			fallo("Pasaje nunca alcanzado: " + nombre)
		var tags: Array = Juego.pasajes[nombre]["tags"]
		if ("GANAR" in tags or "PERDER" in tags) and not finales.has(nombre):
			fallo("Final nunca alcanzado: " + nombre)
	for cfg in Juego.mundo["minijuegos"]:
		var k := "%s@%s" % [cfg["pasaje"], cfg.get("antes_de", "")]
		if not minijuegos_vistos.has(k):
			fallo("Minijuego nunca activado: " + k)
		else:
			print("   minijuego OK: " + k)


func _foto() -> Dictionary:
	return {"vars": Juego.vars.duplicate(true), "inv": Juego.inv.duplicate(),
			"aliados": Juego.aliados.duplicate(), "inst": Juego.instantaneas.duplicate(true),
			"hist": Juego.historial.duplicate(), "ult": Juego.ultima_decision}


func _restaurar(f: Dictionary) -> void:
	Juego.vars = f["vars"].duplicate(true)
	Juego.inv = f["inv"].duplicate()
	Juego.aliados = f["aliados"].duplicate()
	Juego.instantaneas = f["inst"].duplicate(true)
	Juego.historial = f["hist"].duplicate()
	Juego.ultima_decision = f["ult"]


func _probar_minijuegos() -> void:
	print("== Minijuegos")
	const Host := preload("res://scripts/minijuegos/host.gd")
	for cfg in Juego.mundo["minijuegos"]:
		_probar_claves_dificultad(cfg, Host)
		for combinacion in [[true, "facil"], [false, "facil"], [true, "normal"], [false, "normal"], [true, "dificil"], [false, "dificil"]]:
			var resultado: bool = combinacion[0]
			var escena: PackedScene = load(Host.ESCENAS[cfg["juego"]])
			var j: Minijuego = escena.instantiate()
			var p: Dictionary = Juego.params_minijuego(cfg, combinacion[1])
			p["aliados"] = 4
			p["vars"] = {"gisela": true}
			p["lista_aliados"] = ["klas", "gisela", "calipso", "aisha"]
			j.configurar(p)
			add_child(j)
			var obtenido := [null]
			j.terminado.connect(func(e): obtenido[0] = e)
			j.texto_controles()
			j.texto_bonus()
			j.comenzar()
			for f in 20:
				await get_tree().process_frame
			if resultado:
				j.ganar("prueba")
			else:
				j.perder("prueba")
			if obtenido[0] != resultado:
				fallo("%s (%s) no emitió terminado(%s)" % [cfg["juego"], combinacion[1], resultado])
			j.queue_free()
		print("   %s OK" % cfg["juego"])
	var cfg_tormenta: Dictionary = Juego.mundo["minijuegos"].filter(func(c): return c["juego"] == "tormenta")[0]
	var cfg_anillos: Dictionary = Juego.mundo["minijuegos"].filter(func(c): return c["juego"] == "anillos")[0]
	for nivel in Juego.DIFICULTADES:
		# Simulación real: la tormenta sin tocar nada debería perderse (o terminar)
		var t: Minijuego = load(Host.ESCENAS["tormenta"]).instantiate()
		var pt := Juego.params_minijuego(cfg_tormenta, nivel)
		t.configurar(pt)
		add_child(t)
		var fin := [null]
		t.terminado.connect(func(e): fin[0] = e)
		t.comenzar()
		for f in int(pt["duracion"]) * 60 + 600:
			t._process(1.0 / 60.0)
			if fin[0] != null:
				break
		print("   tormenta (%s) simulada sin jugador: terminó=%s" % [nivel, fin[0]])
		if fin[0] == null:
			fallo("La tormenta (%s) nunca terminó" % nivel)
		t.queue_free()
		# Anillos: resolver invirtiendo la lógica (en Difícil son 4 anillos)
		var a: Minijuego = load(Host.ESCENAS["anillos"]).instantiate()
		a.configurar(Juego.params_minijuego(cfg_anillos, nivel))
		add_child(a)
		var fin2 := [null]
		a.terminado.connect(func(e): fin2[0] = e)
		a.comenzar()
		for i in a.n_anillos:
			var guard := 0
			while a.pos[i] != 0 and guard < 20:
				a._girar(i, -1)
				guard += 1
		if fin2[0] != true:
			fallo("Anillos (%s) no se pudo resolver de afuera hacia adentro (pos=%s)" % [nivel, a.pos])
		else:
			print("   anillos (%s, %d anillos) resuelto en %d movimientos" % [nivel, a.n_anillos, a.movimientos])
		a.queue_free()
	await _probar_cambio_dificultad(Host)
	await _probar_minijuegos_nuevos(Host)


func _cfg_de(pasaje: String) -> Dictionary:
	return Juego.mundo["minijuegos"].filter(func(c): return c["pasaje"] == pasaje)[0]


func _crear(Host: Script, cfg: Dictionary, nivel: String, extra := {}) -> Minijuego:
	var j: Minijuego = load(Host.ESCENAS[cfg["juego"]]).instantiate()
	var p := Juego.params_minijuego(cfg, nivel)
	p.merge(extra, true)
	j.configurar(p)
	add_child(j)
	j.terminado.connect(func(e): j.set_meta("fin", e))
	j.comenzar()
	return j


## Resultado del minijuego: true / false, o null si todavía no termina
func _fin(j: Node) -> Variant:
	return j.get_meta("fin") if j.has_meta("fin") else null


func _avanzar(j: Minijuego, segundos: float) -> void:
	for f in int(segundos * 60):
		j._process(1.0 / 60.0)
		if _fin(j) != null:
			return


## Los minijuegos nuevos se juegan de verdad (sin llamar a ganar()) en cada dificultad.
func _probar_minijuegos_nuevos(Host: Script) -> void:
	for nivel in Juego.DIFICULTADES:
		# La visión: repetir la secuencia correcta en cada ronda gana
		var v := _crear(Host, _cfg_de("En busca de la verdad"), nivel)
		var guarda := 0
		while _fin(v) == null and guarda < 200:
			guarda += 1
			_avanzar(v, 0.25)
			if v.estado == "turno":
				for k in v._largo():
					v._elegir(v.secuencia[k])
		if _fin(v) != true:
			fallo("La visión (%s) no se gana repitiendo la secuencia (ronda %d)" % [nivel, v.ronda])
		v.queue_free()
		# La visión: equivocarse siempre pierde
		v = _crear(Host, _cfg_de("En busca de la verdad"), nivel)
		guarda = 0
		while _fin(v) == null and guarda < 200:
			guarda += 1
			_avanzar(v, 0.25)
			if v.estado == "turno":
				v._elegir((v.secuencia[0] + 1) % v.n_runas)
		if _fin(v) != false:
			fallo("La visión (%s) no se pierde al equivocarse" % nivel)
		v.queue_free()

		# El sendero: seguir a Gisela gana; salirse del camino cuesta una vida
		var sd := _crear(Host, _cfg_de("Sin espada"), nivel)
		var vidas_ini: int = sd.vidas
		var fuera: Vector2i = sd.jugador + Vector2i.LEFT
		if fuera in sd.camino:
			fuera = sd.jugador + Vector2i.RIGHT
		if not fuera in sd.camino and fuera.x >= 0 and fuera.x < sd.columnas:
			sd._mover(fuera - sd.jugador)
			if sd.vidas != vidas_ini - 1:
				fallo("El sendero (%s): pisar fuera del camino no quitó una vida" % nivel)
		guarda = 0
		while _fin(sd) == null and guarda < 400:
			guarda += 1
			_avanzar(sd, 0.2)
			var i: int = sd.camino.find(sd.jugador)
			if i < sd.gisela:
				sd._mover(sd.camino[i + 1] - sd.jugador)
		if _fin(sd) != true:
			fallo("El sendero (%s) no se gana siguiendo las huellas" % nivel)
		sd.queue_free()

		# Los lobos: sin hacer nada, la manada termina alcanzándote
		var lb := _crear(Host, _cfg_de("Con espada"), nivel)
		_avanzar(lb, 120)
		if _fin(lb) != false:
			fallo("Los lobos (%s): quedarse quieto debería perder (fin=%s)" % [nivel, _fin(lb)])
		lb.queue_free()
		# ... y derrotando a cada lobo que aparece se gana
		lb = _crear(Host, _cfg_de("Con espada"), nivel)
		guarda = 0
		while _fin(lb) == null and guarda < 2000:
			guarda += 1
			_avanzar(lb, 0.1)
			if not lb.enemigos.is_empty() and lb.activo:
				lb._derrotar(lb.enemigos[0])
		if _fin(lb) != true:
			fallo("Los lobos (%s) no se ganan derrotando a todos" % nivel)
		lb.queue_free()
		# Defensa: solo con los aliados (sin hacer nada), ¿alcanza?
		for aliados in [["gisela"], ["klas", "gisela", "ottavio", "calipso", "hakan", "aisha"]]:
			var df := _crear(Host, _cfg_de("Todos para uno y uno para todos"), nivel, {"lista_aliados": aliados})
			_avanzar(df, 180)
			print("   defensa (%s) sin tocar nada, %d aliado(s): %s, %d/%d derrotados" % [nivel, aliados.size(),
					"gana" if _fin(df) == true else "pierde", df.derrotados, df.total])
			if _fin(df) == true:
				fallo("La defensa (%s) se gana sola con %d aliados: el jugador no hizo nada" % [nivel, aliados.size()])
			df.queue_free()

		# Las palabras: dar vuelta los pares correctos gana
		var pl := _crear(Host, _cfg_de("Las palabras de Hakan"), nivel)
		_avanzar(pl, pl.vistazo + 0.1)
		var pares := {}
		for k in pl.cartas.size():
			pares[pl.cartas[k]["runa"]] = pares.get(pl.cartas[k]["runa"], []) + [k]
		for runa in pares:
			pl._dar_vuelta(pares[runa][0])
			pl._dar_vuelta(pares[runa][1])
		if _fin(pl) != true:
			fallo("Las palabras (%s) no se ganan formando los pares" % nivel)
		pl.queue_free()
		# ... y fallar siempre pierde (si hay límite de intentos)
		pl = _crear(Host, _cfg_de("Las palabras de Hakan"), nivel)
		if pl.intentos_max > 0:
			_avanzar(pl, pl.vistazo + 0.1)
			guarda = 0
			while _fin(pl) == null and guarda < 100:
				guarda += 1
				var a := 0
				var b := 1
				while pl.cartas[a]["runa"] == pl.cartas[b]["runa"]:
					b += 1
				pl._dar_vuelta(a)
				pl._dar_vuelta(b)
				_avanzar(pl, pl.mostrar + 0.1)
			if _fin(pl) != false:
				fallo("Las palabras (%s) no se pierden al agotar los intentos" % nivel)
		pl.queue_free()
	print("   minijuegos nuevos jugados de verdad OK")


## Fácil debe ser exactamente el juego original, y cada clave de "dificultad"
## en mundo.json debe leerla el script del minijuego (atrapa errores de tipeo).
func _probar_claves_dificultad(cfg: Dictionary, Host: Script) -> void:
	var facil := Juego.params_minijuego(cfg, "facil")
	facil.erase("dificultad")
	if facil != cfg["params"]:
		fallo("%s: Fácil no es igual a los params originales" % Juego.id_minijuego(cfg))
	var nodo: Node = (load(Host.ESCENAS[cfg["juego"]]) as PackedScene).instantiate()
	var fuente: String = nodo.get_script().source_code
	nodo.free()
	for nivel in ["normal", "dificil"]:
		var extra: Dictionary = cfg.get("dificultad", {}).get(nivel, {})
		if extra.is_empty():
			fallo("%s sin valores para %s" % [Juego.id_minijuego(cfg), nivel])
		for k in extra:
			if not ('param("%s"' % k) in fuente and not ('params.get("%s"' % k) in fuente:
				fallo("%s: el parámetro '%s' (%s) no lo usa %s.gd" % [Juego.id_minijuego(cfg), k, nivel, cfg["juego"]])


## Bajar la dificultad en un minijuego: recalcula params sin arrastrar valores
## del nivel anterior (p. ej. las fintas de Difícil) y conserva los de la partida.
func _probar_cambio_dificultad(Host: Script) -> void:
	var previa := Juego.dificultad()
	var cfg: Dictionary = Juego.mundo["minijuegos"].filter(func(c): return c["pasaje"] == "El duelo")[0]
	Juego.poner_dificultad("dificil")
	var host: Control = Host.new()
	add_child(host)
	var p := Juego.params_minijuego(cfg)
	p["aliados"] = 3
	p["lista_aliados"] = ["klas"]
	host.iniciar(cfg["juego"], p, cfg)
	if not host._texto_intro().contains("Difícil"):
		fallo("La introducción no muestra la dificultad")
	if host._dificultad_menor() != "normal":
		fallo("Desde Difícil se debería ofrecer bajar a Normal")
	# Cambiarla en el menú Esc con la introducción abierta
	Juego.poner_dificultad("facil")
	await get_tree().process_frame
	if host.params.has("fintas") or host.params.get("dificultad") != "facil":
		fallo("Al bajar a Fácil quedaron parámetros de Difícil: %s" % [host.params])
	if host.params.get("aliados") != 3 or host.params.get("lista_aliados") != ["klas"]:
		fallo("Al cambiar la dificultad se perdieron los datos de la partida")
	if host.juego.fintas != 0.0:
		fallo("El combate siguió con fintas después de bajar a Fácil")
	if host._dificultad_menor() != "":
		fallo("En Fácil no se debería ofrecer bajar")
	host.queue_free()
	Juego.opciones["dificultad"] = previa
	# Finta: con fintas = 1 la dirección del golpe debe cambiar a mitad del aviso
	var c: Minijuego = load(Host.ESCENAS["combate"]).instantiate()
	c.configurar({"modo": "duelo", "fintas": 1.0})
	add_child(c)
	c.comenzar()
	c._nuevo_ataque()
	var dir_inicial: String = c._dir
	for f in 60:
		c._process(1.0 / 60.0)
		if c._t > c.duracion_aviso * 0.5:
			break
	if c._dir == dir_inicial or c._dir == "":
		fallo("La finta no cambió la dirección del golpe")
	c.queue_free()
	print("   cambio de dificultad y fintas OK")


func _probar_escenas() -> void:
	print("== Escenas")
	for ruta in ["res://scenes/titulo.tscn", "res://scenes/novela.tscn"]:
		var e: Node = load(ruta).instantiate()
		Juego.reiniciar()
		add_child(e)
		for f in 30:
			await get_tree().process_frame
		e.queue_free()
		await get_tree().process_frame
		print("   %s OK" % ruta)
	var inv := preload("res://scripts/ui/inventario.gd").new()
	add_child(inv)
	await get_tree().process_frame
	inv.queue_free()
	var pausa := preload("res://scripts/ui/pausa.gd").new()
	add_child(pausa)
	await get_tree().process_frame
	pausa.cerrar()
	pausa.queue_free()
	await _probar_pantalla_completa()
	print("   overlays OK")


## La casilla de pantalla completa debe seguir al estado real de la ventana
## (en headless la ventana no cambia de modo: eso se prueba con una ventana real).
func _probar_pantalla_completa() -> void:
	var titulo: Node = load("res://scenes/titulo.tscn").instantiate()
	add_child(titulo)
	await get_tree().process_frame
	titulo._nueva()
	await get_tree().process_frame
	if titulo._overlay == null or titulo._overlay.find_children("*", "Button", true, false).size() != 4:
		fallo("«Nueva partida» debería mostrar 3 dificultades y Volver")
	titulo._overlay.cerrar()
	await get_tree().process_frame
	titulo._opciones()
	await get_tree().process_frame
	var casillas := titulo.find_children("*", "CheckBox", true, false)
	if casillas.size() != 1:
		fallo("Opciones de la portada: se esperaba 1 casilla de pantalla completa, hay %d" % casillas.size())
	else:
		var c: CheckBox = casillas[0]
		Juego.pantalla_completa_cambiada.emit(true)
		if not c.button_pressed:
			fallo("La casilla de pantalla completa no sigue a la señal (activar)")
		Juego.pantalla_completa_cambiada.emit(false)
		if c.button_pressed:
			fallo("La casilla de pantalla completa no sigue a la señal (salir con Esc del navegador)")
	titulo.queue_free()
	await get_tree().process_frame
	# El panel ya no existe: la señal no debe fallar al emitirse
	Juego.pantalla_completa_cambiada.emit(Juego.es_pantalla_completa())


## Juega dentro de la novela visual real siguiendo un camino: avanza el texto,
## supera cada minijuego que aparezca y elige la opción que lleva al siguiente pasaje.
func _jugar_camino(camino: Array, final: String) -> void:
	if camino.is_empty():
		fallo("Sin camino para " + final)
		return
	Juego.reiniciar()
	Engine.time_scale = ACELERAR
	var nov: Node = load("res://scenes/novela.tscn").instantiate()
	add_child(nov)
	var minijuegos := 0
	var i := 0
	var llegada := 0
	var revisado := ""
	var limite := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		if nov.pasaje != camino[i]:
			continue
		if revisado != nov.pasaje + str(i) and llegada == 0:
			llegada = Time.get_ticks_msec()
		var host: Node = null
		for h in nov.capa.get_children():
			if h.has_signal("completado"):
				host = h
		if host != null:
			llegada = 0
			if host.juego and not host.juego.activo and host._panel.visible:
				if host._titulo.text == "¡Lo lograste!":
					host._salir()
				else:
					host._empezar()
			elif host.juego and host.juego.activo:
				host.juego.ganar("bot")
				minijuegos += 1
			continue
		if nov.ocupado:
			continue
		# Revisar el audio 1,6 s después de llegar (cuando terminaron los fundidos)
		if revisado != nov.pasaje + str(i):
			if Time.get_ticks_msec() - llegada < 1600 / ACELERAR:
				continue
			_revisar_audio(nov)
			revisado = nov.pasaje + str(i)
			llegada = 0
		if nov.indice < nov.paginas.size() or nov.escribiendo:
			nov.avanzar()
			continue
		if nov.opciones.get_child_count() == 0:
			continue
		if i == camino.size() - 1:
			break
		var siguiente: String = camino[i + 1]
		var elegido := false
		for l in nov.links:
			if l["to"] == siguiente:
				nov._elegir(siguiente)
				elegido = true
				break
		if not elegido:
			fallo("En '%s' no hay opción hacia '%s'" % [camino[i], siguiente])
			break
		i += 1
	if nov.pasaje == final and i == camino.size() - 1:
		print("   Jugado en la novela hasta '%s': %d escenas, %d minijuegos superados" % [final, camino.size(), minijuegos])
	else:
		fallo("El bot quedó en '%s' (paso %d de %d) camino a '%s'" % [nov.pasaje, i, camino.size(), final])
	Engine.time_scale = 1.0
	nov.queue_free()
	await get_tree().process_frame


func _revisar_audio(nov: Node) -> void:
	var esperado := {}
	if not nov.datos["perder"]:
		var a := Juego.audio_de(nov.pasaje)
		if a["musica"] != "":
			esperado[a["musica"]] = true
		for k in a["ambiente"]:
			esperado[k] = true
	var sonando := {}
	for archivo in Audio._loops:
		if Audio.sonando(archivo):
			sonando[archivo] = true
	if esperado.keys().size() != sonando.keys().size() or not esperado.keys().all(func(k): return sonando.has(k)):
		fallo("Audio en '%s': esperaba %s, suena %s" % [nov.pasaje, esperado.keys(), sonando.keys()])


## "Volver a Italia con Ottavio" (y cualquier vuelta atrás) debe olvidar lo posterior
func _probar_retroceso() -> void:
	Juego.reiniciar()
	for n in [Juego.inicio, "La mesa de Ottavio", "Un plato roto", "Calipso", "Las hierbas de Calipso",
			"El temple", "PERDER - Acero quebradizo", "La mesa de Ottavio", "Ottavio se une", "Calipso",
			"Las hierbas de Calipso", "El temple"]:
		Juego.entrar(n)
		Juego.evaluar(n)
	if Juego.vars["ottavio"] != true:
		fallo("Volver a Italia: Ottavio se pierde al rehacer el camino")
	elif not "receta" in Juego.inv:
		fallo("Volver a Italia: falta la receta de Ottavio")
	else:
		print("== Retroceso OK: al volver a Italia, Ottavio sigue en el grupo al llegar a la forja")


## En una derrota, el botón "Volver a la última decisión" debe llevar a esa decisión
## con el estado de ese momento, y el audio de la escena debe volver.
func _probar_volver_a_decision() -> void:
	var camino: Array = caminos.get("PERDER - El último vikingo", [])
	Juego.opciones["minijuegos_vistos"] = []
	Juego.reiniciar()
	var nov: Node = load("res://scenes/novela.tscn").instantiate()
	add_child(nov)
	await get_tree().process_frame
	# Saltar directo a la decisión anterior a la derrota, recorriendo el camino en datos
	for n in camino.slice(0, camino.size() - 1):
		Juego.entrar(n)
		var r := Juego.evaluar(n)
		if not r["perder"] and r["links"].size() >= 2:
			Juego.ultima_decision = n
	var decision := Juego.ultima_decision
	var aliados_antes := Juego.numero_companeros()
	nov.ir_a(camino[-1])
	var limite := Time.get_ticks_msec() + 30000
	var boton: Button = null
	while Time.get_ticks_msec() < limite and boton == null:
		await get_tree().process_frame
		if not nov.ocupado and (nov.indice < nov.paginas.size() or nov.escribiendo):
			nov.avanzar()
		for b in nov.opciones.get_children():
			if b is Button and b.text.contains("Volver a la última decisión"):
				boton = b
	if boton == null:
		fallo("No apareció «Volver a la última decisión» en " + camino[-1])
		nov.queue_free()
		return
	var guardado := Juego._leer_json(Juego.RUTA_GUARDADO)
	if guardado.get("pasaje") != decision:
		fallo("En la derrota se guardó '%s' en vez de la última decisión '%s'" % [guardado.get("pasaje"), decision])
	boton.pressed.emit()
	await get_tree().create_timer(2.0).timeout
	if nov.pasaje != decision:
		fallo("El botón llevó a '%s' en vez de '%s'" % [nov.pasaje, decision])
	elif Juego.numero_companeros() != aliados_antes:
		fallo("Al volver a la decisión cambió el número de aliados")
	else:
		_revisar_audio(nov)
		print("   Derrota '%s' -> «Volver a la última decisión» -> '%s' OK" % [camino[-1], decision])
	nov.queue_free()
	await get_tree().process_frame
