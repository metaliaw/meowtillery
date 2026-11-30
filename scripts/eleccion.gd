extends Control
## Elegir batallón: una pestaña por batallón y, abajo, la carta grande del elegido con su
## lema, sus gatos, sus manías y sus cartas (con 6 batallones ya no caben todos en fila).
## Las pestañas se angostan para que entren todas en el ancho de la carta.

const Estilo := preload("res://scripts/estilo.gd")
const Datos := preload("res://scripts/datos.gd")
const Gato := preload("res://scripts/gato_animado.gd")
const Ficha := preload("res://scripts/ficha.gd")
const Carta := preload("res://scripts/carta.gd")

const ESCENA_COMBATE := "res://scenes/combate.tscn"
const ESCENA_MENU := "res://scenes/menu.tscn"
const ANCHO_CARTA := 1180
const ANCHO_GATO := 370


var _cartas := {}  # id -> carta, para mostrar las cartas de cada gato
var _casco_mayor := 1  # la vida más alta del juego: escala de las barras de vida
var _arsenal: HBoxContainer
var _detalle: Control  # donde va la carta del batallón elegido


func _ready() -> void:
	for c in Datos.leer("res://data/cartas.json"):
		_cartas[c["id"]] = c
	for bat in Partida.batallones().values():
		for u in bat["unidades"]:
			_casco_mayor = maxi(_casco_mayor, int(u["casco"]))
	theme = Estilo.tema()
	var fondo := ColorRect.new()
	fondo.color = Estilo.TAPETE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	centro.add_child(columna)
	columna.add_child(Estilo.titulo(tr("ELIGE TU BATALLÓN"), 34))
	var opciones := HBoxContainer.new()
	opciones.alignment = BoxContainer.ALIGNMENT_CENTER
	opciones.add_theme_constant_override("separation", 40)
	opciones.add_child(_selector_dificultad())
	opciones.add_child(_selector_rival())
	columna.add_child(opciones)

	# Pestañas: un botón por batallón, con su tanque más representativo.
	var pestanas := HBoxContainer.new()
	pestanas.alignment = BoxContainer.ALIGNMENT_CENTER
	pestanas.add_theme_constant_override("separation", 8)
	columna.add_child(pestanas)
	_detalle = CenterContainer.new()
	columna.add_child(_detalle)
	var batallones: Dictionary = Partida.batallones()
	var grupo := ButtonGroup.new()
	var inicial: String = Partida.jugador if batallones.has(Partida.jugador) else batallones.keys()[0]
	for id in batallones:
		var b := Button.new()
		b.text = batallones[id]["nombre_corto"]
		b.icon = load(batallones[id]["unidades"][0]["sprite"])
		b.expand_icon = false
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(mini(186, (ANCHO_CARTA - 8 * (batallones.size() - 1)) / batallones.size()), 0)
		b.add_theme_font_size_override("font_size", 15)
		# Franja del color del batallón arriba (como las cartas de la campaña); elegido, todo de color.
		var color := Color(batallones[id]["color"])
		for estado in ["normal", "hover"]:
			var franja := Estilo.caja(Estilo.PAPEL if estado == "normal" else Estilo.PAPEL_HOVER, color, 3)
			franja.border_width_top = 7
			franja.content_margin_top = 4
			franja.content_margin_bottom = 4
			b.add_theme_stylebox_override(estado, franja)
		var elegida := Estilo.caja(color, Estilo.TINTA, 4)
		elegida.content_margin_top = 4
		elegida.content_margin_bottom = 4
		b.add_theme_stylebox_override("pressed", elegida)
		b.button_pressed = id == inicial
		b.toggled.connect(func(activo: bool):
			if activo:
				_mostrar_batallon(id))
		pestanas.add_child(b)
	_mostrar_batallon(inicial)

	# Abajo: Volver y el Arsenal (cartas de botín guardadas para llevar a la batalla).
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	columna.add_child(pie)
	var volver := Button.new()
	volver.text = tr("Volver")
	volver.custom_minimum_size = Vector2(140, 44)
	volver.pressed.connect(func(): get_tree().change_scene_to_file(ESCENA_MENU))
	pie.add_child(volver)
	_arsenal = HBoxContainer.new()
	_arsenal.add_theme_constant_override("separation", 8)
	_arsenal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pie.add_child(_arsenal)
	_refrescar_arsenal()


