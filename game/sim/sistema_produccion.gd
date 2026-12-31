## Produccion con colas de entrenamiento (tarea 10 del M1). Ver
## docs/BALANCE_MVP.md: "Cola de entrenamiento: maximo 5 por edificio. El
## costo y la poblacion se reservan al encolar. Cancelar lo no iniciado
## devuelve todo; cancelar lo que esta en curso devuelve la mitad,
## redondeando hacia abajo."
##
## No modela el costo en favor (paqo/amaru): el favor del jugador llega
## con la tarea 12 (ofrendas y ayni). Esas dos unidades quedan fuera del
## alcance de esta tarea.
##
## Las colas son un Dictionary externo id_edificio -> Array de items
## {"datos_unidad": Dictionary, "ticks_restantes": int, "ticks_totales": int,
## "costo_milli": Dictionary tipo_jugador->cantidad, "poblacion": int}, para
## no agregar mas arreglos paralelos a Entidades por algo que no es un campo
## por entidad sino una cola por edificio.
class_name SistemaProduccion
extends RefCounted

const MAXIMO_POR_COLA: int = 5

static func _tipo_jugador_de_nombre(nombre: String) -> int:
	match nombre:
		"comida":
			return Jugadores.COMIDA
		"madera":
			return Jugadores.MADERA
		"oro":
			return Jugadores.ORO
	return -1

## Intenta encolar una unidad. Si algo no se cumple (edad, cola llena, tope
## por tipo, poblacion o recursos) no cobra nada y retorna false.
static func encolar(colas: Dictionary, id_edificio: int, jugadores: Jugadores, jugador: int, datos_unidad: Dictionary, cantidad_viva_de_este_tipo: int) -> bool:
	if jugadores.edad[jugador] < int(datos_unidad.get("edad", 1)):
		return false

	var cola: Array = colas.get(id_edificio, [])
	if cola.size() >= MAXIMO_POR_COLA:
		return false

	if datos_unidad.has("maximo") and cantidad_viva_de_este_tipo >= int(datos_unidad["maximo"]):
		return false

	var poblacion_necesaria: int = int(datos_unidad.get("poblacion", 1))
	if jugadores.poblacion_usada[jugador] + poblacion_necesaria > jugadores.poblacion_maxima[jugador]:
		return false

	var costo: Dictionary = datos_unidad.get("costo", {})
	var costo_milli: Dictionary = {}
	for nombre_recurso in costo.keys():
		var tipo_recurso: int = _tipo_jugador_de_nombre(nombre_recurso)
		if tipo_recurso == -1:
			continue
		var monto_milli: int = int(costo[nombre_recurso]) * 1000
		if jugadores.saldo(jugador, tipo_recurso) < monto_milli:
			return false
		costo_milli[tipo_recurso] = monto_milli

	for tipo_recurso in costo_milli.keys():
		jugadores.gastar(jugador, tipo_recurso, costo_milli[tipo_recurso])
	jugadores.poblacion_usada[jugador] += poblacion_necesaria

	var ticks_totales: int = int(datos_unidad.get("tiempo_entrenamiento_ticks", 1))
	cola.append({
		"datos_unidad": datos_unidad,
		"ticks_restantes": ticks_totales,
		"ticks_totales": ticks_totales,
		"costo_milli": costo_milli,
		"poblacion": poblacion_necesaria,
	})
	colas[id_edificio] = cola
	return true

## Avanza un tick la primera unidad de la cola de un edificio. Si termina,
## crea la entidad en (x,y) y retorna su id; si no, retorna -1. Si la cola
## esta vacia tambien retorna -1.
static func avanzar(colas: Dictionary, id_edificio: int, ent: Entidades, jugador: int, x: int, y: int) -> int:
	var cola: Array = colas.get(id_edificio, [])
	if cola.is_empty():
		return -1

	var primero: Dictionary = cola[0]
	primero["ticks_restantes"] -= 1
	if primero["ticks_restantes"] > 0:
		cola[0] = primero
		colas[id_edificio] = cola
		return -1

	cola.remove_at(0)
	colas[id_edificio] = cola
	var datos_unidad: Dictionary = primero["datos_unidad"]
	return ent.crear(int(datos_unidad["codigo"]), jugador, x, y, int(datos_unidad["vida"]), int(datos_unidad["velocidad_cm_s"]), int(datos_unidad["radio_cm"]))

## Cancela el item en indice_en_cola (0 = el que se esta entrenando).
## Devuelve todo el costo si no habia empezado a descontar ticks; la mitad
## (redondeada hacia abajo) si ya estaba en curso.
static func cancelar(colas: Dictionary, id_edificio: int, indice_en_cola: int, jugadores: Jugadores, jugador: int) -> bool:
	var cola: Array = colas.get(id_edificio, [])
	if indice_en_cola < 0 or indice_en_cola >= cola.size():
		return false

	var item: Dictionary = cola[indice_en_cola]
	var en_curso: bool = item["ticks_restantes"] < item["ticks_totales"]

	for tipo_recurso in item["costo_milli"].keys():
		var monto: int = item["costo_milli"][tipo_recurso]
		var reembolso: int = monto / 2 if en_curso else monto
		jugadores.depositar(jugador, tipo_recurso, reembolso)

	jugadores.poblacion_usada[jugador] -= item["poblacion"]
	cola.remove_at(indice_en_cola)
	colas[id_edificio] = cola
	return true
