## Recoleccion de recursos y andenes (tarea 9 del M1). Ver docs/GDD.md,
## docs/BALANCE_MVP.md y game/data/economia_mvp.json para las tasas.
##
## El viaje de vuelta a depositar se modela como un tiempo fijo en ticks
## (ticks_viaje), no como movimiento real sobre el mapa: la IA que calcule
## el camino real del aldeano al deposito mas cercano es tarea de M2. Esto
## aisla la aritmetica de la economia, que es lo que pide esta tarea.
class_name SistemaRecoleccion
extends RefCounted

const RECOLECTANDO: int = 1
const VOLVIENDO_A_DEPOSITAR: int = 2

## Un tick de un aldeano asignado a un nodo (ent.objetivo_id[i] = id del
## nodo, ent.tipo_carga[i] = codigo del recurso del nodo).
static func avanzar_nodo(ent: Entidades, i: int, nodos: NodosRecursos, jugadores: Jugadores, tasa_milli_s: int, capacidad_carga_milli: int, ticks_viaje: int) -> void:
	if ent.estado[i] == VOLVIENDO_A_DEPOSITAR:
		ent.cooldown[i] -= 1
		if ent.cooldown[i] <= 0:
			jugadores.depositar(ent.dueño[i], _tipo_jugador_de_nodo(ent.tipo_carga[i]), ent.carga_milesimas[i])
			ent.carga_milesimas[i] = 0
			ent.estado[i] = RECOLECTANDO
		return

	ent.estado[i] = RECOLECTANDO
	ent.resto_recoleccion[i] += tasa_milli_s
	var extraccion_posible: int = ent.resto_recoleccion[i] / 15
	ent.resto_recoleccion[i] = ent.resto_recoleccion[i] % 15
	if extraccion_posible <= 0:
		return

	var espacio_libre: int = capacidad_carga_milli - ent.carga_milesimas[i]
	var a_extraer: int = min(extraccion_posible, espacio_libre)
	if a_extraer <= 0:
		return

	var extraido: int = nodos.extraer(ent.objetivo_id[i], a_extraer)
	ent.carga_milesimas[i] += extraido

	if ent.carga_milesimas[i] >= capacidad_carga_milli or nodos.agotado(ent.objetivo_id[i]):
		ent.estado[i] = VOLVIENDO_A_DEPOSITAR
		ent.cooldown[i] = ticks_viaje

## Un aldeano en un anden deposita comida directo, sin viaje ni capacidad
## (docs/GDD.md: "fuente infinita de comida... sin viaje").
static func avanzar_anden(ent: Entidades, i: int, jugadores: Jugadores, tasa_milli_s: int) -> void:
	ent.resto_recoleccion[i] += tasa_milli_s
	var deposito: int = ent.resto_recoleccion[i] / 15
	ent.resto_recoleccion[i] = ent.resto_recoleccion[i] % 15
	if deposito > 0:
		jugadores.depositar(ent.dueño[i], Jugadores.COMIDA, deposito)

static func _tipo_jugador_de_nodo(codigo_nodo: int) -> int:
	match codigo_nodo:
		301:
			return Jugadores.COMIDA
		302:
			return Jugadores.MADERA
		303:
			return Jugadores.ORO
	return Jugadores.COMIDA
