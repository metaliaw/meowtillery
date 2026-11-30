extends Control
## Campaña: 5 batallas seguidas, de Recluta a As. Muestra, según el momento:
##  - sin campaña: una carta por batallón (tanque, gatos y si ya completaste su campaña);
##  - tras una victoria: elegir 1 de 3 cartas de recompensa (van al Arsenal);
##  - en curso: el camino de 5 batallas, medallas de los gatos y el Arsenal;
##  - al final: ¡campaña completada!

const Estilo := preload("res://scripts/estilo.gd")
const Datos := preload("res://scripts/datos.gd")
const Gato := preload("res://scripts/gato_animado.gd")
const Carta := preload("res://scripts/carta.gd")
const ESCENA_MENU := "res://scenes/menu.tscn"
const ESCENA_COMBATE := "res://scenes/combate.tscn"
const NOMBRES_DIFICULTAD := {"recluta": "Recluta", "veterano": "Veterano", "as": "As"}
const ESTRELLAS_DIFICULTAD := {"recluta": 1, "veterano": 2, "as": 3}
## Recorte de la cabeza del gato en su hoja (como en el tablero y la ficha).
const CABEZA := Rect2(3, 0, 26, 20)
const COLOR_GANADA := Color("cfe8c4")
const COLOR_PROXIMA := Color("fff1c2")

var _cartas := {}
var _contenido: VBoxContainer


func _ready() -> void:
	for c in Datos.leer("res://data/cartas.json"):
		_cartas[c["id"]] = c
	theme = Estilo.tema()
	var fondo := ColorRect.new()
	fondo.color = Estilo.TAPETE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 14)
	_contenido.custom_minimum_size = Vector2(900, 0)
	centro.add_child(_contenido)
	_refrescar()


func _refrescar() -> void:
	for hijo in _contenido.get_children():
		_contenido.remove_child(hijo)
		hijo.queue_free()
	_contenido.add_child(Estilo.titulo(tr("CAMPAÑA"), 44))
	if not Partida.campana_activa():
		_pantalla_inicio()
	elif not Partida.campana.get("recompensa", []).is_empty():
		_pantalla_recompensa()
	elif int(Partida.campana["batalla"]) >= Partida.CAMPANA.size():
		_pantalla_final()
	else:
		_pantalla_progreso()


func _texto(t: String, tam: int = 17, color: Color = Estilo.PAPEL) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


## Texto oscuro, centrado y sin capturar el mouse (va dentro de botones y paneles de papel).
func _texto_papel(t: String, tam: int = 15, color: Color = Estilo.TINTA) -> Label:
	var l := _texto(t, tam, color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _boton(texto: String, accion: Callable, ancho: int = 260) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(ancho, 50)
	b.pressed.connect(accion)
	return b


func _fila_centrada(padre: Control = null) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 14)
	(padre if padre != null else _contenido).add_child(fila)
	return fila


## Cara del gato recortada de su hoja, sin suavizar.
func _cara(ruta_gato: String, escala: int) -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(ruta_gato)
	atlas.region = CABEZA
	var r := TextureRect.new()
	r.texture = atlas
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = CABEZA.size * escala
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _sprite(ruta: String, escala: int) -> TextureRect:
	var r := Estilo.imagen(ruta, escala)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return r


# --- Sin campaña: elegir batallón -------------------------------------------

func _pantalla_inicio() -> void:
	_contenido.add_child(_texto(tr("5 batallas seguidas, de Recluta a As, en cinco mapas distintos.\n") +
		tr("Cada gato que sobrevive a una victoria gana una medalla (+%d de vida para el resto de la campaña),\n") % Partida.VIDA_POR_MEDALLA +
		tr("y después de cada victoria eliges una carta para tu Arsenal. Si pierdes, reintentas esa batalla."), 15,
		Color(1, 1, 1, 0.8)))
	_contenido.add_child(_texto(tr("Elige tu batallón:"), 20, Estilo.ACENTO))
	# De a 4 por fila: una carta por batallón con su tanque y sus gatos.
	var batallones: Dictionary = Partida.batallones()
	var fila: HBoxContainer
	for id in batallones:
		if fila == null or fila.get_child_count() == 4:
			fila = _fila_centrada()
		fila.add_child(_carta_batallon(id, batallones[id]))
	_fila_centrada().add_child(_boton(tr("Volver al menú"), _ir_al_menu))


