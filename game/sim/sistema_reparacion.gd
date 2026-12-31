## Reparacion de edificios (tarea 9 del M1). Ver docs/BALANCE_MVP.md:
## "5 de vida por segundo por aldeano, cuesta 1 de madera cada 10 de vida
## reparada".
##
## Reutiliza, solo para la entidad edificio que se repara, dos campos que
## no tienen otro uso mientras se repara: cooldown como resto del
## acumulador de vida (igual patron que resto_movimiento), y
## carga_milesimas como contador de vida reparada acumulada para cobrar
## madera cada madera_cada_vida puntos. Un edificio no ataca ni carga
## recursos, asi que no hay conflicto con su uso normal.
class_name SistemaReparacion
extends RefCounted

static func avanzar(ent: Entidades, i: int, jugadores: Jugadores, cantidad_aldeanos: int, vida_por_segundo_por_aldeano: int, madera_cada_vida: int) -> void:
	if cantidad_aldeanos <= 0:
		return
	if ent.vida[i] >= ent.vida_maxima[i]:
		return

	ent.cooldown[i] += vida_por_segundo_por_aldeano * cantidad_aldeanos
	var vida_a_restaurar: int = ent.cooldown[i] / 15
	ent.cooldown[i] = ent.cooldown[i] % 15
	if vida_a_restaurar <= 0:
		return

	var espacio: int = ent.vida_maxima[i] - ent.vida[i]
	vida_a_restaurar = min(vida_a_restaurar, espacio)
	ent.vida[i] += vida_a_restaurar
	ent.carga_milesimas[i] += vida_a_restaurar

	var madera_a_cobrar: int = ent.carga_milesimas[i] / madera_cada_vida
	if madera_a_cobrar > 0:
		ent.carga_milesimas[i] = ent.carga_milesimas[i] % madera_cada_vida
		jugadores.gastar(ent.dueño[i], Jugadores.MADERA, madera_a_cobrar * 1000)
