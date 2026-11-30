extends RefCounted
## Cara de una carta de la mano (un Button sin texto propio): franja y marco del color de
## su tipo, el costo en una moneda, el nombre, y debajo qué hace o, si no se puede jugar,
## por qué. Así se distingue de un vistazo un ataque de una defensa y no hay que pasar el
## mouse para saber qué falta.

const Estilo := preload("res://scripts/estilo.gd")

## Color de cada tipo de carta (data/cartas.json, campo "tipo").
const COLOR_TIPO := {
	"ataque": Color("d8435a"),
	"defensa": Color("3f7fd0"),
	"apoyo": Color("3fa86a"),
	"maniobra": Color("e08a2c"),
	"aereo": Color("8a62cc"),
}
const COLOR_BOTIN := Color("c8961e")
## Alto fijo: el texto nunca agranda la carta, así la fila de abajo no se mueve.
const ALTO := 108
const INTERLINEADO := -5
const COLOR_MOTIVO := Color("a3283c")


static func color_de(tipo: String) -> Color:
	return COLOR_TIPO.get(tipo, Estilo.TINTA)


## Arma la carta sobre `b`. `cuerpo`: qué hace; `pie`: dato extra que va solo en el texto
## al pasar el mouse (la recarga: en la cara no cabía y, mientras recarga, el motivo ya lo dice);
## `motivo`: si no es "", la carta está deshabilitada y se muestra eso en vez del cuerpo.
static func vestir(b: Button, tipo: String, nombre: String, coste: int, cuerpo: String, pie: String,
		motivo: String, botin: bool = false) -> void:
	var color: Color = COLOR_BOTIN if botin else color_de(tipo)
	b.text = ""
	b.custom_minimum_size = Vector2(120, ALTO)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var fondo := Color("fff1c2") if botin else Estilo.PAPEL
	b.add_theme_stylebox_override("normal", _marco(fondo, color))
	b.add_theme_stylebox_override("hover", _marco(Color("fff8dc") if botin else Estilo.PAPEL_HOVER, color))
	b.add_theme_stylebox_override("pressed", _marco(Estilo.ACENTO, color))
	b.add_theme_stylebox_override("disabled", _marco(Color("c9ccd6"), color.lerp(Color("6b6b78"), 0.55)))
	b.disabled = motivo != ""
	var tipo_texto: String = tr_tipo(tipo, botin)
	b.tooltip_text = (motivo if motivo != "" else "%s · %s" % [tipo_texto, cuerpo.replace("\n", " ")]) \
		+ ("\n" + pie if pie != "" else "")

	var margen := MarginContainer.new()
	margen.set_anchors_preset(Control.PRESET_FULL_RECT)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 8)
	margen.add_theme_constant_override("margin_top", 10)  # debajo de la franja de color
	margen.add_theme_constant_override("margin_bottom", 4)
	b.add_child(margen)
	var caja := VBoxContainer.new()
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 1)
	margen.add_child(caja)

	var cabecera := HBoxContainer.new()
	cabecera.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cabecera.add_theme_constant_override("separation", 6)
	caja.add_child(cabecera)
	var moneda := Moneda.new()
	moneda.valor = coste
	moneda.apagada = b.disabled
	cabecera.add_child(moneda)
	var titulo := _texto(cabecera, ("%s · %s" % [TranslationServer.translate("BOTÍN"), nombre]) if botin else nombre,
		Estilo.TINTA if not b.disabled else Color("4a4858"))
	titulo.clip_text = true
	titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	if b.disabled:
		var por_que := _texto(caja, motivo, COLOR_MOTIVO)
		por_que.max_lines_visible = 3
	else:
		var que_hace := _texto(caja, cuerpo, Estilo.TINTA)
		que_hace.max_lines_visible = 3


## Versión chica para el Arsenal (un botón que se marca para llevar la carta): borde del
## color del tipo, la moneda, el nombre y un ✓ si va elegida. Lo que hace, al pasar el mouse.
static func chip(b: Button, tipo: String, nombre: String, coste: int, cuerpo: String, elegida: bool) -> void:
	var color: Color = color_de(tipo)
	b.text = ""
	b.toggle_mode = true
	b.button_pressed = elegida
	b.custom_minimum_size = Vector2(0, 40)
	var fondo := Color("ffd166") if elegida else Color("fff1c2")
	for estado in ["normal", "pressed"]:
		b.add_theme_stylebox_override(estado, _borde_chip(fondo, color, elegida))
	for estado in ["hover", "hover_pressed"]:
		b.add_theme_stylebox_override(estado, _borde_chip(fondo.lightened(0.25), color, elegida))
	b.tooltip_text = "%s · %s" % [tr_tipo(tipo, false), cuerpo.replace("\n", " ")]
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 6)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 8
	fila.offset_right = -8
	b.add_child(fila)
	var moneda := Moneda.new()
	moneda.valor = coste
	fila.add_child(moneda)
	var titulo := _texto(fila, ("✓ " if elegida else "") + nombre, Estilo.TINTA)
	titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# El botón no sabe el ancho de sus hijos: se lo pedimos según el nombre.
	var fuente := b.get_theme_font("font")
	var ancho := fuente.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.TAM_MIN).x
	b.custom_minimum_size.x = ancho + 24 + 6 + 20


static func _borde_chip(fondo: Color, color: Color, elegida: bool) -> StyleBoxFlat:
	var s := Estilo.caja(fondo, Estilo.TINTA if elegida else color, 3)
	s.border_width_left = 7
	return s


static func tr_tipo(tipo: String, botin: bool) -> String:
	if botin:
		return TranslationServer.translate("Botín de un solo uso")
	match tipo:
		"ataque": return TranslationServer.translate("Ataque")
		"defensa": return TranslationServer.translate("Defensa")
		"apoyo": return TranslationServer.translate("Apoyo")
		"maniobra": return TranslationServer.translate("Maniobra")
		"aereo": return TranslationServer.translate("Avión")
	return ""


static func _texto(padre: Control, texto: String, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", Estilo.TAM_MIN)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", INTERLINEADO)
	padre.add_child(l)
	return l


## Papel con borde del color del tipo y una franja gruesa arriba (como el palo de una carta).
static func _marco(fondo: Color, color: Color) -> StyleBoxFlat:
	var s := Estilo.caja(fondo, color, 3)
	s.border_width_top = 7
	s.set_content_margin_all(0)
	return s


# ---------------------------------------------------------------------------
## Moneda de energía con un número (el costo de una carta) o vacía (energía gastada).
class Moneda extends Control:
	const Estilo := preload("res://scripts/estilo.gd")
	const ORO := Color("ffd166")
	const ORO_OSCURO := Color("c8961e")
	var valor := -1       # -1: sin número (para la fila de energía)
	var apagada := false  # gastada o carta que no se puede jugar
	var radio := 11.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(24, 24)

	func _draw() -> void:
		var c := size / 2
		draw_circle(c, radio, Estilo.TINTA)
		if apagada and valor < 0:
			draw_circle(c, radio - 2, Color(0, 0, 0, 0.35))  # hueco: energía ya usada
			return
		draw_circle(c, radio - 2, Color("b9b4a6") if apagada else ORO)
		draw_arc(c, radio - 4, PI * 1.05, PI * 1.6, 8, Color(1, 1, 1, 0.6), 2.0)  # brillo
		if valor >= 0:
			var fuente := get_theme_default_font()
			var t := str(valor)
			var ancho := fuente.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(fuente, c + Vector2(-ancho / 2, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Estilo.TINTA)
