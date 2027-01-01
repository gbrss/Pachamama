## Transporte de CoordinadorLockstep para la tarea 22 del M3: dos jugadores
## en redes distintas, conectados por TCP al relay en Go de server/ (ver su
## relay.go para el protocolo completo).
##
## TCP ya es confiable y ordenado, asi que a diferencia de
## TransporteEnetLocal no hace falta ningun truco para identificar al otro
## jugador ni reenviar nada: el relay reenvia tal cual lo que cada uno
## manda al otro jugador de su sala. Cada mensaje va precedido por su largo
## en 4 bytes big-endian (server/cuadro.go), porque TCP es un flujo de
## bytes sin limites de mensaje propios.
class_name TransporteRelay
extends RefCounted

## tick:int, hash_local:int, hash_remoto:int -- no se usa en esta clase,
## declarada para que CoordinadorLockstep pueda conectarse a ella si hiciera
## falta en el futuro; por ahora el codigo de sala se entera por codigo_sala.
signal sala_creada(codigo: String)

var socket: StreamPeerTCP
var codigo_sala: String = ""
var _error_control: String = ""

var _cola_recibidos: Array[PackedByteArray] = []
var _buffer_entrada: PackedByteArray = PackedByteArray()

## Crea una sala nueva en el relay. codigo_sala queda seteado (con
## sala_creada emitida) en cuanto el relay confirma la creacion.
func crear_sala(ip_relay: String, puerto_relay: int) -> Error:
	socket = StreamPeerTCP.new()
	var error: Error = socket.connect_to_host(ip_relay, puerto_relay)
	if error != OK:
		return error
	if not _esperar_conexion_tcp(5000):
		return ERR_CANT_CONNECT
	_enviar_cuadro_control("CREAR")
	return OK

## Se une a una sala existente por su codigo.
func unirse_a_sala(ip_relay: String, puerto_relay: int, codigo: String) -> Error:
	socket = StreamPeerTCP.new()
	var error: Error = socket.connect_to_host(ip_relay, puerto_relay)
	if error != OK:
		return error
	if not _esperar_conexion_tcp(5000):
		return ERR_CANT_CONNECT
	codigo_sala = codigo
	_enviar_cuadro_control("UNIRSE:" + codigo)
	return OK

func _esperar_conexion_tcp(limite_ms: int) -> bool:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		socket.poll()
		if socket.get_status() == StreamPeerTCP.STATUS_CONNECTED:
			return true
		OS.delay_msec(10)
	return false

## true cuando el relay ya avisó "LISTO": los dos jugadores de la sala estan
## conectados y se puede empezar a mandar comandos de lockstep.
func esta_listo() -> bool:
	return codigo_sala != "" and _error_control == "" and _listo

func hubo_error() -> bool:
	return _error_control != ""

func error_control() -> String:
	return _error_control

var _listo: bool = false

## Sondea la conexion hasta que el relay confirme la sala (CREAR/UNIRSE) o
## se acabe el tiempo. Debe llamarse despues de crear_sala/unirse_a_sala y
## antes de esperar "LISTO" con actualizar_control().
func esperar_confirmacion_sala(limite_ms: int) -> bool:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		if actualizar_control() and (codigo_sala != "" or hubo_error()):
			return not hubo_error()
		OS.delay_msec(10)
	return false

## Sondea la conexion hasta que el relay avise "LISTO" o se acabe el tiempo.
func esperar_listo(limite_ms: int) -> bool:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		actualizar_control()
		if _listo or hubo_error():
			return _listo
		OS.delay_msec(10)
	return false

## Procesa los cuadros de control que todavia no llegaron a "LISTO"
## (SALA:<codigo> o ERROR:<mensaje>). Devuelve true si proceso al menos un
## cuadro. Los cuadros de lockstep (una vez LISTO) se procesan con poll().
func actualizar_control() -> bool:
	if socket == null:
		return false
	socket.poll()
	var proceso_alguno: bool = false
	while true:
		var cuadro: Variant = _leer_cuadro_disponible()
		if cuadro == null:
			break
		proceso_alguno = true
		var texto: String = (cuadro as PackedByteArray).get_string_from_utf8()
		if texto.begins_with("SALA:"):
			codigo_sala = texto.substr(5)
			sala_creada.emit(codigo_sala)
		elif texto == "LISTO":
			_listo = true
		elif texto.begins_with("ERROR:"):
			_error_control = texto.substr(6)
		else:
			_cola_recibidos.append(cuadro)
	return proceso_alguno

func esta_conectado() -> bool:
	return socket != null and socket.get_status() == StreamPeerTCP.STATUS_CONNECTED

func poll() -> void:
	actualizar_control()

func hay_paquete() -> bool:
	return not _cola_recibidos.is_empty()

func leer_paquete() -> PackedByteArray:
	return _cola_recibidos.pop_front()

func enviar(datos: PackedByteArray) -> void:
	_escribir_cuadro(datos)

func _enviar_cuadro_control(texto: String) -> void:
	_escribir_cuadro(texto.to_utf8_buffer())

func _escribir_cuadro(datos: PackedByteArray) -> void:
	if socket == null:
		return
	var encabezado: PackedByteArray = PackedByteArray()
	encabezado.resize(4)
	encabezado.encode_u32(0, datos.size())
	encabezado.reverse() # encode_u32 es little-endian; el relay espera big-endian.
	socket.put_data(encabezado)
	socket.put_data(datos)

## Lee un cuadro completo del buffer de entrada si ya llego entero, o null
## si todavia falta. Acumula en _buffer_entrada porque TCP puede entregar
## los bytes de un cuadro repartidos en varias lecturas.
func _leer_cuadro_disponible() -> Variant:
	var disponibles: int = socket.get_available_bytes()
	if disponibles > 0:
		var leido: Array = socket.get_data(disponibles)
		if leido[0] == OK:
			_buffer_entrada.append_array(leido[1])

	if _buffer_entrada.size() < 4:
		return null
	var encabezado: PackedByteArray = _buffer_entrada.slice(0, 4)
	encabezado.reverse()
	var largo: int = encabezado.decode_u32(0)
	if _buffer_entrada.size() < 4 + largo:
		return null

	var cuadro: PackedByteArray = _buffer_entrada.slice(4, 4 + largo)
	_buffer_entrada = _buffer_entrada.slice(4 + largo)
	return cuadro
