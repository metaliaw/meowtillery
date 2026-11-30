extends HFlowContainer
## Leyenda bajo el tablero: qué significa cada marca (los mismos colores y formas que
## dibuja scripts/tablero.gd).

const Estilo := preload("res://scripts/estilo.gd")


func _init() -> void:
	add_theme_constant_override("h_separation", 18)
	add_theme_constant_override("v_separation", 2)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item("mover", tr("Puedes ir"))
	_item("amenaza", tr("Alcance del enemigo elegido"))
	_item("alcance", tr("A tiro de la carta"))
	_item("peligro", tr("Te pueden derribar"))


func _item(tipo: String, texto: String) -> void:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 5)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fila)
	var icono := Icono.new()
	icono.tipo = tipo
	fila.add_child(icono)
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", Estilo.TAM_MIN)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	fila.add_child(l)


class Icono extends Control:
	const Tablero := preload("res://scripts/tablero.gd")
	var tipo := ""

	func _init() -> void:
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2
		var tinta := Tablero.COLOR_TINTA
		match tipo:
			"mover":
				draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Tablero.COLOR_MOVIMIENTO)
				draw_circle(c, 6.5, tinta)
				draw_circle(c, 5.0, Tablero.COLOR_PUNTO_MOVIMIENTO)
			"amenaza":
				draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Tablero.COLOR_AMENAZA)
				draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Tablero.COLOR_BORDE_AMENAZA, false, 3.0)
			"alcance":
				var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
				for e in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
						[r.end, Vector2(-1, -1)], [Vector2(r.position.x, r.end.y), Vector2(1, -1)]]:
					var p: Vector2 = e[0]
					var s: Vector2 = e[1]
					draw_line(p, p + Vector2(s.x * 7, 0), Tablero.COLOR_ALCANCE, 3.0)
					draw_line(p, p + Vector2(0, s.y * 7), Tablero.COLOR_ALCANCE, 3.0)
			"peligro":
				draw_circle(c, 10.0, tinta)
				draw_circle(c, 8.0, Color("e84a5f"))
				draw_circle(c + Vector2(0, -1), 5.0, Color.WHITE)
				draw_rect(Rect2(c + Vector2(-3, 2), Vector2(6, 4)), Color.WHITE)
				draw_circle(c + Vector2(-2, -1), 1.4, tinta)
				draw_circle(c + Vector2(2, -1), 1.4, tinta)
