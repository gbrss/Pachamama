## Transporte de CoordinadorLockstep para la red local de la tarea 21 del M3:
## dos instancias en la misma red hablando directo por ENet, sin relay.
##
## Usa ENetMultiplayerPeer en bajo nivel, sin pasar por SceneTree.multiplayer
## (D14/D15 de docs/DECISIONES.md): en un script headless sin escena real
## (extends SceneTree puro) el API de alto nivel de Godot no funciona,
## get_packet_peer() no identifica al emisor del lado servidor, y el primer
## broadcast del servidor (antes de conocer el id real del cliente) se
## pierde sin error. Por eso cada mensaje lleva su propio id de ENet en el
## campo "origen", y en cuanto un lado aprende asi el id del otro reenvia
## (con set_target_peer al id correcto) los comandos propios que ya habia
## encolado.
class_name TransporteEnetLocal
extends RefCounted

var peer: ENetMultiplayerPeer

var _id_del_otro_peer: int = 0
var _comandos_propios_por_reenviar: Array[PackedByteArray] = []
var _cola_recibidos: Array[PackedByteArray] = []

func iniciar_host(puerto: int, cantidad_jugadores: int) -> Error:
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

func poll() -> void:
	if peer == null:
		return
	peer.poll()
	while peer.get_available_packet_count() > 0:
		var datos: PackedByteArray = peer.get_packet()
		var mensaje: Variant = bytes_to_var(datos)
		if mensaje is Dictionary:
			var origen: int = int(mensaje.get("origen", 0))
			if origen != 0 and _id_del_otro_peer == 0:
				_id_del_otro_peer = origen
				_reenviar_comandos_propios()
			mensaje.erase("origen")
			_cola_recibidos.append(var_to_bytes(mensaje))

func hay_paquete() -> bool:
	return not _cola_recibidos.is_empty()

func leer_paquete() -> PackedByteArray:
	return _cola_recibidos.pop_front()

func enviar(datos: PackedByteArray) -> void:
	if peer == null:
		return
	_comandos_propios_por_reenviar.append(datos)
	_enviar_bytes(datos)

func _reenviar_comandos_propios() -> void:
	for datos in _comandos_propios_por_reenviar:
		_enviar_bytes(datos)

func _enviar_bytes(datos: PackedByteArray) -> void:
	var mensaje: Variant = bytes_to_var(datos)
	if mensaje is Dictionary:
		mensaje["origen"] = peer.get_unique_id()
		peer.set_target_peer(_id_del_otro_peer)
		peer.put_packet(var_to_bytes(mensaje))