func _carta_batallon(id: String, datos: Dictionary) -> Button:
	var color := Color(datos.get("color", "ffe08a"))
	var completada: bool = Trofeos.tiene("campana_" + id)
	var b := Button.new()
	b.custom_minimum_size = Vector2(268, 180)
	b.tooltip_text = datos.get("lema", "")
	b.add_theme_stylebox_override("normal", _marco(Estilo.PAPEL, color))
	b.add_theme_stylebox_override("hover", _marco(Estilo.PAPEL_HOVER, color))
	b.add_theme_stylebox_override("pressed", _marco(Estilo.ACENTO, color))
	b.set_meta("sonido", "carta")
	b.pressed.connect(func():
		Partida.empezar_campana(id)
		_refrescar())
	var caja := VBoxContainer.new()
	caja.set_anchors_preset(Control.PRESET_FULL_RECT)
	caja.offset_top = 12
	caja.offset_bottom = -6
	caja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja.add_theme_constant_override("separation", 4)
	caja.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(caja)
	caja.add_child(_sprite(datos["unidades"][0]["sprite"], 2))
	caja.add_child(_texto_papel(datos.get("nombre_corto", datos["nombre"]), 19))
	var caras := HBoxContainer.new()
	caras.alignment = BoxContainer.ALIGNMENT_CENTER
	caras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caras.add_theme_constant_override("separation", 6)
	caja.add_child(caras)
	for u in datos["unidades"]:
		if u.has("gato"):
			caras.add_child(_cara(u["gato"], 2))
	if completada:  # si no, nada: menos ruido en la carta
		caja.add_child(_texto_papel("★ " + tr("Completada"), 15, Color("b07a10")))
	return b


## Papel con borde del color del batallón y franja gruesa arriba (como las cartas).
func _marco(fondo: Color, color: Color) -> StyleBoxFlat:
	var s := Estilo.caja(fondo, color, 3)
	s.border_width_top = 8
	return s


# --- Tras una victoria: recompensa -------------------------------------------

func _pantalla_recompensa() -> void:
	_contenido.add_child(_texto(tr("¡Victoria! Tus gatos ganaron medallas."), 22, Estilo.ACENTO))
	_contenido.add_child(_texto(tr("Elige una carta de recompensa: va a tu Arsenal y la puedes llevar a la próxima batalla.")))
	var fila := _fila_centrada()
	for id in Partida.campana["recompensa"]:
		var c: Dictionary = _cartas[id]
		var b := Button.new()
		# Las mismas cartas que en el combate: color de su tipo y costo en moneda.
		Carta.vestir(b, c.get("tipo", ""), c["nombre"], int(c["coste"]), c["texto"], "", "")
		b.custom_minimum_size = Vector2(250, Carta.ALTO)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.set_meta("sonido", "carta")
		b.pressed.connect(func():
			Partida.elegir_recompensa(id)
			_refrescar())
		fila.add_child(b)


# --- Final ------------------------------------------------------------------

func _pantalla_final() -> void:
	_contenido.add_child(_texto(tr("¡CAMPAÑA COMPLETADA!"), 30, Estilo.ACENTO))
	_contenido.add_child(_texto(tr("Tus gatos ganaron las 5 batallas. Estas son sus medallas:")))
	_contenido.add_child(_fila_gatos())
	_fila_centrada().add_child(_boton(tr("Terminar campaña"), func():
		Partida.abandonar_campana()
		_ir_al_menu()))


# --- En curso: el camino de 5 batallas --------------------------------------

func _pantalla_progreso() -> void:
	var c: Dictionary = Partida.campana
	var n: int = c["batalla"]
	var batallones: Dictionary = Partida.batallones()
	_contenido.add_child(_texto(tr("%s · batalla %d de %d") % [batallones[c["batallon"]]["nombre"], n + 1, Partida.CAMPANA.size()], 20, Estilo.ACENTO))
	var camino := _fila_centrada()
	camino.add_theme_constant_override("separation", 0)
	for i in Partida.CAMPANA.size():
		if i > 0:
			camino.add_child(_tramo(i <= n))
		camino.add_child(_parada(i, n, batallones))
	_contenido.add_child(_texto(tr("Medallas de tus gatos (+%d de vida cada una):") % Partida.VIDA_POR_MEDALLA))
	_contenido.add_child(_fila_gatos())
	_contenido.add_child(_fila_arsenal())
	var botones := _fila_centrada()
	botones.add_child(_boton(tr("¡A la batalla!"), func():
		Partida.preparar_batalla_campana()
		get_tree().change_scene_to_file(ESCENA_COMBATE)))
	botones.add_child(_boton(tr("Abandonar campaña"), func():
		Partida.abandonar_campana()
		_refrescar(), 220))
	botones.add_child(_boton(tr("Volver al menú"), _ir_al_menu, 200))


