## Lockstep con input delay de 3 ticks (tareas 21 y 22 del M3). Ver
## docs/PROTOCOLO_RED.md: cada jugador manda sus comandos para
## tick_actual + RETRASO_TICKS y nunca avanza la simulacion hasta tener los
## comandos de TODOS los jugadores para el tick siguiente (aunque vengan
## vacios). Solo emite comandos a GestorPartida y lee su estado: nunca
## escribe en la simulacion directamente (regla de oro 5).
##
## No sabe nada de ENet ni de TCP: recibe un "transporte" ya conectado (un
## TransporteEnetLocal para la tarea 21, o un TransporteRelay para la tarea
## 22) que expone poll(), hay_paquete(), leer_paquete(), enviar(bytes) y
## esta_conectado(). Asi el mismo lockstep sirve para red local y para
## relay: el formato de los mensajes es el mismo en los dos casos
## (docs/PROTOCOLO_RED.md: "Fases: primero red local... despues relay...
## El formato de comandos es el mismo en ambas").
class_name CoordinadorLockstep
extends RefCounted

const RETRASO_TICKS: int = 3

## tick:int, hash_local:int, hash_remoto:int
signal desincronizado(tick: int, hash_local: int, hash_remoto: int)

var gestor: GestorPartida
var cantidad_jugadores: int
var jugador_local: int
var transporte: Variant
var tick_actual: int = 0
var ganador_final: int = SistemaVictoria.SIGUE

var _comandos_por_tick: Dictionary = {} # tick:int -> {jugador:int -> Array}
var _hashes_locales: Dictionary = {} # tick:int -> hash:int
var _hashes_remotos: Dictionary = {} # tick:int -> hash:int
var _proximo_tick_a_encolar: int = 1

func _init(gestor_: GestorPartida, cantidad_jugadores_: int, jugador_local_: int, transporte_: Variant) -> void:
	gestor = gestor_
	cantidad_jugadores = cantidad_jugadores_
	jugador_local = jugador_local_
	transporte = transporte_

func actualizar(fn_decidir: Callable) -> void:
	transporte.poll()
	while transporte.hay_paquete():
		var mensaje: Variant = bytes_to_var(transporte.leer_paquete())
		if mensaje is Dictionary:
			_procesar_mensaje(mensaje)

	while _proximo_tick_a_encolar <= tick_actual + RETRASO_TICKS:
		var comandos: Array = fn_decidir.call(_proximo_tick_a_encolar)
		_guardar_comandos(_proximo_tick_a_encolar, jugador_local, comandos)
		_enviar({"tipo": "comandos", "tick": _proximo_tick_a_encolar, "jugador": jugador_local, "comandos": comandos})
		_proximo_tick_a_encolar += 1

	while _listo_para_avanzar():
		_avanzar_un_tick()

func ultimo_hash() -> int:
	if _hashes_locales.is_empty():
		return 0
	var ticks: Array = _hashes_locales.keys()
	ticks.sort()
	return _hashes_locales[ticks[-1]]

func _listo_para_avanzar() -> bool:
	var por_jugador: Dictionary = _comandos_por_tick.get(tick_actual + 1, {})
	for jugador in range(cantidad_jugadores):
		if not por_jugador.has(jugador):
			return false
	return true

func _avanzar_un_tick() -> void:
	var por_jugador: Dictionary = _comandos_por_tick[tick_actual + 1]
	var combinados: Array = []
	for jugador in range(cantidad_jugadores):
		combinados.append_array(por_jugador[jugador])

	var resultado: Variant = gestor.avanzar_tick(combinados)
	tick_actual += 1
	_comandos_por_tick.erase(tick_actual)
	if gestor.ganador != SistemaVictoria.SIGUE:
		ganador_final = gestor.ganador

	if resultado == null:
		return
	var hash_local: int = int(resultado)
	_hashes_locales[tick_actual] = hash_local
	_enviar({"tipo": "hash", "tick": tick_actual, "hash": hash_local})
	if _hashes_remotos.has(tick_actual) and _hashes_remotos[tick_actual] != hash_local:
		desincronizado.emit(tick_actual, hash_local, _hashes_remotos[tick_actual])

func _guardar_comandos(tick: int, jugador: int, comandos: Array) -> void:
	if not _comandos_por_tick.has(tick):
		_comandos_por_tick[tick] = {}
	_comandos_por_tick[tick][jugador] = comandos

func _procesar_mensaje(mensaje: Dictionary) -> void:
	match str(mensaje.get("tipo", "")):
		"comandos":
			_guardar_comandos(int(mensaje["tick"]), int(mensaje["jugador"]), mensaje["comandos"])
		"hash":
			var tick: int = int(mensaje["tick"])
			var hash_remoto: int = int(mensaje["hash"])
			_hashes_remotos[tick] = hash_remoto
			if _hashes_locales.has(tick) and _hashes_locales[tick] != hash_remoto:
				desincronizado.emit(tick, _hashes_locales[tick], hash_remoto)

func _enviar(mensaje: Dictionary) -> void:
	transporte.enviar(var_to_bytes(mensaje))
