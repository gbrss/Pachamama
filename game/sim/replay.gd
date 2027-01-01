## Replay en memoria: graba los comandos de cada tick, incluyendo ticks
## vacios, y permite reproducirlos en una Simulacion nueva. Tambien sabe
## serializar el encabezado completo del replay en disco que especifica
## docs/ESPECIFICACION_SIM.md (magia, version de simulacion, hash de datos,
## id de mapa, semilla, jugadores con panteon y dios mayor), para la tarea
## 24 del M3 (desync: guardar el replay para depurar). Quien escribe esos
## bytes a un archivo es game/red/ (ver CoordinadorLockstep), no esta
## clase: aca solo se arman los bytes, sin tocar el disco.
class_name Replay
extends RefCounted

const MAGIA: String = "PACHAMAMA_REPLAY"

var semilla: int
var comandos_por_tick: Array = []

func _init(semilla_: int) -> void:
	semilla = semilla_

## Graba los comandos de un tick. Llamar una vez por tick, en orden, incluso
## si la lista viene vacia.
func grabar_tick(comandos: Array) -> void:
	comandos_por_tick.append(comandos.duplicate(true))

## Reproduce todo el replay en una Simulacion nueva con la misma semilla y
## retorna los hashes de estado calculados cada Simulacion.TICKS_POR_HASH
## ticks, en orden.
func reproducir() -> Array[int]:
	var sim := Simulacion.new(semilla)
	var hashes: Array[int] = []
	for comandos in comandos_por_tick:
		var h = sim.avanzar_tick(comandos)
		if h != null:
			hashes.append(h)
	return hashes

## Arma los bytes completos del replay en disco: el encabezado de
## docs/ESPECIFICACION_SIM.md mas los comandos grabados hasta ahora. No
## toca el disco: quien llama decide donde guardarlos.
func serializar(version_sim: int, hash_datos: int, mapa_id: String, jugadores: Array) -> PackedByteArray:
	return var_to_bytes({
		"magia": MAGIA,
		"version_sim": version_sim,
		"hash_datos": hash_datos,
		"mapa_id": mapa_id,
		"semilla": semilla,
		"jugadores": jugadores,
		"comandos_por_tick": comandos_por_tick,
	})

## Decodifica los bytes de serializar(). Retorna {} si no son un replay
## valido (por ejemplo si la magia no coincide o el archivo esta corrupto).
static func deserializar(bytes: PackedByteArray) -> Dictionary:
	var datos: Variant = bytes_to_var(bytes)
	if not (datos is Dictionary) or str(datos.get("magia", "")) != MAGIA:
		return {}
	return datos