## Una batalla del camino: mapa, dificultad en estrellas, tanque rival y estado.
func _parada(i: int, n: int, batallones: Dictionary) -> PanelContainer:
	var paso: Dictionary = Partida.CAMPANA[i]
	var mapa: Dictionary = Datos.leer(paso["mapa"])
	var rival: Dictionary = batallones[Partida.rival_de_campana(i)]
	var ganada := i < n
	var proxima := i == n
	var panel := PanelContainer.new()
	var fondo: Color = COLOR_GANADA if ganada else (COLOR_PROXIMA if proxima else Estilo.PAPEL)
	panel.add_theme_stylebox_override("panel", Estilo.caja(fondo, Estilo.ACENTO if proxima else Estilo.TINTA, 4 if proxima else 2))
	panel.custom_minimum_size = Vector2(176, 0)
	if not ganada and not proxima:
		panel.modulate = Color(1, 1, 1, 0.7)  # las que vienen, un poco apagadas
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	panel.add_child(caja)
	caja.add_child(_texto_papel(tr("Batalla %d") % (i + 1), 15, Color("6b6b78")))
	caja.add_child(_texto_papel(mapa.get("nombre", tr("Mapa")), 18))
	var estrellas := int(ESTRELLAS_DIFICULTAD.get(paso["dificultad"], 1))
	caja.add_child(_texto_papel("%s %s" % ["★".repeat(estrellas) + "☆".repeat(3 - estrellas),
		tr(NOMBRES_DIFICULTAD[paso["dificultad"]])], 15, Color("b07a10")))
	caja.add_child(_sprite(rival["unidades"][0]["sprite"], 1))
	caja.add_child(_texto_papel(tr("vs %s") % rival["nombre_corto"], 15))
	var estado := tr("Ganada") if ganada else (tr("Próxima") if proxima else tr("Por jugar"))
	caja.add_child(_texto_papel(estado, 17, Color("2f7a45") if ganada else (Color("b07a10") if proxima else Color("6b6b78"))))
	return panel


## Tramo del camino entre dos batallas: lleno si ya llegaste, punteado si no.
func _tramo(recorrido: bool) -> Control:
	var t := Tramo.new()
	t.recorrido = recorrido
	return t


class Tramo extends Control:
	const Estilo := preload("res://scripts/estilo.gd")
	var recorrido := false

	func _init() -> void:
		custom_minimum_size = Vector2(22, 0)
		size_flags_vertical = Control.SIZE_FILL

	func _draw() -> void:
		var y := size.y / 2
		if recorrido:
			draw_line(Vector2(0, y), Vector2(size.x, y), Estilo.ACENTO, 5.0)
		else:
			for x in range(2, int(size.x), 7):
				draw_line(Vector2(x, y), Vector2(x + 3, y), Color(1, 1, 1, 0.45), 3.0)


## Los gatos del batallón de la campaña, con sus medallas.
func _fila_gatos() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 30)
	var medallas: Dictionary = Partida.campana.get("medallas", {})
	for u in Partida.batallones()[Partida.campana["batallon"]]["unidades"]:
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 2)
		var gato := Gato.new(3, load(u["gato"]))
		gato.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		caja.add_child(gato)
		var n := int(medallas.get(u["id"], 0))
		caja.add_child(_texto("%s\n%s" % [u["nombre"], "★".repeat(n) if n > 0 else tr("sin medallas")], 15))
		fila.add_child(caja)
	return fila


## Arsenal: marcar hasta 2 cartas para llevar a la próxima batalla.
func _fila_arsenal() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 8)
	var titulo := Label.new()
	titulo.add_theme_color_override("font_color", Estilo.ACENTO)
	fila.add_child(titulo)
	if Partida.arsenal.is_empty():
		titulo.text = tr("Arsenal vacío: derriba tanques y gana batallas para conseguir cartas.")
		return fila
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
			_refrescar.call_deferred())
		fila.add_child(b)
	return fila


func _ir_al_menu() -> void:
	get_tree().change_scene_to_file(ESCENA_MENU)
