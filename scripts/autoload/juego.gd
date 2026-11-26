extends Node
## Estado global del juego e intérprete de la historia.
##
## La historia viene de Twine convertida a JSON (data/historia.json, generado con
## tools/twee_a_json.py). Cada pasaje es una lista de nodos: texto, set, if/else,
## links, sonidos, color y print. Aquí se evalúan esos nodos con las variables de
## la partida y se arma la lista de "páginas" que muestra la novela visual.

signal inventario_cambiado

const RUTA_HISTORIA := "res://data/historia.json"
const RUTA_MUNDO := "res://data/mundo.json"
const RUTA_GUARDADO := "user://partida.json"
const RUTA_OPCIONES := "user://opciones.json"
const MAX_CARACTERES_PAGINA := 360
## Compañeros que cuentan para los bonus de los minijuegos y los finales
const COMPANEROS := ["klas", "gisela", "ottavio", "calipso", "hakan", "aisha"]

var historia: Dictionary = {}
var pasajes: Dictionary = {}
var mundo: Dictionary = {}
var inicio := ""

# --- estado de la partida
var vars: Dictionary = {}
var inv: Array = []
var aliados: Array = []
var instantaneas: Dictionary = {}
var pasaje_actual := ""
var fase_actual := 0
## Pasajes visitados en orden (para volver atrás correctamente)
var historial: Array = []
## Último pasaje con más de una opción: a donde lleva "Volver a la última decisión"
var ultima_decision := ""

# --- opciones
var opciones := {"musica": 0.8, "efectos": 0.9, "pantalla_completa": false, "velocidad_texto": 55.0,
		"minijuegos_vistos": [], "dificultad": "facil"}

## Dificultad de los minijuegos. "facil" es el juego original; "normal" y
## "dificil" cambian los parámetros según la sección "dificultad" de cada
## minijuego en data/mundo.json.
const DIFICULTADES := ["facil", "normal", "dificil"]
const NOMBRES_DIFICULTAD := {"facil": "Fácil", "normal": "Normal", "dificil": "Difícil"}
const DESC_DIFICULTAD := {
	"facil": "Para disfrutar la historia. Minijuegos tranquilos y con mucha ayuda.",
	"normal": "Un desafío justo: menos margen de error y pistas más tardías.",
	"dificil": "Para manos de herrero: rápido, preciso y casi sin ayuda.",
}

var _cache_expr: Dictionary = {}


func _ready() -> void:
	historia = _leer_json(RUTA_HISTORIA)
	mundo = _leer_json(RUTA_MUNDO)
	pasajes = historia.get("pasajes", {})
	inicio = historia.get("inicio", "")
	_cargar_opciones()
	_restaurar_pantalla_completa()
	reiniciar()


func _leer_json(ruta: String) -> Dictionary:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_error("No se pudo abrir " + ruta)
		return {}
	var datos = JSON.parse_string(f.get_as_text())
	return datos if datos is Dictionary else {}


# ============================================================ partida

func reiniciar() -> void:
	vars = historia.get("variables", {}).duplicate(true)
	inv = []
	aliados = []
	instantaneas = {}
	pasaje_actual = ""
	fase_actual = 0
	historial = []
	ultima_decision = ""


## Entra a un pasaje: aplica la lógica del inventario de Twine.
## Devuelve los cambios para mostrar avisos: {nuevos, perdidos, se_unen, se_van}.
func entrar(nombre: String) -> Dictionary:
	if nombre == inicio:
		reiniciar()
	# Volver a una escena ya visitada es retroceder en el tiempo: se recupera el
	# estado que tenías al llegar ahí (como $instantaneas en Twine) y se olvidan
	# las escenas posteriores. Si no se olvidaran, al rehacer el camino se
	# restauraría un estado viejo (por ejemplo, "Volver a Italia con Ottavio"
	# hacía que Ottavio desapareciera de nuevo al llegar a Grecia).
	var pos := historial.rfind(nombre)
	if pos != -1 and instantaneas.has(nombre):
		var anteriores := historial.slice(0, pos)
		for posterior in historial.slice(pos):
			if not posterior in anteriores:
				if posterior != nombre:
					instantaneas.erase(posterior)
		historial = anteriores
		var foto: Dictionary = instantaneas[nombre]
		inv = foto["inv"].duplicate()
		aliados = foto["aliados"].duplicate()
		vars = foto["vars"].duplicate(true)
	else:
		instantaneas[nombre] = {"inv": inv.duplicate(), "aliados": aliados.duplicate(), "vars": vars.duplicate(true)}
	historial.append(nombre)
	if not ultima_decision in historial:
		ultima_decision = ""

	var cambios := {"nuevos": [], "perdidos": [], "se_unen": [], "se_van": []}
	var ev: Dictionary = mundo.get("eventos", {}).get(nombre, {})
	for id in ev.get("quitar", []):
		if id in inv:
			inv.erase(id)
			cambios["perdidos"].append(id)
	for id in ev.get("dar", []):
		if not id in inv:
			inv.append(id)
			cambios["nuevos"].append(id)
	for id in ev.get("dejar", []):
		if id in aliados:
			aliados.erase(id)
			cambios["se_van"].append(id)
	for id in ev.get("unir", []):
		if not id in aliados:
			aliados.append(id)
			cambios["se_unen"].append(id)
	pasaje_actual = nombre
	inventario_cambiado.emit()
	return cambios


