## Test headless de la tarea 23 del M3: lobby con chequeo de version y hash
## de datos. Aceptacion de docs/BACKLOG_MVP.md: un cliente con datos
## distintos no puede partir.
##
## No hace falta red real ni procesos aparte: Lobby.verificar() solo pide un
## "transporte" con poll/hay_paquete/leer_paquete/enviar (el mismo duck type
## que usa CoordinadorLockstep), asi que este test conecta dos instancias de
## Lobby con un transporte en memoria (_TransporteEnMemoria, mas abajo) dos
## colas compartidas, sin sockets.
##   godot --headless --path game --script res://tests/test_lobby.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _esperar_verdadero(nombre: String, condicion: bool) -> void:
	_esperar(nombre, condicion, true)

func _initialize() -> void:
	_test_mismos_datos_deja_partir()
	_test_version_juego_distinta_no_deja_partir()
	_test_version_sim_distinta_no_deja_partir()
	_test_hash_datos_distinto_no_deja_partir()
	_test_comparar_reporta_el_primer_campo_que_difiere()

	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)

func _datos_base() -> Dictionary:
	return {"version_juego": "0.1.0", "version_sim": 1, "hash_datos": 123456789}

## Corre los dos lados del lobby "a la vez" en el mismo hilo: como
## Lobby.verificar() sondea en un bucle (transporte.poll() + OS.delay_msec),
## alcanza con llamarlo primero para un lado y despues para el otro porque
## ya para entonces el mensaje del primero esta en la cola del segundo.
func _correr_lobby_de_los_dos_lados(datos_a: Dictionary, datos_b: Dictionary) -> Array[Dictionary]:
	var transportes: Array = _TransporteEnMemoria.crear_par()
	# Lobby.verificar() de un lado manda su mensaje y despues espera el del
	# otro: se corren en hilos separados para que los dos puedan esperarse
	# sin que uno quede trabado antes de que el otro mande el suyo. El
	# resultado de cada lado se recibe como retorno de Thread, no por una
	# variable capturada, porque una lambda de GDScript captura las
	# variables locales por valor, no por referencia.
	var hilo_b: Thread = Thread.new()
	hilo_b.start(func() -> Dictionary:
		return Lobby.new().verificar(transportes[1], 2, 2000, datos_b)
	)
	var resultado_a: Dictionary = Lobby.new().verificar(transportes[0], 2, 2000, datos_a)
	var resultado_b: Dictionary = hilo_b.wait_to_finish()
	return [resultado_a, resultado_b]

func _test_mismos_datos_deja_partir() -> void:
	var datos: Dictionary = _datos_base()
	var resultados: Array[Dictionary] = _correr_lobby_de_los_dos_lados(datos, datos)
	_esperar_verdadero("con los mismos datos, el lado A puede partir", resultados[0]["ok"])
	_esperar_verdadero("con los mismos datos, el lado B puede partir", resultados[1]["ok"])

func _test_version_juego_distinta_no_deja_partir() -> void:
	var datos_a: Dictionary = _datos_base()
	var datos_b: Dictionary = _datos_base()
	datos_b["version_juego"] = "0.2.0"
	var resultados: Array[Dictionary] = _correr_lobby_de_los_dos_lados(datos_a, datos_b)
	_esperar_verdadero("con distinta version del juego, A no puede partir", not resultados[0]["ok"])
	_esperar_verdadero("con distinta version del juego, B no puede partir", not resultados[1]["ok"])
	_esperar("el motivo de A menciona la version del juego", resultados[0]["motivo"], "version del juego distinta")

func _test_version_sim_distinta_no_deja_partir() -> void:
	var datos_a: Dictionary = _datos_base()
	var datos_b: Dictionary = _datos_base()
	datos_b["version_sim"] = 2
	var resultados: Array[Dictionary] = _correr_lobby_de_los_dos_lados(datos_a, datos_b)
	_esperar_verdadero("con distinta version de simulacion, A no puede partir", not resultados[0]["ok"])
	_esperar_verdadero("con distinta version de simulacion, B no puede partir", not resultados[1]["ok"])
	_esperar("el motivo de A menciona la version de simulacion", resultados[0]["motivo"], "version de simulacion distinta")

func _test_hash_datos_distinto_no_deja_partir() -> void:
	var datos_a: Dictionary = _datos_base()
	var datos_b: Dictionary = _datos_base()
	datos_b["hash_datos"] = 987654321
	var resultados: Array[Dictionary] = _correr_lobby_de_los_dos_lados(datos_a, datos_b)
	_esperar_verdadero("con distinto hash de datos, A no puede partir", not resultados[0]["ok"])
	_esperar_verdadero("con distinto hash de datos, B no puede partir", not resultados[1]["ok"])
	_esperar("el motivo de A menciona el hash de datos", resultados[0]["motivo"], "hash de datos distinto")

func _test_comparar_reporta_el_primer_campo_que_difiere() -> void:
	var propios: Dictionary = _datos_base()
	var otro: Dictionary = _datos_base()
	otro["version_juego"] = "0.9.9"
	otro["hash_datos"] = 1
	var resultado: Dictionary = Lobby.comparar(propios, otro)
	_esperar_verdadero("con varios campos distintos, comparar rechaza", not resultado["ok"])
	_esperar("comparar reporta primero la version del juego", resultado["motivo"], "version del juego distinta")

## Transporte minimo para tests: dos colas compartidas, una por sentido.
## Implementa el mismo duck type que usan CoordinadorLockstep y Lobby.
class _TransporteEnMemoria:
	extends RefCounted
	var _entrada: Array = []
	var _salida: Array = []
	var _mutex: Mutex = Mutex.new()

	static func crear_par() -> Array:
		var mutex_compartido: Mutex = Mutex.new()
		var cola_a_b: Array = []
		var cola_b_a: Array = []
		var a := _TransporteEnMemoria.new()
		var b := _TransporteEnMemoria.new()
		a._salida = cola_a_b
		a._entrada = cola_b_a
		a._mutex = mutex_compartido
		b._salida = cola_b_a
		b._entrada = cola_a_b
		b._mutex = mutex_compartido
		return [a, b]

	func poll() -> void:
		pass

	func hay_paquete() -> bool:
		_mutex.lock()
		var hay: bool = not _entrada.is_empty()
		_mutex.unlock()
		return hay

	func leer_paquete() -> PackedByteArray:
		_mutex.lock()
		var datos: PackedByteArray = _entrada.pop_front()
		_mutex.unlock()
		return datos

	func enviar(datos: PackedByteArray) -> void:
		_mutex.lock()
		_salida.append(datos)
		_mutex.unlock()
