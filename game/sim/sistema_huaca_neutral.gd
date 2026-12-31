## Huaca neutral central (tarea 12 del M1). Ver game/data/
## economia_mvp.json "huaca_neutral" y docs/MAPA_VALLE_ANDINO.md: captura
## por presencia dentro de su radio, progreso con signo entre -100 (dueño
## jugador 1) y +100 (dueño jugador 0), hasta 3 unidades por bando cuentan
## para empujar. Mientras tiene dueño, da favor y ayni cada cierto numero
## de ticks a quien la controla.
class_name SistemaHuacaNeutral
extends RefCounted

const SIN_DUEÑO: int = -1

static func dueño_de(progreso: int, progreso_maximo: int) -> int:
	if progreso >= progreso_maximo:
		return 0
	if progreso <= -progreso_maximo:
		return 1
	return SIN_DUEÑO

## Avanza un tick el progreso de captura. cantidad_jugador0/1 son cuantas
## unidades de cada jugador estan dentro del radio de captura.
static func avanzar_captura(progreso: int, resto: int, cantidad_jugador0: int, cantidad_jugador1: int, unidades_que_cuentan_max: int, progreso_por_segundo_por_unidad: int, progreso_maximo: int) -> Dictionary:
	var efectivos0: int = min(cantidad_jugador0, unidades_que_cuentan_max)
	var efectivos1: int = min(cantidad_jugador1, unidades_que_cuentan_max)
	var neto: int = efectivos0 - efectivos1
	if neto == 0:
		return {"progreso": progreso, "resto": resto}

	resto += absi(neto) * progreso_por_segundo_por_unidad
	var paso: int = resto / 15
	resto = resto % 15
	var delta: int = paso if neto > 0 else -paso
	progreso = clampi(progreso + delta, -progreso_maximo, progreso_maximo)
	return {"progreso": progreso, "resto": resto}

## Avanza un tick el tributo de favor y ayni a quien controla la huaca.
static func avanzar_tributo(contador_favor: int, contador_ayni: int, dueño: int, jugadores: Jugadores, favor_cada_ticks: int, favor_por_ciclo: int, ayni_cada_ticks: int, ayni_por_ciclo: int, favor_maximo: int, ayni_maximo: int) -> Dictionary:
	contador_favor += 1
	if contador_favor >= favor_cada_ticks:
		contador_favor = 0
		if dueño != SIN_DUEÑO:
			jugadores.agregar_favor(dueño, favor_por_ciclo, favor_maximo)

	contador_ayni += 1
	if contador_ayni >= ayni_cada_ticks:
		contador_ayni = 0
		if dueño != SIN_DUEÑO:
			jugadores.agregar_ayni(dueño, ayni_por_ciclo, ayni_maximo)

	return {"contador_favor": contador_favor, "contador_ayni": contador_ayni}