func _mostrar_batallon(id: String) -> void:
	for hijo in _detalle.get_children():
		_detalle.remove_child(hijo)
		hijo.queue_free()
	_detalle.add_child(_carta(id, Partida.batallones()[id]))


## Fila del Arsenal: cada carta guardada es un botón que se marca para llevarla (hasta 2).
func _refrescar_arsenal() -> void:
	for hijo in _arsenal.get_children():
		_arsenal.remove_child(hijo)
		hijo.queue_free()
	var titulo := Label.new()
	titulo.add_theme_color_override("font_color", Estilo.ACENTO)
	_arsenal.add_child(titulo)
	if Partida.arsenal.is_empty():
		titulo.text = tr("Arsenal vacío: derriba tanques enemigos y quédate con sus cartas.")
		return
	titulo.text = tr("Arsenal (llevas %d/%d):") % [Partida.llevar.size(), Partida.LLEVAR_MAX]
	for i in Partida.arsenal.size():
		var id: String = Partida.arsenal[i]
		var b := Button.new()
		b.text = _cartas[id]["nombre"] if _cartas.has(id) else id
		b.toggle_mode = true
		b.button_pressed = Partida.llevar.has(i)
		b.custom_minimum_size = Vector2(0, 40)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", Estilo.caja(Color("fff1c2"), Color("c8961e"), 3))
		b.add_theme_stylebox_override("pressed", Estilo.caja(Color("ffd166"), Estilo.TINTA, 3))
		b.toggled.connect(func(_activo: bool):
			Partida.alternar_llevar(i)
			_refrescar_arsenal.call_deferred())
		_arsenal.add_child(b)


## Rival: al azar o un batallón fijo, en una lista desplegable (con 7 batallones los botones
## ya no cabían). Si eliges el mismo que juegas, sale uno al azar.
func _selector_rival() -> Control:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	caja.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = tr("Rival:")
	fila.add_child(etiqueta)
	var ids: Array = [""] + Partida.batallones().keys()
	var lista := OptionButton.new()
	lista.custom_minimum_size = Vector2(200, 30)
	lista.add_theme_font_size_override("font_size", 15)
	lista.get_popup().add_theme_font_size_override("font_size", 16)
	for id in ids:
		lista.add_item(tr("Al azar") if id == "" else Partida.batallones()[id]["nombre_corto"])
	lista.selected = maxi(ids.find(Partida.rival_elegido), 0)
	lista.item_selected.connect(func(i: int): Partida.rival_elegido = ids[i])
	fila.add_child(lista)
	caja.add_child(_fila_mapas())
	return caja


## Mapa de la batalla suelta: al azar o uno fijo.
func _fila_mapas() -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	var etiqueta := Label.new()
	etiqueta.text = tr("Mapa:")
	fila.add_child(etiqueta)
	var grupo := ButtonGroup.new()
	for nombre in [""] + Partida.MAPAS.keys():
		var b := Button.new()
		b.text = tr("Al azar") if nombre == "" else tr(nombre)
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(0, 30)
		b.add_theme_font_size_override("font_size", 15)
		b.button_pressed = nombre == Partida.mapa_elegido
		b.toggled.connect(func(activo: bool):
			if activo:
				Partida.mapa_elegido = nombre)
		fila.add_child(b)
	return fila


