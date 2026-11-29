extends RefCounted
## Pruebas del batallón de la Mancomunidad (Sentinel, Ram y Bob Semple).
## Las corre tests/test_combate.gd (que le pasa su función de comprobar).

const Combate := preload("res://scripts/combate.gd")
const PartidaScript := preload("res://scripts/partida.gd")

var _comprobar: Callable


func _init(comprobar: Callable) -> void:
	_comprobar = comprobar


func correr() -> void:
	_probar_manias()
	_probar_cartas()
	_probar_como_rival()


func _ok(condicion: bool, descripcion: String) -> void:
	_comprobar.call(condicion, descripcion)


func _batalla(jugador: String, rival: String) -> Combate:
	var c := Combate.new()
	PartidaScript.iniciar_combate(c, jugador, rival, 7)
	for e in c.enemigos:
		e["intencion"] = {}
	return c


## Deja a los enemigos lejos, en la fila de arriba, para que no estorben.
func _apartar_enemigos(c: Combate) -> void:
	for i in c.enemigos.size():
		c.enemigos[i]["pos"] = Vector2i(9 + i, 0)


## Casco fundido, canguro e imponente.
func _probar_manias() -> void:
	var c := _batalla("mancomunidad", "britanico")
	_ok(c.aliados.map(func(u): return u["nombre"]) == ["Lamington", "Nanaimo", "Pavlova"], "batallón de la Mancomunidad")
	for u in c.aliados:
		for id in u["habilidades"]:
			_ok(c.cartas.has(id), "%s: existe su carta %s" % [u["nombre"], id])
	_apartar_enemigos(c)
	var lami: Dictionary = c.aliados[0]
	var nana: Dictionary = c.aliados[1]
	var pav: Dictionary = c.aliados[2]

	lami["pos"] = Vector2i(4, 4)
	lami["orientacion"] = Vector2i.RIGHT
	_ok(c.lado_de_impacto(lami, Vector2i(4, 1)) == "frente", "casco fundido: el flanco cuenta como frente")
	_ok(c.lado_de_impacto(lami, Vector2i(1, 4)) == "trasera", "casco fundido: la trasera sigue siendo trasera")
	nana["pos"] = Vector2i(2, 2)
	nana["orientacion"] = Vector2i.RIGHT
	_ok(c.lado_de_impacto(nana, Vector2i(2, 0)) == "flanco", "los demás sí tienen flanco")

	# Canguro: al cerrar el turno cubre al compañero pegado más dañado.
	nana["pos"] = Vector2i(3, 4)
	pav["pos"] = Vector2i(3, 5)
	lami["casco"] = lami["casco_max"] - 6
	pav["casco"] = pav["casco_max"] - 2
	c._cerrar_turno_de(c.aliados)
	_ok(lami["escudo"] == Combate.ESCUDO_CANGURO and pav["escudo"] == 0, "canguro: +2 escudo al pegado más dañado")
	lami["escudo"] = 0
	nana["pos"] = Vector2i(0, 6)
	c._cerrar_turno_de(c.aliados)
	_ok(lami["escudo"] == 0 and pav["escudo"] == 0, "canguro: sin nadie pegado, nada")

	# Imponente: se ve de lejos (-1 de cobertura) y asusta a los enemigos pegados.
	_ok(c.cobertura_de(pav) == c.mapa.cobertura(pav["pos"]) - 1, "imponente: 1 menos de cobertura")
	var e: Dictionary = c.enemigos[0]
	e["pos"] = pav["pos"] + Vector2i.RIGHT
	var lejos: Dictionary = c.enemigos[1]
	var moral_e: int = e["moral"]
	var moral_lejos: int = lejos["moral"]
	c._cerrar_turno_de(c.aliados)
	_ok(e["moral"] == moral_e - 1 and lejos["moral"] == moral_lejos, "imponente: el enemigo pegado pierde 1 de moral")


