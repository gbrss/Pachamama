## Test headless de la tarea 24 del M3: desync (reporte de hash y guardado
## de replay) y pausa por desconexion. Aceptacion de docs/BACKLOG_MVP.md:
## forzar un desync lo detecta y deja el replay guardado.
##
## No hace falta red real: CoordinadorLockstep solo pide un "transporte"
## duck-typed (poll/hay_paquete/leer_paquete/enviar/esta_conectado), asi
## que este test usa TransportePrueba (game/tests/transporte_prueba.gd),
## dos colas en memoria, para el desync, y un transporte a mano cuyo
## esta_conectado() se puede apagar, para la desconexion.
##   godot --headless --path game --script res://tests/test_desync_replay.gd
extends SceneTree

const CODIGO_CENTRO_AYLLU: int = 101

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
	_test_semillas_distintas_fuerzan_desync_y_guardan_replay()
	_test_desconexion_sostenida_hace_perder_al_otro_jugador()
	_test_reconexion_a_tiempo_no_hace_perder_a_nadie()

	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)

func _crear_gestor(semilla: int) -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var gestor := GestorPartida.new(semilla, datos_mapa, datos_unidades, datos_edificios)
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)
	return gestor

func _sin_comandos(_tick: int) -> Array:
	return []

## Dos GestorPartida con semillas distintas (mismo mapa/unidades/edificios)
## divergen en el hash de estado desde el primer chequeo (docs/
## ESPECIFICACION_SIM.md: el hash incluye "estado del RNG", que ya difiere
## con solo cambiar la semilla, sin hacer falta que los comandos difieran).
func _test_semillas_distintas_fuerzan_desync_y_guardan_replay() -> void:
	var transportes: Array = TransportePrueba.crear_par()
	var coordinador_a := CoordinadorLockstep.new(_crear_gestor(111), 2, 0, transportes[0], 111)
	var coordinador_b := CoordinadorLockstep.new(_crear_gestor(222), 2, 1, transportes[1], 222)

	for tick in range(20):
		coordinador_a.actualizar(_sin_comandos)
		coordinador_b.actualizar(_sin_comandos)

	_esperar_verdadero("hubo al menos un hash calculado en A", coordinador_a.ultimo_hash() != 0)
	_esperar_verdadero("el lado A detecto el desync", coordinador_a.desincronizado_detectado)
	_esperar_verdadero("el lado B detecto el desync", coordinador_b.desincronizado_detectado)
	_esperar_verdadero("el lado A guardo un replay", not coordinador_a.ruta_replay_guardado.is_empty())
	_esperar_verdadero("el lado B guardo un replay", not coordinador_b.ruta_replay_guardado.is_empty())
	_esperar_verdadero("el archivo del replay de A existe", FileAccess.file_exists(coordinador_a.ruta_replay_guardado))

	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(coordinador_a.ruta_replay_guardado)
	var replay_leido: Dictionary = Replay.deserializar(bytes)
	_esperar_verdadero("el replay guardado tiene la magia correcta", not replay_leido.is_empty())
	_esperar("el replay guardado tiene la semilla de A", replay_leido.get("semilla"), 111)
	_esperar("el replay guardado tiene la version de simulacion", replay_leido.get("version_sim"), GestorPartida.VERSION_SIM)
	_esperar_verdadero("el replay guardado tiene comandos por tick", replay_leido.get("comandos_por_tick", []).size() > 0)

	DirAccess.remove_absolute(coordinador_a.ruta_replay_guardado)
	DirAccess.remove_absolute(coordinador_b.ruta_replay_guardado)

## Transporte a mano (no TransportePrueba: necesita esta_conectado() en
## false sin que nadie del otro lado se entere, porque simula justamente
## que no hay otro lado con quien hablar).
class _TransporteDesconectable:
	extends RefCounted
	var conectado: bool = true
	func poll() -> void: pass
	func esta_conectado() -> bool: return conectado
	func hay_paquete() -> bool: return false
	func leer_paquete() -> PackedByteArray: return PackedByteArray()
	func enviar(_datos: PackedByteArray) -> void: pass

func _test_desconexion_sostenida_hace_perder_al_otro_jugador() -> void:
	var transporte := _TransporteDesconectable.new()
	var coordinador := CoordinadorLockstep.new(_crear_gestor(333), 2, 0, transporte, 333, 80)

	coordinador.actualizar(_sin_comandos) # arranca conectado: no debe pasar nada raro.
	transporte.conectado = false

	var perdedor_avisado: Array = [-1]
	coordinador.jugador_perdio_por_desconexion.connect(func(jugador): perdedor_avisado[0] = jugador)

	var limite: int = Time.get_ticks_msec() + 3000
	while coordinador.ganador_final == SistemaVictoria.SIGUE and Time.get_ticks_msec() < limite:
		coordinador.actualizar(_sin_comandos)
		OS.delay_msec(10)

	_esperar("el jugador 1 (desconectado) perdio", perdedor_avisado[0], 1)
	_esperar("el jugador 0 (el que se quedo) gana por la desconexion del otro", coordinador.ganador_final, 0)

func _test_reconexion_a_tiempo_no_hace_perder_a_nadie() -> void:
	var transporte := _TransporteDesconectable.new()
	var coordinador := CoordinadorLockstep.new(_crear_gestor(444), 2, 0, transporte, 444, 2000)

	transporte.conectado = false
	coordinador.actualizar(_sin_comandos)
	OS.delay_msec(50)
	transporte.conectado = true # reconecta mucho antes del limite de 2000ms.
	for i in range(5):
		coordinador.actualizar(_sin_comandos)
		OS.delay_msec(10)

	_esperar("nadie perdio por desconexion si reconecto a tiempo", coordinador.ganador_final, SistemaVictoria.SIGUE)
