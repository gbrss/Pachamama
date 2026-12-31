## Ofrendas a la Huaca (tarea 12 del M1). Ver game/data/economia_mvp.json
## "ofrenda" y docs/BALANCE_MVP.md: ciclo de 10 segundos (150 ticks),
## consume 10 de comida por aldeano ofrendando, favor segun el orden de
## llegada ([2,2,1,1]), +2 de ayni por ciclo completado.
##
## El contador de ticks del ciclo es un entero que el llamador guarda por
## Huaca (no es un campo de Entidades: una Huaca sin ofrendantes no tiene
## ciclo corriendo).
class_name SistemaOfrenda
extends RefCounted

## Avanza un tick el ciclo de ofrenda de una Huaca con cantidad_ofrendantes
## aldeanos asignados. Retorna el contador actualizado y, si el ciclo se
## completo, si se pudo pagar y cuanto favor se gano (0 si no alcanzo la
## comida: el ciclo igual se reinicia, ver docs/BALANCE_MVP.md "sin
## penalizacion por recolectar": tampoco hay penalizacion por no poder
## pagar, simplemente no hay favor ese ciclo).
static func avanzar_ciclo(contador_ticks: int, cantidad_ofrendantes: int, jugadores: Jugadores, jugador: int, ciclo_ticks: int, costo_comida_por_aldeano: int, favor_por_aldeano: Array, ayni_por_ciclo: int, favor_maximo: int, ayni_maximo: int) -> Dictionary:
	if cantidad_ofrendantes <= 0:
		return {"contador_ticks": 0, "ciclo_completado": false, "pudo_pagar": false, "favor_ganado": 0}

	contador_ticks += 1
	if contador_ticks < ciclo_ticks:
		return {"contador_ticks": contador_ticks, "ciclo_completado": false, "pudo_pagar": false, "favor_ganado": 0}

	var costo_total_milli: int = costo_comida_por_aldeano * cantidad_ofrendantes * 1000
	var pudo_pagar: bool = jugadores.gastar(jugador, Jugadores.COMIDA, costo_total_milli)
	var favor_ganado: int = 0
	if pudo_pagar:
		for i in range(cantidad_ofrendantes):
			var indice: int = min(i, favor_por_aldeano.size() - 1)
			favor_ganado += int(favor_por_aldeano[indice])
		jugadores.agregar_favor(jugador, favor_ganado, favor_maximo)
		jugadores.agregar_ayni(jugador, ayni_por_ciclo, ayni_maximo)

	return {"contador_ticks": 0, "ciclo_completado": true, "pudo_pagar": pudo_pagar, "favor_ganado": favor_ganado}
