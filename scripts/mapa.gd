extends RefCounted
## Mapa en grilla: terreno, costes de movimiento y búsqueda de caminos.
## El terreno se define en data/mapa.json como filas de letras.

const DIRECCIONES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var ancho := 0
var alto := 0
var _filas: Array = []
var _tipos: Dictionary = {}


func cargar(def: Dictionary) -> void:
	_filas = (def["filas"] as Array).duplicate()  # una mina que explota cambia el terreno
	_tipos = def["terreno"]
	alto = _filas.size()
	ancho = (_filas[0] as String).length()


func dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < ancho and c.y < alto


func terreno(c: Vector2i) -> Dictionary:
	return _tipos[(_filas[c.y] as String)[c.x]]


## Coste de entrar en la celda; -1 = intransitable.
func coste(c: Vector2i) -> int:
	return int(terreno(c)["coste"])


func transitable(c: Vector2i) -> bool:
	return dentro(c) and coste(c) > 0


## ¿La casilla tapa la vista? Por defecto, las intransitables sí (rocas) y las demás no;
## el terreno puede decir otra cosa con "tapa_vista" (la duna tapa; el río no).
func tapa_vista(c: Vector2i) -> bool:
	return bool(terreno(c).get("tapa_vista", coste(c) <= 0))


## ¿Hay alguna casilla con esta propiedad (por ejemplo "mina")?
func tiene(propiedad: String) -> bool:
	for y in alto:
		for x in ancho:
			if terreno(Vector2i(x, y)).get(propiedad, false):
				return true
	return false


## Cambia el terreno de una casilla (letra de la tabla de terrenos).
func cambiar(c: Vector2i, letra: String) -> void:
	var fila: String = _filas[c.y]
	_filas[c.y] = fila.substr(0, c.x) + letra + fila.substr(c.x + 1)


## Blindaje extra que da el terreno a quien está en la celda.
func cobertura(c: Vector2i) -> int:
	return int(terreno(c).get("cobertura", 0))


static func distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## ¿Se ve `hasta` desde `desde`? Las rocas y las dunas (ver tapa_vista) tapan la vista si la
## línea entre los centros pasa por el medio; rozarles una esquina no cuenta.
## El bosque y las ruinas no tapan: dan cobertura. Por encima del río se ve.
func linea_de_vision(desde: Vector2i, hasta: Vector2i) -> bool:
	var pasos := maxi(distancia(desde, hasta) * 8, 1)
	for k in range(1, pasos):
		var p := Vector2(desde).lerp(Vector2(hasta), float(k) / pasos)
		var c := Vector2i(roundi(p.x), roundi(p.y))
		if c == desde or c == hasta or not dentro(c) or not tapa_vista(c):
			continue
		if absf(p.x - c.x) < 0.45 and absf(p.y - c.y) < 0.45:
			return false
	return true


## Dijkstra desde `origen` con un presupuesto de movimiento `mov`.
## `bloqueadas` son celdas que no se pueden atravesar (unidades rivales).
## `tope_coste` > 0 limita el coste de cada casilla (la manía "escaladora" usa 1).
## `rebaja` se resta al coste de cada casilla, sin bajar de 1 (la manía "torsion" usa 1).
## Devuelve {celda: [coste, celda_anterior]}, incluido el origen con coste 0.
func alcanzables(origen: Vector2i, mov: int, bloqueadas: Dictionary, tope_coste: int = 0, rebaja: int = 0) -> Dictionary:
	var mejor := {origen: [0, origen]}
	var frontera: Array[Vector2i] = [origen]
	while not frontera.is_empty():
		# Mapas chicos: buscar el mínimo a mano basta y evita una cola de prioridad.
		var k := 0
		for i in frontera.size():
			if mejor[frontera[i]][0] < mejor[frontera[k]][0]:
				k = i
		var actual: Vector2i = frontera.pop_at(k)
		for d in DIRECCIONES:
			var sig: Vector2i = actual + d
			if not transitable(sig) or bloqueadas.has(sig):
				continue
			var paso := coste(sig) if tope_coste <= 0 else mini(coste(sig), tope_coste)
			paso = maxi(paso - rebaja, 1)
			var c: int = mejor[actual][0] + paso
			if c > mov:
				continue
			if not mejor.has(sig) or c < mejor[sig][0]:
				mejor[sig] = [c, actual]
				frontera.append(sig)
	return mejor
