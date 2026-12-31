## Replay en memoria: graba los comandos de cada tick, incluyendo ticks
## vacios, y permite reproducirlos en una Simulacion nueva. Ver
## docs/ESPECIFICACION_SIM.md: el encabezado completo del replay en disco
## (magia, version, hash de datos, mapa, jugadores) se agrega cuando exista
## lobby; aqui solo esta la parte que ya se puede probar: semilla y comandos.
class_name Replay
extends RefCounted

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