## Tres botones (Recluta / Veterano / As) y una línea que explica el elegido.
func _selector_dificultad() -> Control:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 10)
	caja.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = tr("Dificultad:")
	fila.add_child(etiqueta)
	var explicacion := Label.new()
	explicacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explicacion.add_theme_color_override("font_color", Estilo.ACENTO)
	explicacion.add_theme_font_size_override("font_size", 15)
	explicacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explicacion.custom_minimum_size = Vector2(470, 0)  # que el texto largo no ensanche la pantalla
	var grupo := ButtonGroup.new()
	for id in Partida.DIFICULTADES:
		var d: Dictionary = Partida.DIFICULTADES[id]
		var b := Button.new()
		b.text = tr(d["nombre"])
		b.toggle_mode = true
		b.button_group = grupo
		b.custom_minimum_size = Vector2(130, 36)
		b.button_pressed = id == Partida.dificultad
		b.toggled.connect(func(activo: bool):
			if activo:
				Partida.dificultad = id
				explicacion.text = tr(d["texto"]))
		fila.add_child(b)
	explicacion.text = tr(Partida.DIFICULTADES[Partida.dificultad]["texto"])
	caja.add_child(explicacion)
	return caja


func _carta(id: String, b: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(ANCHO_CARTA, 0)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	panel.add_child(caja)

	# Nombre y lema en una línea: el alto hace falta para los gatos (y que quepa el Arsenal).
	var cabecera := HBoxContainer.new()
	cabecera.alignment = BoxContainer.ALIGNMENT_CENTER
	cabecera.add_theme_constant_override("separation", 12)
	caja.add_child(cabecera)
	var nombre := Estilo.texto_en_papel(b["nombre"], 22)
	nombre.autowrap_mode = TextServer.AUTOWRAP_OFF  # en una fila, con ajuste se encoge a una letra
	cabecera.add_child(nombre)
	var lema := Estilo.texto_en_papel("«%s»" % b["lema"], 15)
	lema.autowrap_mode = TextServer.AUTOWRAP_OFF
	lema.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabecera.add_child(lema)
	var descripcion := Estilo.texto_en_papel(b["descripcion"], 15)
	descripcion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	descripcion.add_theme_color_override("font_color", Color("4a4858"))
	caja.add_child(descripcion)

	# Los tres gatos lado a lado: cara, tanque, vida, movimiento y blindaje a la vista; la
	# manía en una línea; y sus cartas como fichas del color de su tipo.
	var tripulacion := HBoxContainer.new()
	tripulacion.alignment = BoxContainer.ALIGNMENT_CENTER
	tripulacion.add_theme_constant_override("separation", 14)
	caja.add_child(tripulacion)
	var gatos: Array[Gato] = []
	for u in b["unidades"]:
		var gato := Gato.new(2, load(u["gato"]))
		gatos.append(gato)
		tripulacion.add_child(_tripulante(u, gato))

	var elegir := Button.new()
	elegir.text = tr("Jugar con este batallón")
	elegir.custom_minimum_size = Vector2(360, 42)
	elegir.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	elegir.pressed.connect(func():
		Partida.preparar_partida_libre()
		Partida.elegir(id)
		get_tree().change_scene_to_file(ESCENA_COMBATE))
	# Al pasar por el botón, los gatos de ese batallón se alegran.
	elegir.mouse_entered.connect(func():
		for g in gatos:
			g.animar("happy", 0.9))
	caja.add_child(elegir)
	return panel


## Un gato del batallón: arriba cara, nombre, tanque, vida, movimiento y blindaje; debajo
## su manía y sus cartas.
func _tripulante(u: Dictionary, gato: Gato) -> Control:
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(ANCHO_GATO, 0)
	columna.add_theme_constant_override("separation", 4)
	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 8)
	columna.add_child(arriba)
	gato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(gato)
	var datos := VBoxContainer.new()
	datos.add_theme_constant_override("separation", 0)
	datos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	datos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(datos)
	datos.add_child(Estilo.texto_en_papel(u["nombre"], 18))
	var clase := clampi(int(u.get("clase", 1)), 1, 3)
	var tanque := Estilo.texto_en_papel("%s · %s %s" % [u["inspirado_en"], [tr("Ligero"), tr("Medio"), tr("Pesado")][clase - 1],
		"▲".repeat(clase)], 15)
	tanque.add_theme_color_override("font_color", Color("6b6b78"))
	tanque.autowrap_mode = TextServer.AUTOWRAP_OFF
	tanque.clip_text = true
	tanque.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tanque.custom_minimum_size = Vector2(1, 0)
	tanque.mouse_filter = Control.MOUSE_FILTER_STOP
	tanque.tooltip_text = tanque.text
	datos.add_child(tanque)
	var medidas := Medidas.new()
	medidas.casco = int(u["casco"])
	medidas.casco_mayor = _casco_mayor
	medidas.movimiento = int(u["movimiento"])
	datos.add_child(medidas)
	# El mismo dibujo del blindaje que la ficha del combate, más chico.
	var blindaje := Ficha.Diagrama.new(84.0)
	var lados: Dictionary = u["blindaje"]
	if u.get("mania") == "fundido":
		lados = lados.merged({"flanco": lados["frente"]}, true)
	blindaje.configurar(lados, Vector2i.RIGHT, "")
	blindaje.tooltip_text = tr("Blindaje: frente %d · flanco %d · trasera %d") % [
		int(lados["frente"]), int(lados["flanco"]), int(lados.get("trasera", 0))]
	arriba.add_child(blindaje)

	var mania := Estilo.texto_en_papel(tr(u["mania_texto"]), 15)
	mania.add_theme_constant_override("line_spacing", -4)
	columna.add_child(mania)

	var fichas := HFlowContainer.new()
	fichas.add_theme_constant_override("h_separation", 6)
	fichas.add_theme_constant_override("v_separation", 4)
	columna.add_child(fichas)
	for id in u.get("habilidades", []):
		if _cartas.has(id):
			fichas.add_child(_ficha_carta(_cartas[id]))
	return columna