## Evalúa el pasaje con las variables actuales (ejecuta los (set:) en orden).
## Devuelve {paginas: [{hablante, texto}], links: [{text, to}], sonidos: [...], perder: bool}
func evaluar(nombre: String) -> Dictionary:
	var p: Dictionary = pasajes.get(nombre, {})
	var res := {"texto": "", "links": [], "sonidos": []}
	_evaluar_nodos(p.get("nodos", []), res)
	var paginas := _paginar(res["texto"])
	var perder: bool = "PERDER" in p.get("tags", []) or res["texto"].contains("Has perdido")
	return {"paginas": paginas, "links": res["links"], "sonidos": res["sonidos"], "perder": perder,
			"ganar": "GANAR" in p.get("tags", []), "decision": "Decision" in p.get("tags", [])}


func _evaluar_nodos(nodos: Array, res: Dictionary) -> void:
	for n in nodos:
		match n["t"]:
			"text":
				res["texto"] += n["v"]
			"set":
				for a in n["assign"]:
					vars[a[0]] = evaluar_expr(a[1])
			"if":
				if evaluar_expr(n["c"]):
					_evaluar_nodos(n["then"], res)
				else:
					_evaluar_nodos(n["else"], res)
			"link":
				res["links"].append({"text": n["text"], "to": n["to"]})
			"sfx":
				res["sonidos"].append(n)
			"color":
				var color: String = "#c0503a" if n["color"] == "red" else ("#7fbf6a" if n["color"] == "green" else n["color"])
				res["texto"] += "[color=%s][b]" % color
				_evaluar_nodos(n["body"], res)
				res["texto"] += "[/b][/color]"
			"print":
				var v = evaluar_expr(n["e"])
				if v is float and v == floorf(v):
					v = int(v)
				res["texto"] += str(v)


## Evalúa una condición escrita con las variables de la historia ("klas && !aisha").
func evaluar_expr(texto: String) -> Variant:
	var nombres: Array = vars.keys()
	var clave := texto + "|" + ",".join(nombres)
	var e: Expression = _cache_expr.get(clave)
	if e == null:
		e = Expression.new()
		if e.parse(texto, PackedStringArray(nombres)) != OK:
			push_error("Expresión inválida: %s (%s)" % [texto, e.get_error_text()])
			return false
		_cache_expr[clave] = e
	var valores := []
	for k in nombres:
		valores.append(vars[k])
	var r = e.execute(valores, null, false)
	if e.has_execute_failed():
		push_error("Error evaluando: " + texto)
		return false
	return r


## Corta el texto en páginas (párrafos) y detecta quién habla en cada una.
func _paginar(texto: String) -> Array:
	var re_vacias := RegEx.create_from_string("\\n[ \\t]*\\n+")
	texto = re_vacias.sub(texto.strip_edges(), "\n\n", true)
	var re_hablante := RegEx.create_from_string("^@@(\\w*)@@")
	var re_marca := RegEx.create_from_string("@@\\w*@@")
	var paginas := []
	for parrafo in texto.split("\n\n"):
		parrafo = parrafo.strip_edges()
		if parrafo.is_empty():
			continue
		var hablante := ""
		var m := re_hablante.search(parrafo)
		if m:
			hablante = m.get_string(1)
		parrafo = re_marca.sub(parrafo, "", true).strip_edges()
		if parrafo.is_empty():
			continue
		for trozo in _cortar_largo(parrafo):
			paginas.append({"hablante": hablante, "texto": trozo})
	return paginas


