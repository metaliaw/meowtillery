extends RefCounted
## Pruebas de la moral: compañero caído, nervioso y salir del pánico.
## Las corre tests/test_combate.gd (que le pasa su función de comprobar).

const Combate := preload("res://scripts/combate.gd")
const PartidaScript := preload("res://scripts/partida.gd")

var _comprobar: Callable


func _init(comprobar: Callable) -> void:
	_comprobar = comprobar


func correr() -> void:
	_probar_companero_caido()
	_probar_nervioso()
	_probar_salir_del_panico()


func _ok(condicion: bool, descripcion: String) -> void:
	_comprobar.call(condicion, descripcion)


## Batalla italianos contra británicos, sin intenciones enemigas y con todos lejos.
func _batalla() -> Combate:
	var c := Combate.new()
	PartidaScript.iniciar_combate(c, "italiano", "britanico", 7)
	for e in c.enemigos:
		e["intencion"] = {}
	for i in c.enemigos.size():
		c.enemigos[i]["pos"] = Vector2i(9 + i, 0)
	for i in c.aliados.size():
		c.aliados[i]["pos"] = Vector2i(0, 2 + 2 * i)
	return c


func _probar_companero_caido() -> void:
	var c := _batalla()
	# Earl Grey (0) cae; Crumpet (1) está pegado a él, Lady Marmalade (2) no.
	c.enemigos[0]["pos"] = Vector2i(9, 4)
	c.enemigos[1]["pos"] = Vector2i(10, 4)
	c.enemigos[2]["pos"] = Vector2i(12, 0)
	c.golpear(c.enemigos[0], 999, 99, "trasera")
	_ok(not c.vivo(c.enemigos[0]), "caída: el golpe lo saca de combate")
	_ok(c.enemigos[1]["moral"] == c.enemigos[1]["moral_max"] - Combate.MORAL_POR_CAIDO_PEGADOS,
		"caída: el compañero pegado pierde 2 de moral")
	_ok(c.enemigos[2]["moral"] == c.enemigos[2]["moral_max"] - Combate.MORAL_POR_CAIDO,
		"caída: el resto del bando pierde 1 de moral")
	_ok(c.aliados.all(func(a): return a["moral"] == a["moral_max"]), "caída: el otro bando no se asusta")
	_ok(c.registro.any(func(l): return "se asustan" in l), "caída: queda en el registro")

	# También pasa con los propios.
	c = _batalla()
	c.golpear(c.aliados[0], 999, 99, "trasera")
	_ok(c.aliados[1]["moral"] == c.aliados[1]["moral_max"] - 1 and c.aliados[2]["moral"] == c.aliados[2]["moral_max"] - 1,
		"caída propia: los compañeros (no pegados) pierden 1")


func _probar_nervioso() -> void:
	var c := _batalla()
	var u: Dictionary = c.aliados[0]
	u["moral"] = Combate.MORAL_NERVIOSO + 1
	_ok(not c.nervioso(u), "nervioso: con 2 de moral todavía no")
	var sin_nervios := c.bonus_de_ataque(u, {}, c.enemigos[0])
	u["moral"] = Combate.MORAL_NERVIOSO
	_ok(c.nervioso(u), "nervioso: con 1 de moral sí")
	_ok(c.bonus_de_ataque(u, {}, c.enemigos[0]) == sin_nervios - 1, "nervioso: pega 1 menos")
	u["moral"] = 0
	_ok(not c.nervioso(u) and c.en_panico(u), "nervioso: con 0 ya no es nervioso, es pánico")
	# El enemigo nervioso también pega menos.
	var e: Dictionary = c.enemigos[0]
	var normal := c.bonus_de_ataque(e, {}, c.aliados[0])
	e["moral"] = 1
	_ok(c.bonus_de_ataque(e, {}, c.aliados[0]) == normal - 1, "nervioso: el enemigo también pega 1 menos")


func _probar_salir_del_panico() -> void:
	var c := _batalla()
	var u: Dictionary = c.aliados[0]
	u["moral"] = 0
	_ok(c.en_panico(u), "pánico propio: con 0 de moral")
	c.terminar_turno()
	_ok(u["moral"] == Combate.MORAL_RECUPERADA_EN_PANICO, "pánico propio: al cerrar el turno recupera 3")
	_ok(not c.en_panico(u), "pánico propio: el turno siguiente ya puede disparar")
	_ok(c.aliados[1]["moral"] == c.aliados[1]["moral_max"], "pánico propio: los que no estaban en pánico no cambian")
