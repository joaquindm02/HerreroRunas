class_name Minijuego
extends Control
## Base de todos los minijuegos.
##
## Para crear uno nuevo:
##   1. Crear un script que extienda Minijuego y una escena en scenes/minijuegos/.
##   2. Implementar _comenzar(), _process() y _draw() (o usar nodos hijos).
##   3. Llamar ganar() o perder() cuando corresponda.
##   4. Registrarlo en MinijuegoHost.ESCENAS y configurarlo en data/mundo.json.

signal terminado(exito: bool)

const Tema := preload("res://scripts/ui/tema.gd")

## Parámetros de data/mundo.json + datos de la partida (aliados, vars...)
var params: Dictionary = {}
var activo := false
var mensaje := ""
var _sacudida := 0.0
var _rng := RandomNumberGenerator.new()
var _texturas: Dictionary = {}


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.randomize()


func configurar(datos: Dictionary) -> void:
	params = datos


func comenzar() -> void:
	activo = true
	_comenzar()


## Texto de controles que se muestra en la introducción
func texto_controles() -> String:
	return ""


## Texto con el bonus que dan los aliados u objetos (vacío si no hay)
func texto_bonus() -> String:
	return ""


func _comenzar() -> void:
	pass


func ganar(msg := "") -> void:
	if not activo:
		return
	activo = false
	mensaje = msg
	terminado.emit(true)


func perder(msg := "") -> void:
	if not activo:
		return
	activo = false
	mensaje = msg
	terminado.emit(false)


func param(clave: String, defecto: Variant) -> Variant:
	return params.get(clave, defecto)


func aliados() -> int:
	return int(params.get("aliados", 0))


func sacudir(fuerza := 10.0) -> void:
	_sacudida = max(_sacudida, fuerza)


## Llamar al inicio de _draw() para aplicar la sacudida de pantalla
func aplicar_sacudida(delta: float) -> void:
	if _sacudida > 0.1:
		_sacudida = lerp(_sacudida, 0.0, min(delta * 10.0, 1.0))
	else:
		_sacudida = 0.0


func desplazamiento() -> Vector2:
	if _sacudida <= 0.0:
		return Vector2.ZERO
	return Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _sacudida


func texto(pos: Vector2, s: String, tam := 24, color := Tema.TEXTO, alinear := HORIZONTAL_ALIGNMENT_LEFT,
		ancho := -1.0, fuente: Font = null) -> void:
	var f := fuente if fuente else get_theme_default_font()
	draw_string(f, pos, s, alinear, ancho, tam, color)


func texto_centrado(centro_x: float, y: float, s: String, tam := 24, color := Tema.TEXTO, fuente: Font = null) -> void:
	texto(Vector2(centro_x - 600, y), s, tam, color, HORIZONTAL_ALIGNMENT_CENTER, 1200, fuente)


## Fondo con degradado vertical simple
func fondo_degradado(arriba: Color, abajo: Color, pasos := 24) -> void:
	var h := size.y / pasos
	for i in pasos:
		draw_rect(Rect2(0, i * h, size.x, h + 1), arriba.lerp(abajo, float(i) / (pasos - 1)))


func dibujar_corazones(pos: Vector2, vidas: int, maximo: int) -> void:
	for i in maximo:
		var c := Tema.MALO if i < vidas else Color(Tema.BORDE, 0.8)
		var x := pos.x + i * 34
		draw_circle(Vector2(x + 8, pos.y + 8), 8, c)
		draw_circle(Vector2(x + 20, pos.y + 8), 8, c)
		draw_colored_polygon(PackedVector2Array([Vector2(x + 0.5, pos.y + 11), Vector2(x + 27.5, pos.y + 11), Vector2(x + 14, pos.y + 26)]), c)


## Carga una textura y la guarda. Llamar en _ready(): si una textura se carga por
## primera vez dentro de _draw(), el renderizador de compatibilidad la dibuja en blanco.
func precargar(ruta: String) -> void:
	if not _texturas.has(ruta) and ResourceLoader.exists(ruta):
		_texturas[ruta] = load(ruta)


func tex(ruta: String) -> Texture2D:
	return _texturas.get(ruta)


func retrato(id: String) -> Texture2D:
	return tex("res://assets/portraits/%s.png" % id)


func precargar_retratos(ids: Array) -> void:
	for id in ids:
		precargar("res://assets/portraits/%s.png" % id)