func _cortar_largo(parrafo: String) -> Array:
	if parrafo.length() <= MAX_CARACTERES_PAGINA or parrafo.contains("["):
		return [parrafo]
	var trozos := []
	var actual := ""
	var re := RegEx.create_from_string("[^.!?]+[.!?]+[»\"”]?\\s*|[^.!?]+$")
	for m in re.search_all(parrafo):
		var frase := m.get_string()
		if actual.length() + frase.length() > MAX_CARACTERES_PAGINA and not actual.is_empty():
			trozos.append(actual.strip_edges())
			actual = ""
		actual += frase
	if not actual.strip_edges().is_empty():
		trozos.append(actual.strip_edges())
	return trozos


# ============================================================ minijuegos

## Minijuegos de un pasaje, con el índice de página antes de la cual se juegan.
func minijuegos_de(nombre: String, paginas: Array) -> Array:
	var lista := []
	for cfg in mundo.get("minijuegos", []):
		if cfg.get("pasaje") != nombre:
			continue
		if cfg.has("si") and not evaluar_expr(cfg["si"]):
			continue
		if cfg.get("solo_una_vez", false) and id_minijuego(cfg) in opciones["minijuegos_vistos"]:
			continue
		var antes: String = cfg.get("antes_de", "")
		var indice := -1
		if antes == "":
			indice = 0
		elif antes == "FIN":
			indice = paginas.size()
		else:
			for i in paginas.size():
				if paginas[i]["texto"].begins_with(antes):
					indice = i
					break
		if indice >= 0:
			lista.append({"indice": indice, "cfg": cfg})
	return lista


func dificultad() -> String:
	var d: String = opciones.get("dificultad", "facil")
	return d if d in DIFICULTADES else "facil"


signal dificultad_cambiada(nivel: String)


func poner_dificultad(d: String) -> void:
	if d in DIFICULTADES and d != dificultad():
		opciones["dificultad"] = d
		guardar_opciones()
		dificultad_cambiada.emit(d)


## Parámetros de un minijuego para la dificultad actual (o la indicada):
## los de "params" con los de "dificultad" -> nivel encima.
func params_minijuego(cfg: Dictionary, nivel := "") -> Dictionary:
	if nivel == "":
		nivel = dificultad()
	var p: Dictionary = cfg.get("params", {}).duplicate(true)
	p.merge(cfg.get("dificultad", {}).get(nivel, {}).duplicate(true), true)
	p["dificultad"] = nivel
	return p


func id_minijuego(cfg: Dictionary) -> String:
	return "%s@%s" % [cfg.get("pasaje", ""), cfg.get("juego", "")]


func marcar_minijuego_superado(cfg: Dictionary) -> void:
	var id := id_minijuego(cfg)
	if not id in opciones["minijuegos_vistos"]:
		opciones["minijuegos_vistos"].append(id)
		guardar_opciones()


## Qué debe sonar en un pasaje: {musica, ambiente}
func audio_de(nombre: String) -> Dictionary:
	var cfg: Dictionary = mundo.get("audio", {})
	var fondo_id: String = pasajes.get(nombre, {}).get("fondo", "")
	var res := {"musica": "", "ambiente": {}}
	res.merge(cfg.get("lugares", {}).get(fondo_id, {}), true)
	res.merge(cfg.get("pasajes", {}).get(nombre, {}), true)
	return res


func numero_companeros() -> int:
	var n := 0
	for id in COMPANEROS:
		if vars.get(id, false):
			n += 1
	return n


# ============================================================ datos de apoyo

func nombre_personaje(id: String) -> String:
	return mundo.get("personajes", {}).get(id, {}).get("nombre", id.capitalize())


func desc_personaje(id: String) -> String:
	return mundo.get("personajes", {}).get(id, {}).get("desc", "")


func nombre_objeto(id: String) -> String:
	return mundo.get("objetos", {}).get(id, {}).get("nombre", id)


func desc_objeto(id: String) -> String:
	return mundo.get("objetos", {}).get(id, {}).get("desc", "")


func textura(ruta: String) -> Texture2D:
	if ResourceLoader.exists(ruta):
		return load(ruta)
	return null


func retrato(id: String) -> Texture2D:
	return textura("res://assets/portraits/%s.png" % id)


func icono_objeto(id: String) -> Texture2D:
	return textura("res://assets/items/item_%s.png" % id)


func fondo(id: String) -> Texture2D:
	if id == "herreria":
		id = "portada"
	return textura("res://assets/backgrounds/%s.png" % id)


# ============================================================ guardado

## Guarda la partida. En una derrota se guarda la última decisión, para que
## «Continuar» no te deje de nuevo frente a la pantalla de derrota.
func guardar(pasaje_a_guardar := "") -> void:
	var f := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"pasaje": pasaje_a_guardar if pasaje_a_guardar != "" else pasaje_actual,
			"vars": vars, "inv": inv, "aliados": aliados, "instantaneas": instantaneas,
			"fase": fase_actual, "historial": historial, "ultima_decision": ultima_decision}))


