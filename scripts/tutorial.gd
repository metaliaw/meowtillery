extends Control
## Tutorial: Muffy y la teniente Michi explican el juego en páginas cortas (2-3 líneas),
## cada una con lo que explica tal como se ve en el juego: tanques, gatos, losetas, la
## leyenda del tablero, el blindaje, cartas de verdad, la barra de moral...
## Cada página dice quién habla ("habla"; Muffy por defecto) y qué muestra:
##   imagenes (+ escala), gatos, leyenda, blindaje, cartas ([{id, motivo?, botin?}]),
##   energia (monedas) y moral.

const Estilo := preload("res://scripts/estilo.gd")
const Datos := preload("res://scripts/datos.gd")
const Gato := preload("res://scripts/gato_animado.gd")
const Globo := preload("res://scripts/globo.gd")
const Carta := preload("res://scripts/carta.gd")
const Ficha := preload("res://scripts/ficha.gd")
const Leyenda := preload("res://scripts/leyenda_tablero.gd")

const ESCENA_COMBATE := "res://scenes/eleccion.tscn"  # primero se elige batallón
const ESCENA_MENU := "res://scenes/menu.tscn"
const HOJA_MICHI := "res://assets/gatos/michi.png"
const NOMBRES := {"muffy": "Muffy, instructora", "michi": "Teniente Michi"}
## Cuánto rato mueve la boca quien habla al cambiar de página.
const SEGUNDOS_HABLANDO := 1.6
const ANCHO_CARTA := 190

