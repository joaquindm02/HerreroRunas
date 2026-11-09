extends RefCounted
## Tema visual común. Usa la misma paleta que el CSS del Twine original.

const FONDO := Color("#14110f")
const PANEL := Color("#1f1a17")
const BORDE := Color("#3a2c22")
const TEXTO := Color("#e8dcc8")
const APAGADO := Color("#a8998a")
const ACENTO := Color("#e0803a")
const ACENTO_CLARO := Color("#ffb070")
const MALO := Color("#c0503a")
const BUENO := Color("#7fbf6a")

const FUENTE_TEXTO := preload("res://assets/fonts/Alegreya.ttf")
const FUENTE_TITULO := preload("res://assets/fonts/Cinzel.ttf")
const FUENTE_RUNAS := preload("res://assets/fonts/NotoSansRunic.ttf")


static var _cache_fuentes: Dictionary = {}


## Fuente variable con un peso dado. Se guarda en caché: los minijuegos la piden
## en cada cuadro y crear una nueva obligaría a rasterizar los glifos otra vez.
static func fuente(base: Font, peso: int) -> FontVariation:
	var clave := "%s:%d" % [base.resource_path, peso]
	if _cache_fuentes.has(clave):
		return _cache_fuentes[clave]
	var f := FontVariation.new()
	f.base_font = base
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	_cache_fuentes[clave] = f
	return f


static func fuente_texto() -> Font:
	return fuente(FUENTE_TEXTO, 400)


static func fuente_negrita() -> Font:
	return fuente(FUENTE_TEXTO, 700)


static func fuente_titulo() -> Font:
	return fuente(FUENTE_TITULO, 700)


static func caja(color: Color, borde: Color, ancho := 2, radio := 6, margen := 12.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_corner_radius_all(radio)
	s.content_margin_left = margen
	s.content_margin_right = margen
	s.content_margin_top = margen * 0.6
	s.content_margin_bottom = margen * 0.6
	return s


static func crear() -> Theme:
	var t := Theme.new()
	t.default_font = fuente_texto()
	t.default_font_size = 24

	# Botones
	t.set_stylebox("normal", "Button", caja(Color(PANEL, 0.92), ACENTO, 2, 6, 18))
	t.set_stylebox("hover", "Button", caja(Color("#2d2420"), ACENTO_CLARO, 2, 6, 18))
	t.set_stylebox("pressed", "Button", caja(ACENTO, ACENTO_CLARO, 2, 6, 18))
	t.set_stylebox("focus", "Button", caja(Color(0, 0, 0, 0), ACENTO_CLARO, 2, 6, 18))
	t.set_stylebox("disabled", "Button", caja(Color(PANEL, 0.6), BORDE, 2, 6, 18))
	t.set_color("font_color", "Button", ACENTO)
	t.set_color("font_hover_color", "Button", ACENTO_CLARO)
	t.set_color("font_pressed_color", "Button", FONDO)
	t.set_color("font_focus_color", "Button", ACENTO_CLARO)
	t.set_color("font_disabled_color", "Button", APAGADO)
	t.set_font("font", "Button", fuente_negrita())

	# Paneles
	t.set_stylebox("panel", "Panel", caja(PANEL, BORDE, 2, 8))
	t.set_stylebox("panel", "PanelContainer", caja(Color(PANEL, 0.96), BORDE, 2, 8, 20))

	# Textos
	t.set_color("font_color", "Label", TEXTO)
	t.set_color("default_color", "RichTextLabel", TEXTO)
	t.set_font("normal_font", "RichTextLabel", fuente_texto())
	t.set_font("bold_font", "RichTextLabel", fuente_negrita())
	t.set_font("italics_font", "RichTextLabel", fuente(FUENTE_TEXTO, 400))
	t.set_font_size("normal_font_size", "RichTextLabel", 25)
	t.set_font_size("bold_font_size", "RichTextLabel", 25)
	t.set_constant("line_separation", "RichTextLabel", 4)

	# Variantes de etiqueta
	t.set_type_variation("Titulo", "Label")
	t.set_font("font", "Titulo", fuente_titulo())
	t.set_font_size("font_size", "Titulo", 52)
	t.set_color("font_color", "Titulo", TEXTO)
	t.set_color("font_shadow_color", "Titulo", Color(0, 0, 0, 0.8))
	t.set_constant("shadow_offset_x", "Titulo", 2)
	t.set_constant("shadow_offset_y", "Titulo", 3)

	t.set_type_variation("Subtitulo", "Label")
	t.set_font("font", "Subtitulo", fuente_titulo())
	t.set_font_size("font_size", "Subtitulo", 28)
	t.set_color("font_color", "Subtitulo", ACENTO)

	t.set_type_variation("Nombre", "Label")
	t.set_font("font", "Nombre", fuente_titulo())
	t.set_font_size("font_size", "Nombre", 24)
	t.set_color("font_color", "Nombre", ACENTO)

	t.set_type_variation("Apagado", "Label")
	t.set_color("font_color", "Apagado", APAGADO)
	t.set_font_size("font_size", "Apagado", 20)

	t.set_type_variation("Runas", "Label")
	t.set_font("font", "Runas", FUENTE_RUNAS)
	t.set_font_size("font_size", "Runas", 26)
	t.set_color("font_color", "Runas", ACENTO)

	# Deslizadores y casillas
	var riel := caja(BORDE, BORDE, 0, 4, 0)
	riel.content_margin_top = 4
	riel.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", riel)
	var lleno := caja(ACENTO, ACENTO, 0, 4, 0)
	lleno.content_margin_top = 4
	lleno.content_margin_bottom = 4
	t.set_stylebox("grabber_area", "HSlider", lleno)
	t.set_stylebox("grabber_area_highlight", "HSlider", lleno)
	t.set_color("font_color", "CheckBox", TEXTO)
	t.set_color("font_hover_color", "CheckBox", ACENTO_CLARO)

	# Barras de progreso de los minijuegos
	t.set_stylebox("background", "ProgressBar", caja(FONDO, BORDE, 2, 4, 0))
	t.set_stylebox("fill", "ProgressBar", caja(ACENTO, ACENTO, 0, 3, 0))
	t.set_color("font_color", "ProgressBar", TEXTO)

	# Barra de scroll discreta
	t.set_stylebox("scroll", "VScrollBar", caja(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4, 2))
	t.set_stylebox("grabber", "VScrollBar", caja(BORDE, BORDE, 0, 4, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", caja(ACENTO, ACENTO, 0, 4, 2))
	return t
