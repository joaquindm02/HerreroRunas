extends Node
## Audio del juego.
##
## La música y los ambientes funcionan "por estado": cada escena declara qué debe
## sonar (data/mundo.json -> "audio") y ambientar() apaga lo que sobra y enciende
## lo que falta. Así el audio es correcto llegues por el camino que llegues, vuelvas
## atrás o cargues una partida. (En Twine se encendían y apagaban sonidos en pasajes
## puntuales, y en algunos caminos quedaban sonando para siempre.)
##
## sonar(archivo) reproduce efectos de una sola vez.
## Los archivos viven en res://assets/audio/.

const CARPETA := "res://assets/audio/"
const ARCHIVOS_MUSICA := ["music.mp3", "music2.mp3", "music_cut.mp3"]
const SILENCIO_DB := -45.0

## Ajuste de volumen por archivo (dB) para que todos suenen parejos.
## Medido con ffmpeg (volumen medio): las olas y el bosque venían ~30 dB más bajos
## que la forja y la batalla. Objetivo: música ~ -20 dB, ambientes ~ -27 dB.
const GANANCIA_DB := {
	"music.mp3": -6.5,
	"music2.mp3": 0.0,
	"music_cut.mp3": 0.0,
	"sword_fight.mp3": -6.0,
	"tavern.mp3": -4.0,
	"feast.mp3": -4.0,
	"storm.mp3": -3.0,
	"smith.mp3": -12.0,
	"cricket.mp3": 13.0,
	"forest.mp3": 14.0,
	"waves.mp3": 17.0,
	"boom.mp3": -2.0,
	"clang.ogg": -8.0,
	"crash.ogg": -6.0,
}

var _loops: Dictionary = {}      # archivo -> AudioStreamPlayer
var _tweens: Dictionary = {}     # archivo -> Tween activo (para no pisar fundidos)
var _efectos: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_bus("Musica")
	_crear_bus("Efectos")
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Efectos"
		add_child(p)
		_efectos.append(p)


func _crear_bus(nombre: String) -> void:
	if AudioServer.get_bus_index(nombre) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, nombre)
		AudioServer.set_bus_send(i, "Master")


func aplicar_volumenes(musica: float, efectos: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), linear_to_db(maxf(musica, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Efectos"), linear_to_db(maxf(efectos, 0.0001)))


func _cargar(archivo: String) -> AudioStream:
	var ruta := CARPETA + archivo
	if not ResourceLoader.exists(ruta):
		push_warning("Sonido no encontrado: " + ruta)
		return null
	return load(ruta)


func _db(archivo: String, volumen: float) -> float:
	return linear_to_db(maxf(volumen, 0.0001)) + GANANCIA_DB.get(archivo, 0.0)


func _reproductor(archivo: String) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = _loops.get(archivo)
	if p == null:
		var s := _cargar(archivo)
		if s == null:
			return null
		s = s.duplicate()
		if "loop" in s:
			s.loop = true
		p = AudioStreamPlayer.new()
		p.stream = s
		p.bus = "Musica" if archivo in ARCHIVOS_MUSICA else "Efectos"
		add_child(p)
		_loops[archivo] = p
	return p


func _nuevo_tween(archivo: String, p: AudioStreamPlayer) -> Tween:
	# Si había un fundido en curso (por ejemplo, uno de apagado), se cancela.
	# Sin esto, "parar y volver a encender" dejaba la música en silencio.
	var anterior: Tween = _tweens.get(archivo)
	if anterior and anterior.is_valid():
		anterior.kill()
	var t := p.create_tween()
	_tweens[archivo] = t
	return t


## Suena en bucle. Si ya estaba sonando, no se reinicia: solo ajusta el volumen.
func loop(archivo: String, volumen := 1.0, fundido := 1.0) -> void:
	var p := _reproductor(archivo)
	if p == null:
		return
	var t := _nuevo_tween(archivo, p)
	if not p.playing:
		p.volume_db = SILENCIO_DB
		p.play()
	t.tween_property(p, "volume_db", _db(archivo, volumen), fundido)


func parar(archivo: String, fundido := 1.0) -> void:
	var p: AudioStreamPlayer = _loops.get(archivo)
	if p == null or not p.playing:
		return
	var t := _nuevo_tween(archivo, p)
	t.tween_property(p, "volume_db", SILENCIO_DB, fundido)
	t.tween_callback(p.stop)


func parar_todo(fundido := 1.0) -> void:
	for archivo in _loops:
		parar(archivo, fundido)


## Deja sonando exactamente esta música y estos ambientes ({archivo: volumen}).
func ambientar(musica: String, ambiente: Dictionary, fundido := 1.2) -> void:
	var deseados := {}
	if musica != "":
		deseados[musica] = 1.0
	for archivo in ambiente:
		deseados[archivo] = float(ambiente[archivo])
	for archivo in _loops:
		if not deseados.has(archivo):
			parar(archivo, fundido)
	for archivo in deseados:
		loop(archivo, deseados[archivo], fundido)


func sonando(archivo: String) -> bool:
	var p: AudioStreamPlayer = _loops.get(archivo)
	return p != null and p.playing and p.volume_db > SILENCIO_DB + 1.0


## Efecto de una sola vez
func sonar(archivo: String, volumen := 1.0, tono := 1.0) -> void:
	var s := _cargar(archivo)
	if s == null:
		return
	var libre: AudioStreamPlayer = _efectos[0]
	for p in _efectos:
		if not p.playing:
			libre = p
			break
	libre.stream = s
	libre.volume_db = _db(archivo, volumen)
	libre.pitch_scale = tono
	libre.play()


## Comandos de sonido que venían en los <script> de Twine. Solo se usan los
## efectos de una vez ("play"); la música y los ambientes ahora los define
## la escena en data/mundo.json.
func ejecutar(comandos: Array) -> void:
	for c in comandos:
		if c["op"] == "play":
			sonar(c["file"], c.get("vol", 1.0))