## Carta de un gato en chico: su nombre con el color de su tipo; al pasar el mouse, qué hace.
func _ficha_carta(c: Dictionary) -> Control:
	var panel := PanelContainer.new()
	var color: Color = Carta.color_de(c.get("tipo", ""))
	var s := Estilo.caja(Estilo.PAPEL, color, 2)
	s.border_width_left = 6
	s.set_content_margin_all(3)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.shadow_size = 0
	panel.add_theme_stylebox_override("panel", s)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	panel.tooltip_text = "%s · %s (%d)\n%s" % [Carta.tr_tipo(c.get("tipo", ""), false), c["nombre"], int(c["coste"]),
		tr(c["texto"]).replace("\n", " ")]
	var l := Label.new()
	l.text = c["nombre"]
	l.add_theme_font_size_override("font_size", Estilo.TAM_MIN)
	l.add_theme_color_override("font_color", Estilo.TINTA)
	panel.add_child(l)
	return panel


# ---------------------------------------------------------------------------
## Vida en barra (a escala de la más alta del juego) y movimiento en puntos.
class Medidas extends Control:
	const Estilo := preload("res://scripts/estilo.gd")
	var casco := 1
	var casco_mayor := 1
	var movimiento := 0

	func _init() -> void:
		custom_minimum_size = Vector2(150, 42)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fuente := get_theme_default_font()
		var tinta := Color("4a4858")
		draw_string(fuente, Vector2(0, 15), tr("Vida"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tinta)
		var r := Rect2(Vector2(54, 5), Vector2(maxf(size.x - 54 - 28, 20), 10))
		draw_rect(r, Color(0, 0, 0, 0.15))
		draw_rect(Rect2(r.position, Vector2(r.size.x * float(casco) / casco_mayor, r.size.y)), Color("4fb87a"))
		draw_rect(r, Estilo.TINTA, false, 1.5)
		draw_string(fuente, Vector2(r.end.x + 5, 15), str(casco), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tinta)
		draw_string(fuente, Vector2(0, 37), tr("Mover"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tinta)
		for i in movimiento:
			var c := Vector2(60 + i * 14, 32)
			draw_circle(c, 5.5, Estilo.TINTA)
			draw_circle(c, 4.0, Color("6fb6ff"))
