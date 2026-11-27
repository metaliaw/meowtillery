extends RefCounted
## Pruebas de los batallones finlandés y sueco y del evento del Chaffee perdido.
## Las corre tests/test_combate.gd (que le pasa su función de comprobar).

const Combate := preload("res://scripts/combate.gd")
const PartidaScript := preload("res://scripts/partida.gd")

var _comprobar: Callable


func _init(comprobar: Callable) -> void:
	_comprobar = comprobar


func correr() -> void:
	_probar_finlandeses()
	_probar_suecos()
	_probar_chaffee()


func _ok(condicion: bool, descripcion: String) -> void:
	_comprobar.call(condicion, descripcion)


func _batalla(jugador: String, rival: String) -> Combate:
	var c := Combate.new()
	PartidaScript.iniciar_combate(c, jugador, rival, 7)
	return c


func _enemigos_quietos(c: Combate) -> void:
	for e in c.enemigos:
		e["intencion"] = {}


func _cartas_existen(c: Combate) -> void:
	for u in c.aliados:
		for id in u["habilidades"]:
			_ok(c.cartas.has(id), "%s: existe su carta %s" % [u["nombre"], id])


## Retroceso, bajito, sisu, Motti, Talvisota y Sauna.
func _probar_finlandeses() -> void:
	var c := _batalla("finlandes", "britanico")
	_ok(c.aliados.map(func(u): return u["nombre"]) == ["Pulla", "Salmiakki", "Karhu"], "batallón finlandés")
	_cartas_existen(c)
	_enemigos_quietos(c)
	var pulla: Dictionary = c.aliados[0]
	var salmi: Dictionary = c.aliados[1]
	var karhu: Dictionary = c.aliados[2]
	var blanco: Dictionary = c.enemigos[0]
	for i in c.enemigos.size():
		c.enemigos[i]["pos"] = Vector2i(9 + i, 0)
	karhu["pos"] = Vector2i(0, 0)
	pulla["pos"] = Vector2i(1, 6)
	salmi["pos"] = Vector2i(2, 4)
	blanco["pos"] = Vector2i(4, 6)
	blanco["orientacion"] = Vector2i.LEFT
	_ok(c.usar("obus_114", 0, 0), "Pulla dispara el obús de 114")
	_ok(pulla["mov_restante"] == 0, "retroceso: después de disparar ya no se mueve")

	_ok(c.cobertura_de(salmi) == 1, "bajito: quieto en el llano, +1 de cobertura")
	salmi["se_movio"] = true
	_ok(c.cobertura_de(salmi) == 0, "bajito: si se movió, no")
	salmi["se_movio"] = false
	salmi["pos"] = Vector2i(2, 6)
	salmi["orientacion"] = Vector2i.RIGHT
	pulla["pos"] = Vector2i(4, 4)  # a 2 del blanco: lo tiene rodeado
	_ok(c.prever_uso("motti", 1, 0)[0]["bonus"] == 4, "Motti: +4 si otro tanque tuyo está a 2 del blanco")
	pulla["pos"] = Vector2i(0, 2)
	_ok(c.prever_uso("motti", 1, 0)[0]["bonus"] == 0, "Motti: sin nadie cerca del blanco, no")

	_ok(Combate.calcular_impacto(karhu, 12, 0, "trasera")["moral_perdida"] == 1, "Karhu sano pierde moral con un golpe fuerte")
	karhu["casco"] = 9
	_ok(Combate.con_sisu(karhu), "sisu: con un tercio de la vida o menos")
	_ok(Combate.calcular_impacto(karhu, 7, 0, "trasera")["moral_perdida"] == 0, "sisu: no pierde moral")
	_ok(c.bonus_de_ataque(karhu, c.cartas["disparo_76"], blanco) == 1, "sisu: pega +1")
	karhu["casco"] = 10
	_ok(not Combate.con_sisu(karhu), "con más de un tercio, todavía no")
	c.registro.clear()
	c.golpear(karhu, 2, 0, "frente")
	_ok(Combate.con_sisu(karhu) and c.registro.any(func(t): return "sisu" in t), "el golpe que lo deja así lo anuncia")

	c.energia = 3
	karhu["moral"] = 3
	salmi["casco"] = salmi["casco_max"] - 5
	karhu["pos"] = Vector2i(1, 6)
	salmi["pos"] = Vector2i(2, 6)
	var vida_salmi: int = salmi["casco"]
	_ok(c.usar("sauna", 2, 0), "Sauna")
	_ok(salmi["casco"] == vida_salmi + 3 and karhu["moral"] == 4 and karhu["mov_restante"] == 0,
		"Sauna: +3 vida al pegado, +1 moral y no se mueve más")
	c.energia = 3
	_ok(c.usar("talvisota", 0, 0) and c.aliados.all(func(u): return u["escudo"] >= 3),
		"Talvisota: +3 escudo a todo el pelotón")