const PAGINAS := [
	{
		"texto": "¡Hola! Soy Muffy y hoy soy tu instructora. Aquí las tripulaciones son gatos y los tanques son de verdad. Cada batalla es de 3 contra 3.",
		"imagenes": ["res://assets/centurion.png", "res://assets/is2.png", "res://assets/sherman.png"],
		"escala": 2,
		"anim": "happy",
	},
	{
		"texto": "Primero eliges batallón. Los británicos no pelean sin té, los soviéticos atacan todos juntos, los estadounidenses reparan todo y los italianos esperan camuflados para emboscar.",
		"gatos": ["res://assets/gatos/earl_grey.png", "res://assets/gatos/boris.png",
			"res://assets/gatos/pancake.png", "res://assets/gatos/tiramisu.png"],
	},
	{
		"texto": "Los finlandeses rodean al enemigo y no se rinden, los suecos son neutrales... hasta que se enojan, y la Mancomunidad se cuida entre ellos y trae un tractor lleno de ametralladoras.",
		"gatos": ["res://assets/gatos/pulla.png", "res://assets/gatos/kanelbulle.png", "res://assets/gatos/pavlova.png"],
	},
	{
		"texto": "Cada gato tiene una manía. Earl Grey recupera moral si se queda quieto tomando té; Boris tiene un cañón enorme pero recarga lento. Pasa el mouse por la manía en su ficha para leerla entera.",
		"gatos": ["res://assets/gatos/earl_grey.png", "res://assets/gatos/boris.png"],
		"anim": "happy",
	},
	{
		"texto": "El campo de batalla es una mesa de cartas. El llano cuesta 1 de movimiento. El bosque y las ruinas cuestan 2, pero te cubren: +1 y +2 de blindaje.",
		"imagenes": ["res://assets/terreno/llano_0.png", "res://assets/terreno/bosque_0.png", "res://assets/terreno/ruinas_0.png"],
		"escala": 2,
	},
	{
		"texto": "Las cartas boca abajo son rocas: no se pasa ni se ve a través de ellas (la artillería sí, porque cae desde arriba). En el desierto hay minas que explotan con 1 o 2 en el dado, y el río solo se cruza por el puente o el vado.",
		"imagenes": ["res://assets/terreno/roca_0.png", "res://assets/terreno/mina_0.png",
			"res://assets/terreno/rio_0.png", "res://assets/terreno/puente_0.png"],
		"escala": 2,
	},
	{
		"texto": "Haz clic en uno de tus tanques para elegirlo. Las casillas con punto azul son a dónde puede ir; si el punto tiene anillo rojo, ahí te alcanza el enemigo que elegiste. Abajo del tablero hay una leyenda.",
		"leyenda": true,
	},
	{
		"texto": "¡Ojo con la flecha amarilla! Cada tanque mira hacia donde dio su último paso. El frente es lo más blindado; el flanco y la trasera, mucho menos. Rodea a los enemigos y dales por el costado.",
		"blindaje": true,
		"anim": "alert",
	},
	{
		"texto": "Y ella es la teniente Michi, que te explica las cartas. A veces aparece en batalla de inspección sorpresa y da órdenes: obedécela. Y un consejo: no intentes hacerle cariño.",
		"anim": "alert",
	},
	{
		"habla": "michi",
		"texto": "Escucha bien, recluta. Elige un tanque y abajo verás sus cartas. El color dice qué hacen: rojo ataca, azul defiende, verde apoya y naranja maniobra. La moneda es lo que cuesta.",
		"cartas": [{"id": "disparo_17lb"}, {"id": "humo"}, {"id": "te"}],
	},
	{
		"habla": "michi",
		"texto": "Tienes 3 monedas de energía por turno para todo el pelotón. Elige el blanco con clic en un enemigo y pasa el mouse sobre una carta para ver el daño. Si no se puede jugar, la carta te dice por qué.",
		"cartas": [{"id": "disparo_17lb", "motivo": true}],
		"energia": 3,
	},
	{
		"habla": "michi",
		"texto": "El enemigo avisa lo que va a hacer: no es amabilidad, es pura torpeza. Si le disparas a uno que no tienes enfrente, pierdes 2 de daño. Usa Encarar primero, que además le da tu frente blindado.",
		"cartas": [{"id": "girar"}],
		"anim": "angry",
	},
	{
		"habla": "michi",
		"texto": "La moral. Cada tanque tiene 5. Baja si te pegan fuerte o si cae un compañero, y más si estaba pegado a él. La Hora del té de Earl Grey la levanta.",
		"moral": true,
	},
	{
		"habla": "michi",
		"texto": "Con 1 de moral la tripulación está nerviosa y pega 1 menos. Con 0 entra en pánico y pierde el turno, aunque después se calma. Yo no necesito té: nací con la moral alta.",
		"moral": true,
		"anim": "angry",
	},
	{
		"texto": "Cuando no te quede nada por hacer, pulsa Terminar turno. ¡Derrota a todos los enemigos para ganar! Cada tanque que derribes te deja quedarte con una de sus cartas: es botín, y lo que no uses se guarda en tu Arsenal.",
		"cartas": [{"id": "seis_ametralladoras", "botin": true}],
	},
	{
		"texto": "En Veterano y As puedes pedir un avión una vez por batalla. En As el enemigo también: si ves una mira roja en el tablero, ¡sal de esa casilla!",
		"imagenes": ["res://assets/aviones/typhoon.png", "res://assets/aviones/il2.png"],
		"escala": 2,
		"anim": "alert",
	},
	{
		"texto": "En el turno 3 se tira el dado del frente: puede llover, haber niebla o llegar pescado para todos. En el turno 5 aparece un Chaffee perdido con el mapa al revés y se une al bando que va perdiendo.",
		"imagenes": ["res://assets/chaffee.png"],
		"escala": 2,
	},
	{
		"texto": "Y tranquilo: si un tanque cae, su gato siempre salta y escapa a salvo. ¿Lista la tripulación?",
		"gatos": ["res://assets/gatos/earl_grey.png", "res://assets/gatos/crumpet.png", "res://assets/gatos/marmalade.png"],
		"anim": "happy",
	},
]

