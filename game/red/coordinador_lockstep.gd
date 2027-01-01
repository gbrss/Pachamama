## Lockstep con input delay de 3 ticks (tareas 21, 22 y 24 del M3). Ver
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
##
## Tarea 24 (desync y desconexion, docs/PROTOCOLO_RED.md secciones "Flujo
## de un tick" y "Desconexion"): graba un Replay con todos los comandos
## aplicados y, si un hash de estado no coincide con el del otro jugador,
## lo guarda a disco para depurar. Si el transporte deja de estar
## conectado, deja de pedir nuevos comandos (pausa) hasta que vuelva a
## conectarse o se cumpla el limite: pasado ese tiempo, el jugador del otro
## lado pierde por rendicion, igual que si hubiera mandado SURRENDER. Esto
## asume exactamente 2 jugadores (como todo el MVP, Jugadores.new(2)): con
## mas jugadores habria que saber cual de varios peers se desconecto, no
## solo que "el transporte" se desconecto.
class_name CoordinadorLockstep
extends RefCounted

const RETRASO_TICKS: int = 3
const MAPA_ID: String = "valle_andino" # unico mapa del MVP.
const PANTEON: String = "andino" # unico panteon del MVP.
const DIOS_MAYOR: String = "inti" # unico dios mayor del MVP (docs/GDD.md).
const LIMITE_PAUSA_DESCONEXION_MS_POR_DEFECTO: int = 60000 # docs/PROTOCOLO_RED.md: "pausa hasta 60 segundos".

## tick:int, hash_local:int, hash_remoto:int
signal desincronizado(tick: int, hash_local: int, hash_remoto: int)
## jugador:int, el que se desconecto y perdio por no reconectar a tiempo.
signal jugador_perdio_por_desconexion(jugador: int)

var gestor: GestorPartida
var cantidad_jugadores: int
var jugador_local: int
var transporte: Variant
var tick_actual: int = 0
var ganador_final: int = SistemaVictoria.SIGUE
var replay: Replay
var desincronizado_detectado: bool = false
var ruta_replay_guardado: String = ""
var limite_pausa_desconexion_ms: int

var _comandos_por_tick: Dictionary = {} # tick:int -> {jugador:int -> Array}
var _hashes_locales: Dictionary = {} # tick:int -> hash:int
var _hashes_remotos: Dictionary = {} # tick:int -> hash:int
var _proximo_tick_a_encolar: int = 1
var _desconectado_desde_ms: int = -1
var _rendido_por_desconexion: bool = false

func _init(gestor_: GestorPartida, cantidad_jugadores_: int, jugador_local_: int, transporte_: Variant, semilla: int, limite_pausa_desconexion_ms_: int = LIMITE_PAUSA_DESCONEXION_MS_POR_DEFECTO) -> void:
	gestor = gestor_
	cantidad_jugadores = cantidad_jugadores_
	jugador_local = jugador_local_
	transporte = transporte_
	replay = Replay.new(semilla)
	limite_pausa_desconexion_ms = limite_pausa_desconexion_ms_

func actualizar(fn_decidir: Callable) -> void:
	if not transporte.esta_conectado():
		_actualizar_pausa_por_desconexion()
		return
	_desconectado_desde_ms = -1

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

## docs/PROTOCOLO_RED.md, "Desconexion": mientras el transporte esta caido
## no se piden comandos nuevos (la partida queda pausada alli donde estaba,
## ya que _listo_para_avanzar() tampoco puede cumplirse sin el otro
## jugador). Pasado el limite, el otro jugador pierde por rendicion.
func _actualizar_pausa_por_desconexion() -> void:
	if _rendido_por_desconexion:
		return
	var ahora: int = Time.get_ticks_msec()
	if _desconectado_desde_ms == -1:
		_desconectado_desde_ms = ahora
		return
	if ahora - _desconectado_desde_ms >= limite_pausa_desconexion_ms:
		_aplicar_rendicion_por_desconexion()

func _aplicar_rendicion_por_desconexion() -> void:
	_rendido_por_desconexion = true
	var jugador_desconectado: int = 1 - jugador_local
	var comando_rendicion: Dictionary = {"player": jugador_desconectado, "seq": 0, "type": Comandos.SURRENDER}
	var resultado: Variant = gestor.avanzar_tick([comando_rendicion])
	tick_actual += 1
	replay.grabar_tick([comando_rendicion])
	if gestor.ganador != SistemaVictoria.SIGUE:
		ganador_final = gestor.ganador
	if resultado != null:
		_hashes_locales[tick_actual] = int(resultado)
	jugador_perdio_por_desconexion.emit(jugador_desconectado)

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
	replay.grabar_tick(combinados)
	if gestor.ganador != SistemaVictoria.SIGUE:
		ganador_final = gestor.ganador

	if resultado == null:
		return
	var hash_local: int = int(resultado)
	_hashes_locales[tick_actual] = hash_local
	_enviar({"tipo": "hash", "tick": tick_actual, "hash": hash_local})
	if _hashes_remotos.has(tick_actual) and _hashes_remotos[tick_actual] != hash_local:
		_marcar_desincronizado(tick_actual, hash_local, _hashes_remotos[tick_actual])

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
				_marcar_desincronizado(tick, _hashes_locales[tick], hash_remoto)

## docs/PROTOCOLO_RED.md: "la partida se marca desincronizada y se guarda
## el replay para depurar". No detiene el lockstep (eso lo decide quien use
## este coordinador, mirando desincronizado_detectado), solo reporta y
## guarda.
func _marcar_desincronizado(tick: int, hash_local: int, hash_remoto: int) -> void:
	desincronizado_detectado = true
	desincronizado.emit(tick, hash_local, hash_remoto)
	_guardar_replay_en_disco()

func _guardar_replay_en_disco() -> void:
	var jugadores: Array = []
	for _jugador in range(cantidad_jugadores):
		jugadores.append({"panteon": PANTEON, "dios_mayor": DIOS_MAYOR})
	var hash_datos: int = int(HashDatos.de_carpeta("res://data")["hash"])
	var bytes: PackedByteArray = replay.serializar(GestorPartida.VERSION_SIM, hash_datos, MAPA_ID, jugadores)

	var carpeta: String = "user://replays"
	DirAccess.make_dir_recursive_absolute(carpeta)
	var ruta: String = carpeta.path_join("desync_tick%d_%d.replay" % [tick_actual, Time.get_unix_time_from_system()])
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		return
	archivo.store_buffer(bytes)
	archivo.close()
	ruta_replay_guardado = ruta

func _enviar(mensaje: Dictionary) -> void:
	transporte.enviar(var_to_bytes(mensaje))