## Seis ametralladoras, Kangaroo, Arreglo de galpón, ¡Sin drama! y el 25 libras.
func _probar_cartas() -> void:
	var c := _batalla("mancomunidad", "britanico")
	_apartar_enemigos(c)
	var lami: Dictionary = c.aliados[0]
	var nana: Dictionary = c.aliados[1]
	var pav: Dictionary = c.aliados[2]
	var blanco: Dictionary = c.enemigos[0]
	c.dificultad["punteria"] = true
	c.forzar_tirada = 0.99  # cualquier disparo que pueda rozar, roza
	pav["pos"] = Vector2i(1, 6)
	pav["orientacion"] = Vector2i.RIGHT
	blanco["pos"] = Vector2i(4, 6)
	var moral_antes: int = blanco["moral"]
	var vida_antes: int = blanco["casco"]
	var previsto: Dictionary = c.prever_uso("seis_ametralladoras", 2, 0)[0]
	_ok(previsto["acierto"] == 1.0, "Seis ametralladoras: nunca roza")
	_ok(c.usar("seis_ametralladoras", 2, 0), "Seis ametralladoras")
	_ok(blanco["casco"] == vida_antes - previsto["al_casco"], "Seis ametralladoras: hace el daño previsto")
	_ok(blanco["moral"] <= moral_antes - 2, "Seis ametralladoras: -2 de moral al blanco")
	c.forzar_tirada = -1.0

	c.energia = 3
	lami["pos"] = Vector2i(2, 4)
	nana["pos"] = Vector2i(3, 4)
	pav["pos"] = Vector2i(0, 6)
	var mov_lami: int = lami["mov_restante"]
	var mov_pav: int = pav["mov_restante"]
	_ok(c.usar("kangaroo", 1, 0), "Kangaroo")
	_ok(lami["mov_restante"] == mov_lami + 2 and pav["mov_restante"] == mov_pav, "Kangaroo: +2 mov al pegado, no al lejano")

	c.energia = 3
	pav["casco"] = pav["casco_max"] - 7
	_ok(c.usar("galpon", 2, 0) and pav["casco"] == pav["casco_max"] - 2, "Arreglo de galpón: +5 vida")

	c.energia = 3
	lami["moral"] = 2
	var escudo_nana: int = nana["escudo"]
	_ok(c.usar("sin_drama", 0, 0) and lami["moral"] == 4 and lami["escudo"] == 2 and nana["escudo"] == escudo_nana,
		"¡Sin drama!: +2 moral y +2 escudo solo a este")

	c.energia = 3
	lami["pos"] = Vector2i(1, 6)
	lami["orientacion"] = Vector2i.RIGHT
	blanco["pos"] = Vector2i(4, 6)
	var vecino: Dictionary = c.enemigos[1]
	vecino["pos"] = Vector2i(4, 5)
	var vida_vecino: int = vecino["casco"]
	_ok(c.usar("disparo_25lb", 0, 0) and vecino["casco"] < vida_vecino, "25 libras: salpica a los pegados")


## Como rival: la Pavlova enemiga baja la moral con sus ametralladoras.
func _probar_como_rival() -> void:
	var c := _batalla("britanico", "mancomunidad")
	_ok(c.enemigos.map(func(u): return u["nombre"]) == ["Lamington", "Nanaimo", "Pavlova"], "la Mancomunidad como rival")
	_ok(PartidaScript.batallones()["mancomunidad"]["apoyo_aereo"] == "aereo_boomerang" and c.cartas.has("aereo_boomerang"),
		"su avión es el Boomerang")
	var pav: Dictionary = c.enemigos[2]
	var a: Dictionary = c.aliados[0]
	for i in c.aliados.size():
		c.aliados[i]["pos"] = Vector2i(i, 0)
	a["pos"] = Vector2i(3, 6)
	pav["pos"] = Vector2i(5, 6)
	pav["orientacion"] = Vector2i.LEFT
	var moral_antes: int = a["moral"]
	var vida_antes: int = a["casco"]
	c._atacar_como_enemigo(pav, pav["acciones"][0])
	_ok(a["casco"] < vida_antes and a["moral"] <= moral_antes - 1, "Pavlova enemiga: daño y -1 de moral")