var _pagina := 0
var _cartas := {}
var _muffy: Gato
var _michi: Gato
var _quien: Label
var _globo: Globo
var _imagenes: HBoxContainer
var _contador: Label
var _anterior: Button
var _siguiente: Button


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
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	centro.add_child(columna)
	columna.add_child(Estilo.titulo(tr("CÓMO SE JUEGA"), 44))

	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 30)  # espacio para la colita del globo
	columna.add_child(fila)
	_muffy = Gato.new(7)
	_muffy.size_flags_vertical = Control.SIZE_SHRINK_END
	fila.add_child(_muffy)

	var derecha := VBoxContainer.new()
	derecha.add_theme_constant_override("separation", 16)
	fila.add_child(derecha)
	_quien = Estilo.titulo("", 24)
	_quien.add_theme_constant_override("outline_size", 8)
	derecha.add_child(_quien)
	# Globo de cómic: la colita apunta a quien habla (Muffy a la izquierda, Michi a la derecha).
	# Con textos cortos el globo es más bajo que antes y la letra, más grande.
	_globo = Globo.new("", 20)
	_globo.custom_minimum_size = Vector2(620, 130)
	derecha.add_child(_globo)
	_imagenes = HBoxContainer.new()
	_imagenes.alignment = BoxContainer.ALIGNMENT_CENTER
	_imagenes.add_theme_constant_override("separation", 16)
	_imagenes.custom_minimum_size = Vector2(0, 130)
	derecha.add_child(_imagenes)

	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	derecha.add_child(botones)
	_boton(botones, tr("Saltar"), func(): get_tree().change_scene_to_file(ESCENA_MENU))
	var espacio := Control.new()
	espacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botones.add_child(espacio)
	_contador = Label.new()
	botones.add_child(_contador)
	_anterior = _boton(botones, tr("Anterior"), func(): _ir_a(_pagina - 1))
	_siguiente = _boton(botones, tr("Siguiente"), _avanzar)

	# Michi a la derecha, mirando hacia Muffy.
	_michi = Gato.new(7, load(HOJA_MICHI))
	_michi.flip_h = true
	_michi.size_flags_vertical = Control.SIZE_SHRINK_END
	fila.add_child(_michi)

	_ir_a(0)


func _hablante() -> Gato:
	return _michi if PAGINAS[_pagina].get("habla", "muffy") == "michi" else _muffy


func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(130, 46)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b


## Con el teclado también: flecha derecha para avanzar, flecha izquierda para volver.
func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_right"):
		_avanzar()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("ui_left"):
		_ir_a(_pagina - 1)
		get_viewport().set_input_as_handled()


func _avanzar() -> void:
	if _pagina == PAGINAS.size() - 1:
		get_tree().change_scene_to_file(ESCENA_COMBATE)
	else:
		_ir_a(_pagina + 1)


func _ir_a(indice: int) -> void:
	_pagina = clampi(indice, 0, PAGINAS.size() - 1)
	var p: Dictionary = PAGINAS[_pagina]
	_globo.texto = tr(p["texto"])
	_globo.cola = "derecha" if p.get("habla", "muffy") == "michi" else "izquierda"
	_quien.text = tr(NOMBRES[p.get("habla", "muffy")])
	_quien.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _globo.cola == "derecha" else HORIZONTAL_ALIGNMENT_LEFT
	_mostrar_ilustracion(p)
	_contador.text = "%d / %d" % [_pagina + 1, PAGINAS.size()]
	_anterior.disabled = _pagina == 0
	_siguiente.text = tr("¡A jugar!") if _pagina == PAGINAS.size() - 1 else tr("Siguiente")
	# Habla un rato y luego hace el gesto de la página (si tiene) o vuelve a reposo.
	var otro := _muffy if _hablante() == _michi else _michi
	otro.animar("idle")
	_hablante().animar("talk", SEGUNDOS_HABLANDO)
	Sonido.tocar("michi_voz" if _hablante() == _michi else "maullido_suave")
	if p.has("anim"):
		get_tree().create_timer(SEGUNDOS_HABLANDO).timeout.connect(_gesto.bind(_pagina, p["anim"]))


