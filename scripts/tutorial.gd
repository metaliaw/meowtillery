extends Control
## Tutorial: Muffy y la teniente Michi explican el juego en unas pocas páginas,
## con imágenes del propio juego. Cada página dice quién habla ("habla"; Muffy por defecto).

const Estilo := preload("res://scripts/estilo.gd")
const Gato := preload("res://scripts/gato_animado.gd")
const Globo := preload("res://scripts/globo.gd")

const ESCENA_COMBATE := "res://scenes/eleccion.tscn"  # primero se elige batallón
const ESCENA_MENU := "res://scenes/menu.tscn"
const HOJA_MICHI := "res://assets/gatos/michi.png"
const NOMBRES := {"muffy": "Muffy, instructora", "michi": "Teniente Michi"}
## Cuánto rato mueve la boca quien habla al cambiar de página.
const SEGUNDOS_HABLANDO := 1.6

const PAGINAS := [
	{
		"texto": "¡Hola! Soy Muffy y hoy soy tu instructora. Las tripulaciones son gatos y los tanques son de verdad. Primero eliges batallón: británicos, que no pelean sin té; soviéticos, que atacan todos juntos; estadounidenses, que reparan todo; italianos, que esperan camuflados y emboscan; finlandeses, que rodean al enemigo y no se rinden; suecos, que son neutrales... hasta que se enojan; o la Mancomunidad, que se cuidan entre ellos y traen un tractor lleno de ametralladoras. Son peleas de 3 contra 3.",
		"imagenes": ["res://assets/centurion.png", "res://assets/churchill.png", "res://assets/is2.png", "res://assets/t34_85.png"],
		"escala": 2,
	},
	{
		"texto": "Cada gato tiene una manía. Earl Grey recupera moral si se queda quieto tomando té; Boris tiene un cañón enorme pero recarga lento. Mira la ficha de cada tanque para conocer la suya. Y cada gato trae sus propias cartas.",
		"gatos": ["res://assets/gatos/earl_grey.png", "res://assets/gatos/marmalade.png", "res://assets/gatos/boris.png", "res://assets/gatos/pelmeni.png"],
		"anim": "happy",
	},
	{
		"texto": "El campo de batalla es una mesa de cartas. El llano cuesta 1 de movimiento. El bosque y las ruinas cuestan 2, pero te cubren: +1 y +2 de blindaje. Las cartas boca abajo son rocas: por ahí no se pasa y no se ve, así que tampoco se dispara a través de ellas (la artillería sí, porque cae desde arriba). En el desierto las dunas también tapan la vista y las minas (⚠) explotan con un 1 o un 2 en el dado; el río no se cruza, salvo por el puente o el vado.",
		"imagenes": ["res://assets/terreno/llano_0.png", "res://assets/terreno/bosque_0.png",
			"res://assets/terreno/ruinas_0.png", "res://assets/terreno/roca_0.png"],
		"escala": 2,
	},
	{
		"texto": "Haz clic en uno de tus tanques para elegirlo. Las casillas azules muestran hasta dónde llega. Haz clic en una para moverte; puedes repartir el movimiento en varios pasos.",
	},
	{
		"texto": "¡Ojo con la flecha amarilla! Cada tanque mira hacia donde dio su último paso. El frente es lo más blindado; el flanco y la trasera, mucho menos. Rodea a los enemigos y dales por el costado.",
		"anim": "alert",
	},
	{
		"texto": "Y ella es la teniente Michi, que explica las cartas. A veces aparece en batalla de inspección sorpresa y da órdenes: obedécela. Y un consejo: no intentes hacerle cariño.",
		"anim": "alert",
	},
	{
		"habla": "michi",
		"texto": "Escucha bien, recluta, que no lo voy a repetir. Cada gato tiene sus propias cartas: elige un tanque y abajo verás las suyas, con la cara de su gato. Todos comparten 3 de energía por turno; cada carta se usa una vez por turno y algunas necesitan recargar. Elige el blanco con clic en un enemigo y pasa el mouse sobre una carta para ver el daño. ¿Entendido? Bien.",
	},
	{
		"habla": "michi",
		"texto": "El enemigo avisa lo que va a hacer. No es amabilidad, es pura torpeza. Elígelo y verás en rojo hasta dónde pega. Y apunta bien: si le disparas a uno que no tienes enfrente, pierdes 2 de daño. Usa Encarar primero, que además le da tu frente blindado. Y no me hagas pasar vergüenza.",
		"anim": "angry",
	},
	{
		"habla": "michi",
		"texto": "La moral. Cada tanque tiene 5. Baja si te pegan fuerte o si cae un compañero (más si estaba pegado). Con 1 la tripulación está nerviosa y pega 1 menos; con 0 entra en pánico y pierde el turno, aunque después se calma. La Hora del té de Earl Grey la levanta. Yo no necesito té: yo nací con la moral alta.",
		"anim": "angry",
	},
	{
		"texto": "Cuando no te quede nada por hacer, pulsa Terminar turno. ¡Derrota a todos los enemigos para ganar! Cada tanque que derribes te deja elegir una de sus cartas de botín, y lo que no uses se guarda en tu Arsenal. En Veterano y As puedes pedir un avión una vez por batalla; en As el enemigo también: si ves una mira roja, ¡sal de esa casilla! En el turno 3 se tira el dado del frente: puede llover, haber niebla o llegar pescado para todos. En el turno 5 aparece un Chaffee perdido con el mapa al revés y se une al bando que va perdiendo. Y tranquilo: si un tanque cae, su gato siempre salta y escapa a salvo. ¿Lista la tripulación?",
		"anim": "happy",
	},
]

var _pagina := 0
var _muffy: Gato
var _michi: Gato
var _quien: Label
var _globo: Globo
var _imagenes: HBoxContainer
var _contador: Label
var _anterior: Button
var _siguiente: Button


func _ready() -> void:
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
	_globo = Globo.new("", 19)
	_globo.custom_minimum_size = Vector2(620, 170)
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
	for hijo in _imagenes.get_children():
		_imagenes.remove_child(hijo)
		hijo.queue_free()
	for ruta in p.get("imagenes", []):
		_imagenes.add_child(Estilo.imagen(ruta, p.get("escala", 2)))
	for ruta in p.get("gatos", []):
		_imagenes.add_child(Gato.new(4, load(ruta)))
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


func _gesto(pagina: int, anim: String) -> void:
	if pagina == _pagina:  # solo si sigue en la misma página
		_hablante().animar(anim, 1.5)
