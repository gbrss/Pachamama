## Lockstep en red local con ENet (tarea 21 del M3). Ver docs/PROTOCOLO_RED.md
## y D14 de docs/DECISIONES.md: usa ENetMultiplayerPeer en bajo nivel (sin
## SceneTree.multiplayer ni @rpc), porque con exactamente dos jugadores
## (Jugadores.new(2) en toda la simulacion) alcanza con put_packet/get_packet,
## y porque un script headless sin escena (extends SceneTree puro, sin
## arbol de nodos real) no deja usar la API de alto nivel (Node.multiplayer
## queda null ahi: add_child al root no llega a dejar al nodo "is_inside_tree").
##
## get_packet_peer() no sirve para identificar al emisor en este modo bajo
## nivel (probado a mano: siempre da 0 del lado servidor), asi que cada
## mensaje lleva su propio id de ENet en el campo "origen" y de ahi se
## aprende el id del otro jugador. Los primeros mensajes salen en broadcast
## (target_peer=0) porque todavia no se conoce ese id, y ese broadcast desde
## el servidor no llega (probado a mano); por eso, en cuanto se aprende el
## id real, se reenvian con el target correcto todos los comandos propios
## ya encolados.
##
## Cada jugador manda sus comandos para tick_actual + RETRASO_TICKS y nunca
## avanza la simulacion hasta tener los comandos de TODOS los jugadores para
## el tick siguiente (aunque vengan vacios), igual que especifica
## docs/PROTOCOLO_RED.md. Solo emite comandos a GestorPartida y lee su
## estado: nunca escribe en la simulacion directamente (regla de oro 5).
class_name CoordinadorLockstep
extends RefCounted

const RETRASO_TICKS: int = 3

## tick:int, hash_local:int, hash_remoto:int
signal desincronizado(tick: int, hash_local: int, hash_remoto: int)

var gestor: GestorPartida
var cantidad_jugadores: int
var jugador_local: int
var peer: ENetMultiplayerPeer
var tick_actual: int = 0
var ganador_final: int = SistemaVictoria.SIGUE

var _comandos_por_tick: Dictionary = {} # tick:int -> {jugador:int -> Array}
var _hashes_locales: Dictionary = {} # tick:int -> hash:int
var _hashes_remotos: Dictionary = {} # tick:int -> hash:int
var _proximo_tick_a_encolar: int = 1
## id de ENet del otro jugador, 0 si todavia no llego ningun paquete suyo.
var _id_del_otro_peer: int = 0
## Comandos propios ya encolados, para reenviarlos si hizo falta un broadcast
## inicial (ver comentario de cabecera).
var _mis_comandos_enviados: Dictionary = {} # tick:int -> Array

func _init(gestor_: GestorPartida, cantidad_jugadores_: int, jugador_local_: int) -> void:
	gestor = gestor_
	cantidad_jugadores = cantidad_jugadores_
	jugador_local = jugador_local_

func iniciar_host(puerto: int) -> Error:
	peer = ENetMultiplayerPeer.new()
	return peer.create_server(puerto, cantidad_jugadores - 1)

func iniciar_cliente(ip: String, puerto: int) -> Error:
	peer = ENetMultiplayerPeer.new()
	var error: Error = peer.create_client(ip, puerto)
	_id_del_otro_peer = 1 # El servidor es siempre el id 1 por convencion de ENet/Godot.
	return error

func esta_conectado() -> bool:
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func esperar_conexion(limite_ms: int) -> bool:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		if peer != null:
			peer.poll()
			if esta_conectado():
				return true
		OS.delay_msec(10)
	return false

func actualizar(fn_decidir: Callable) -> void:
	if peer != null:
		peer.poll()
		while peer.get_available_packet_count() > 0:
			var bytes: PackedByteArray = peer.get_packet()
			var mensaje: Variant = bytes_to_var(bytes)
			if mensaje is Dictionary:
				_procesar_mensaje(mensaje)

	while _proximo_tick_a_encolar <= tick_actual + RETRASO_TICKS:
		var comandos: Array = fn_decidir.call(_proximo_tick_a_encolar)
		_guardar_comandos(_proximo_tick_a_encolar, jugador_local, comandos)
		_mis_comandos_enviados[_proximo_tick_a_encolar] = comandos
		_enviar_a_todos({"tipo": "comandos", "tick": _proximo_tick_a_encolar, "jugador": jugador_local, "comandos": comandos})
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
	_enviar_a_todos({"tipo": "hash", "tick": tick_actual, "hash": hash_local})
	if _hashes_remotos.has(tick_actual) and _hashes_remotos[tick_actual] != hash_local:
		desincronizado.emit(tick_actual, hash_local, _hashes_remotos[tick_actual])

func _guardar_comandos(tick: int, jugador: int, comandos: Array) -> void:
	if not _comandos_por_tick.has(tick):
		_comandos_por_tick[tick] = {}
	_comandos_por_tick[tick][jugador] = comandos

func _procesar_mensaje(mensaje: Dictionary) -> void:
	var origen: int = int(mensaje.get("origen", 0))
	if origen != 0 and _id_del_otro_peer == 0:
		_id_del_otro_peer = origen
		_reenviar_comandos_propios()
	match str(mensaje.get("tipo", "")):
		"comandos":
			_guardar_comandos(int(mensaje["tick"]), int(mensaje["jugador"]), mensaje["comandos"])
		"hash":
			var tick: int = int(mensaje["tick"])
			var hash_remoto: int = int(mensaje["hash"])
			_hashes_remotos[tick] = hash_remoto
			if _hashes_locales.has(tick) and _hashes_locales[tick] != hash_remoto:
				desincronizado.emit(tick, _hashes_locales[tick], hash_remoto)

func _reenviar_comandos_propios() -> void:
	var ticks: Array = _mis_comandos_enviados.keys()
	ticks.sort()
	for tick in ticks:
		_enviar_a_todos({"tipo": "comandos", "tick": tick, "jugador": jugador_local, "comandos": _mis_comandos_enviados[tick]})

func _enviar_a_todos(mensaje: Dictionary) -> void:
	if peer == null:
		return
	mensaje["origen"] = peer.get_unique_id()
	peer.set_target_peer(_id_del_otro_peer)
	peer.put_packet(var_to_bytes(mensaje))