func hay_partida() -> bool:
	if not FileAccess.file_exists(RUTA_GUARDADO):
		return false
	var d := _leer_json(RUTA_GUARDADO)
	return pasajes.has(d.get("pasaje", ""))


## Carga la partida guardada y devuelve el pasaje donde quedó.
func cargar() -> String:
	var d := _leer_json(RUTA_GUARDADO)
	vars = d.get("vars", {})
	# Variables nuevas que no existían cuando se guardó
	for k in historia.get("variables", {}):
		if not vars.has(k):
			vars[k] = historia["variables"][k]
	inv = d.get("inv", [])
	aliados = d.get("aliados", [])
	instantaneas = d.get("instantaneas", {})
	fase_actual = int(d.get("fase", 0))
	historial = d.get("historial", [])
	ultima_decision = d.get("ultima_decision", "")
	var guardado: String = d.get("pasaje", inicio)
	if historial.is_empty() and instantaneas.has(guardado):
		historial = [guardado]   # partida de una versión anterior
	pasaje_actual = d.get("pasaje", inicio)
	return pasaje_actual


func borrar_partida() -> void:
	if FileAccess.file_exists(RUTA_GUARDADO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA_GUARDADO))


# ============================================================ opciones

func _cargar_opciones() -> void:
	if FileAccess.file_exists(RUTA_OPCIONES):
		var d := _leer_json(RUTA_OPCIONES)
		for k in d:
			opciones[k] = d[k]
	if not opciones.get("minijuegos_vistos") is Array:
		opciones["minijuegos_vistos"] = []
	aplicar_opciones()


## Aplica volúmenes. La pantalla completa va aparte (ver poner_pantalla_completa):
## si se aplicara aquí, mover un deslizador de volumen volvía a pedir pantalla
## completa aunque el jugador hubiera salido con Esc.
func aplicar_opciones() -> void:
	Audio.aplicar_volumenes(opciones["musica"], opciones["efectos"])


func guardar_opciones() -> void:
	var f := FileAccess.open(RUTA_OPCIONES, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(opciones))


# ============================================================ pantalla completa
#
# La ventana real manda: el jugador puede salir de pantalla completa por fuera
# del juego (Esc en el navegador, el botón verde en macOS...). Por eso la casilla
# del menú refleja es_pantalla_completa() y se actualiza con la señal, en vez de
# confiar en lo guardado en opciones.
#
# En la web, el navegador solo permite entrar a pantalla completa justo después
# de un clic o una tecla. Por eso allí no se restaura al abrir el juego.

signal pantalla_completa_cambiada(activa: bool)

var _ultima_pantalla_completa := false


func es_pantalla_completa() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func poner_pantalla_completa(activa: bool) -> void:
	opciones["pantalla_completa"] = activa
	guardar_opciones()
	if activa != es_pantalla_completa():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if activa else DisplayServer.WINDOW_MODE_WINDOWED)
	_revisar_ventana()


func alternar_pantalla_completa() -> void:
	poner_pantalla_completa(not es_pantalla_completa())


func _restaurar_pantalla_completa() -> void:
	_ultima_pantalla_completa = es_pantalla_completa()
	# No basta con la señal size_changed: en macOS la transición es animada y con
	# el stretch canvas_items a veces no avisa al salir. Se revisa unas veces por segundo.
	var t := Timer.new()
	t.wait_time = 0.25
	t.autostart = true
	t.process_mode = Node.PROCESS_MODE_ALWAYS   # también con el juego en pausa
	t.timeout.connect(_revisar_ventana)
	add_child(t)
	if OS.has_feature("web"):
		return
	if opciones["pantalla_completa"] and not es_pantalla_completa():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_revisar_ventana()


## Detecta si se entró o salió de pantalla completa (por el juego o por fuera)
## y avisa a la casilla del menú.
func _revisar_ventana() -> void:
	var activa := es_pantalla_completa()
	if activa == _ultima_pantalla_completa:
		return
	_ultima_pantalla_completa = activa
	if not OS.has_feature("web") and opciones["pantalla_completa"] != activa:
		opciones["pantalla_completa"] = activa
		guardar_opciones()
	pantalla_completa_cambiada.emit(activa)


## F11 o Alt+Enter en cualquier parte del juego (también en minijuegos y menús).
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.keycode
	if k == KEY_F11 or (event.alt_pressed and k in [KEY_ENTER, KEY_KP_ENTER]):
		alternar_pantalla_completa()
		get_viewport().set_input_as_handled()

