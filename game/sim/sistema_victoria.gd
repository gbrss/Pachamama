## Condicion de victoria y rendicion (tarea 14 del M1, ultima del MVP de
## dos jugadores: docs/GDD.md). Un jugador pierde si su Centro del Ayllu
## (codigo 101) ya no existe.
class_name SistemaVictoria
extends RefCounted

const CODIGO_CENTRO_AYLLU: int = 101

## -1: sigue la partida. -2: empate (los dos Centros caen el mismo tick).
## >= 0: id del jugador ganador.
const SIGUE: int = -1
const EMPATE: int = -2

static func centro_ayllu_vivo(ent: Entidades, jugador: int) -> bool:
	for i in range(ent.id.size()):
		if ent.dueño[i] == jugador and ent.tipo[i] == CODIGO_CENTRO_AYLLU:
			return true
	return false

## Solo vale para las partidas de dos jugadores del MVP (docs/CLAUDE.md:
## "fuera de alcance hasta terminar M4" partidas de mas de 2 jugadores).
static func verificar_fin_de_partida(ent: Entidades) -> int:
	var vivo0: bool = centro_ayllu_vivo(ent, 0)
	var vivo1: bool = centro_ayllu_vivo(ent, 1)
	if vivo0 and vivo1:
		return SIGUE
	if not vivo0 and not vivo1:
		return EMPATE
	return 1 if not vivo0 else 0

## El jugador que se rinde pierde; el otro gana.
static func procesar_rendicion(jugador_que_se_rinde: int) -> int:
	return 1 - jugador_que_se_rinde