## Lo que acompaña al texto, armado con las mismas piezas que usa el juego.
func _mostrar_ilustracion(p: Dictionary) -> void:
	for hijo in _imagenes.get_children():
		_imagenes.remove_child(hijo)
		hijo.queue_free()
	for ruta in p.get("imagenes", []):
		_imagenes.add_child(Estilo.imagen(ruta, p.get("escala", 2)))
	for ruta in p.get("gatos", []):
		_imagenes.add_child(Gato.new(4, load(ruta)))
	if p.get("leyenda", false):
		var leyenda := Leyenda.new()
		leyenda.custom_minimum_size = Vector2(620, 0)
		leyenda.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_imagenes.add_child(leyenda)
	if p.get("blindaje", false):
		var diagrama := Ficha.Diagrama.new(124.0)
		diagrama.configurar({"frente": 4, "flanco": 2, "trasera": 1}, Vector2i.RIGHT, "flanco")
		diagrama.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_imagenes.add_child(diagrama)
		var nota := Label.new()
		nota.text = tr("Frente 4 · flanco 2 · trasera 1.\nEl anillo amarillo es el lado por donde le pegarías.")
		nota.add_theme_font_size_override("font_size", 17)
		nota.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_imagenes.add_child(nota)
	for datos in p.get("cartas", []):
		var c: Dictionary = _cartas[datos["id"]]
		var motivo := tr("Fuera de alcance: distancia %d, alcance %d-%d.") % [6, 1, 4] if datos.get("motivo", false) else ""
		var b := Button.new()
		Carta.vestir(b, c.get("tipo", ""), c["nombre"], int(c["coste"]), c["texto"], "", motivo, datos.get("botin", false))
		# El botín lleva "BOTÍN ·" antes del nombre: necesita más ancho.
		b.custom_minimum_size = Vector2(ANCHO_CARTA + (90 if datos.get("botin", false) else 0), Carta.ALTO)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE  # es un ejemplo para mirar, no se juega
		_imagenes.add_child(b)
	if p.has("energia"):
		var monedas := HBoxContainer.new()
		monedas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for i in int(p["energia"]):
			monedas.add_child(Carta.Moneda.new())
		_imagenes.add_child(monedas)
	if p.get("moral", false):
		_imagenes.add_child(BarrasMoral.new())


func _gesto(pagina: int, anim: String) -> void:
	if pagina == _pagina:  # solo si sigue en la misma página
		_hablante().animar(anim, 1.5)


# ---------------------------------------------------------------------------
## Tres barras de moral como las de la ficha: tranquilo, nervioso y pánico.
class BarrasMoral extends Control:
	const Estilo := preload("res://scripts/estilo.gd")

	func _init() -> void:
		custom_minimum_size = Vector2(460, 96)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var fuente := get_theme_default_font()
		var filas := [
			[5, Color("ffd166"), "5/5", tr("Tranquila")],
			[1, Color("ff9f43"), "1/5", tr("Nerviosa: pega 1 menos")],
			[0, Color("e84a5f"), tr("¡PÁNICO!"), tr("Pierde el turno")],
		]
		for i in filas.size():
			var f: Array = filas[i]
			var y := 6.0 + i * 32.0
			var r := Rect2(Vector2(0, y), Vector2(150, 14))
			draw_rect(r, Color(0, 0, 0, 0.55))
			draw_rect(Rect2(r.position, Vector2(r.size.x * f[0] / 5.0, r.size.y)), f[1])
			draw_rect(r, Estilo.TINTA, false, 2.0)
			draw_string(fuente, Vector2(r.end.x + 8, y + 13), f[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, f[1])
			draw_string(fuente, Vector2(r.end.x + 96, y + 13), f[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Estilo.PAPEL)