## Neutral, barras de torsión, artillero, Fika, Primo Victoria y el león del norte.
func _probar_suecos() -> void:
	var c := _batalla("sueco", "britanico")
	_ok(c.aliados.map(func(u): return u["nombre"]) == ["Kanelbulle", "Köttbulle", "Lussekatt"], "batallón sueco")
	_cartas_existen(c)
	_enemigos_quietos(c)
	var kanel: Dictionary = c.aliados[0]
	var kott: Dictionary = c.aliados[1]
	var lusse: Dictionary = c.aliados[2]
	var blanco: Dictionary = c.enemigos[0]
	for i in c.enemigos.size():
		c.enemigos[i]["pos"] = Vector2i(9 + i, 0)

	_ok(Combate.calcular_impacto(kanel, 10, 0, "trasera")["al_casco"] == 5, "neutral: el primer golpe hace la mitad (9 -> 5)")
	c.golpear(kanel, 10, 0, "trasera")
	_ok(kanel["casco"] == kanel["casco_max"] - 5, "neutral: le entran 5")
	c.golpear(kanel, 10, 0, "trasera")
	_ok(kanel["casco"] == kanel["casco_max"] - 14, "neutral: el segundo golpe entra entero")

	# Barras de torsión: el bosque (1,1) le cuesta 1 a Köttbulle; a Kanelbulle, 2.
	kott["pos"] = Vector2i(0, 1)
	_ok(c.casillas_de_movimiento(kott, 1).has(Vector2i(1, 1)), "barras de torsión: entra al bosque con 1")
	kott["pos"] = Vector2i(3, 0)
	kanel["pos"] = Vector2i(0, 1)
	_ok(not c.casillas_de_movimiento(kanel, 1).has(Vector2i(1, 1)), "los demás no")

	lusse["pos"] = Vector2i(0, 6)
	lusse["orientacion"] = Vector2i.RIGHT
	blanco["pos"] = Vector2i(5, 6)
	_ok(c.alcance_de(c.cartas["obus_105"], lusse) == [2, 5], "artillero: quieto, el obús llega a 5")
	_ok(c.motivo_uso("obus_105", 2, 0) == "", "y puede disparar a 5")
	lusse["se_movio"] = true
	_ok(c.alcance_de(c.cartas["obus_105"], lusse) == [2, 4], "artillero: si se movió, a 4")
	_ok(c.motivo_uso("obus_105", 2, 0).begins_with("Fuera de alcance"), "y a 5 ya no llega")
	lusse["se_movio"] = false

	c.energia = 1
	kott["moral"] = 3
	_ok(c.usar("fika", 0, 0) and c.energia == 2 and kott["moral"] == 4 and kanel["mov_restante"] == 0,
		"Fika: +1 energía, +1 moral a todos, y se sienta")
	c.energia = 3
	kott["pos"] = Vector2i(2, 6)
	kott["orientacion"] = Vector2i.RIGHT
	blanco["pos"] = Vector2i(4, 6)
	_ok(c.usar("primo_victoria", 1, 0), "Primo Victoria")
	_enemigos_quietos(c)
	c.terminar_turno()
	_ok(c.motivo_uso("primo_victoria", 1, 0) == "Solo se puede usar una vez por batalla.", "Primo Victoria: una vez por batalla")
	c.energia = 3
	var mov_antes: int = kott["mov_restante"]
	_ok(c.usar("leon_del_norte", 2, 0) and kott["mov_restante"] == mov_antes + 1, "el león del norte: +1 mov a todos")


