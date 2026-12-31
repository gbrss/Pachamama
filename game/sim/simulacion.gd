## Bucle de ticks fijos de la simulacion. Ver docs/ESPECIFICACION_SIM.md.
## Sin nodos de Godot, sin Time: solo estado y avance por comandos.
##
## El modelo de entidades (tarea 6 del M1) todavia no existe, asi que el hash
## de estado de aqui cubre solo el punto 1 de "Que entra al hash y en que
## orden": version de simulacion, tick, estado del RNG y proximo id de
## entidad. Los puntos 2 a 7 (jugadores, huaca, entidades, proyectiles,
## nodos de recursos, version de obstaculos) se agregan cada uno en el mismo
## commit que crea el sistema correspondiente.
class_name Simulacion
extends RefCounted

const VERSION_SIM: int = 1
const TICKS_POR_HASH: int = 15

var tick: int = 0
var rng: RngXorshift64
var proximo_id_entidad: int = 1

func _init(semilla: int) -> void:
	rng = RngXorshift64.new(semilla)

## Aplica los comandos de un tick (ya sea vacio) y avanza un tick.
## Retorna el hash de estado si el tick resultante corresponde a uno de hash,
## o null si no.
func avanzar_tick(comandos: Array) -> Variant:
	tick += 1
	var ordenados: Array = comandos.duplicate()
	ordenados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["player"] != b["player"]:
			return a["player"] < b["player"]
		return a["seq"] < b["seq"]
	)
	for comando in ordenados:
		_aplicar(comando)
	if tick % TICKS_POR_HASH == 0:
		return _hash_estado()
	return null

func _aplicar(comando: Dictionary) -> void:
	if not Comandos.es_valido(comando):
		return
	# Placeholder deliberado: hasta que existan entidades y sistemas de
	# juego, el unico efecto observable de un comando valido es consumir un
	# valor del RNG, para poder probar aqui el bucle de ticks, la validacion
	# y el replay. Los sistemas reales de M1 reemplazan este cuerpo.
	rng.next()

func _hash_estado() -> int:
	var h: int = HashFnv1a.inicio()
	h = HashFnv1a.con_entero(h, VERSION_SIM)
	h = HashFnv1a.con_entero(h, tick)
	h = HashFnv1a.con_entero(h, rng.estado)
	h = HashFnv1a.con_entero(h, proximo_id_entidad)
	return h
