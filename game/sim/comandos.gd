## Codigos de comando canonicos y su validacion generica. Ver docs/PROTOCOLO_RED.md
## y docs/ESPECIFICACION_SIM.md. La validacion que depende de entidades (existe,
## es del jugador, esta viva) se agrega en la tarea 6 del M1 cuando existan.
class_name Comandos
extends RefCounted

const MOVE: int = 1
const ATTACK_MOVE: int = 2
const ATTACK_TARGET: int = 3
const GATHER: int = 4
const BUILD: int = 5
const TRAIN: int = 6
const RESEARCH_AGE: int = 7
const CAST_POWER: int = 8
const SET_RALLY: int = 9
const STOP: int = 10
const SURRENDER: int = 11
const CANCEL_QUEUE: int = 12
const CANCEL_AGE: int = 13
const REPAIR: int = 14
const OFFER: int = 15

const TIPOS_VALIDOS: Array[int] = [
	MOVE, ATTACK_MOVE, ATTACK_TARGET, GATHER, BUILD, TRAIN, RESEARCH_AGE,
	CAST_POWER, SET_RALLY, STOP, SURRENDER, CANCEL_QUEUE, CANCEL_AGE, REPAIR, OFFER,
]

## Un comando es valido solo si su tipo es conocido y, si trae "units", estas
## van estrictamente ascendentes y sin duplicados. Un comando invalido se
## descarta completo: nunca se aplica parte de el.
static func es_valido(comando: Dictionary) -> bool:
	var tipo: int = comando.get("type", -1)
	if not TIPOS_VALIDOS.has(tipo):
		return false
	if comando.has("units"):
		var units = comando["units"]
		if not (units is Array):
			return false
		for i in range(1, units.size()):
			if units[i] <= units[i - 1]:
				return false
	return true