## Llega en el turno 5 y se une al bando con menos tanques (al tuyo si hay empate o en Recluta).
func _probar_chaffee() -> void:
	var c := _batalla("britanico", "sovietico")
	_ok(c.chaffee.get("nombre", "") == "Bagel", "las batallas traen el Chaffee perdido")
	for id in c.chaffee["habilidades"]:
		_ok(c.cartas.has(id), "Bagel: existe su carta %s" % id)
	var ganadas: Array = []
	c.hazana.connect(func(id): ganadas.append(id))
	var acciones: Array = []
	c.accion.connect(func(a): acciones.append(a))
	c.aliados[0]["casco"] = 0  # vas perdiendo: 2 contra 3
	_enemigos_quietos(c)
	c.turno = c.TURNO_CHAFFEE - 1
	c.terminar_turno()
	_ok(c.turno == c.TURNO_CHAFFEE and c.chaffee_bando == "aliado", "turno 5: el Chaffee se une a ti, que vas perdiendo")
	var bagel: Dictionary = c.aliados[-1]
	_ok(c.aliados.size() == 4 and bagel["nombre"] == "Bagel" and bagel["clave"] == "a3", "llega Bagel en su M24 Chaffee")
	_ok(acciones.any(func(a): return a["tipo"] == "cartel" and a["clave"] == "a3"), "con su cartel en el tablero")
	_ok(c.cartas_de(3).has("disparo_75"), "y se maneja como un tanque tuyo")
	_enemigos_quietos(c)
	c.terminar_turno()
	_ok(c.aliados.size() == 4, "llega una sola vez")
	for e in c.enemigos:
		e["casco"] = 0
	c._comprobar_fin()
	_ok("chaffee_amigo" in ganadas, "trofeo: ganar con el Chaffee de tu lado")

	var r := _batalla("britanico", "sovietico")
	r.enemigos[0]["casco"] = 0  # el rival va perdiendo
	_enemigos_quietos(r)
	r.turno = r.TURNO_CHAFFEE - 1
	r.terminar_turno()
	_ok(r.chaffee_bando == "enemigo" and r.enemigos.size() == 4 and r.enemigos[-1]["clave"] == "e3",
		"si el rival va perdiendo, se une al rival")
	_ok(not r.enemigos[-1]["intencion"].is_empty(), "y anuncia lo que va a hacer")

	var empate := _batalla("britanico", "sovietico")
	_enemigos_quietos(empate)
	empate.turno = empate.TURNO_CHAFFEE - 1
	empate.terminar_turno()
	_ok(empate.chaffee_bando == "aliado", "con empate, se une a ti")

	var recluta := Combate.new()
	PartidaScript.iniciar_combate(recluta, "britanico", "sovietico", 7, false, "recluta")
	recluta.enemigos[0]["casco"] = 0
	_enemigos_quietos(recluta)
	recluta.turno = recluta.TURNO_CHAFFEE - 1
	recluta.terminar_turno()
	_ok(recluta.chaffee_bando == "aliado", "en Recluta siempre se une a ti")

	var sin := Combate.new()
	PartidaScript.iniciar_combate(sin, "britanico", "sovietico", 7, false, "", PartidaScript.MAPA_LIBRE, {}, false)
	_enemigos_quietos(sin)
	sin.turno = sin.TURNO_CHAFFEE - 1
	sin.terminar_turno()
	_ok(sin.chaffee_bando == "" and sin.aliados.size() == 3, "sin el evento, no llega nadie")
