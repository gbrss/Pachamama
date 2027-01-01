## Cabeza de proceso para probar CoordinadorLockstep con dos instancias
## reales de Godot hablando por ENet en 127.0.0.1 (tarea 21 del M3). La
## usa game/tests/test_lockstep_red.gd, que lanza una copia con --host y
## otra con --cliente y compara lo que cada una escribe en su --salida.
##
## godot --headless --path game --script res://red/prueba_lockstep.gd -- --host --puerto=38123 --salida=ruta.txt
## godot --headless --path game --script res://red/prueba_lockstep.gd -- --cliente --ip=127.0.0.1 --puerto=38123 --salida=ruta.txt
extends SceneTree

const SEMILLA_PARTIDA: int = 20261231
const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_LANCERO: int = 3
const MAXIMO_TICKS: int = 2000
const LIMITE_CONEXION_MS: int = 15000
const LIMITE_PARTIDA_MS: int = 60000

func _crear_gestor() -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	return GestorPartida.new(SEMILLA_PARTIDA, datos_mapa, datos_unidades, datos_edificios)

func _initialize() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	var es_host: bool = argumentos.has("--host")
	var puerto: int = 38123
	var ip: String = "127.0.0.1"
	var ruta_salida: String = ""
	for argumento in argumentos:
		if argumento.begins_with("--puerto="):
			puerto = int(argumento.substr(9))
		elif argumento.begins_with("--ip="):
			ip = argumento.substr(5)
		elif argumento.begins_with("--salida="):
			ruta_salida = argumento.substr(9)

	# Los dos procesos arman exactamente el mismo escenario inicial con el
	# mismo codigo: mismos ids de entidad, porque Entidades los asigna en
	# el mismo orden en los dos lados.
	var gestor: GestorPartida = _crear_gestor()
	var id_centro_jugador0: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	var id_centro_jugador1: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)
	var ids_lanceros: Array = []
	for i in range(6):
		ids_lanceros.append(gestor.crear_unidad(CODIGO_LANCERO, 0, 15600 + i * 50, 15700))

	var jugador_local: int = 0 if es_host else 1
	var transporte := TransporteEnetLocal.new()

	var error: Error = transporte.iniciar_host(puerto, 2) if es_host else transporte.iniciar_cliente(ip, puerto)
	if error != OK:
		push_error("No se pudo iniciar la red (error %d)" % error)
		_escribir_resultado(ruta_salida, -1, -1, 0)
		quit(1)
		return

	if not transporte.esperar_conexion(LIMITE_CONEXION_MS):
		push_error("No se pudo conectar a tiempo")
		_escribir_resultado(ruta_salida, -1, -1, 0)
		quit(1)
		return

	var resultado_lobby: Dictionary = Lobby.new().verificar(transporte, 2, LIMITE_CONEXION_MS)
	if not resultado_lobby["ok"]:
		push_error("El lobby rechazo la partida: %s" % resultado_lobby["motivo"])
		_escribir_resultado(ruta_salida, -1, -1, 0)
		quit(1)
		return

	var coordinador := CoordinadorLockstep.new(gestor, 2, jugador_local, transporte, SEMILLA_PARTIDA)

	# Jugador 0 (host) ataca una sola vez al Centro rival en el tick 1;
	# jugador 1 (cliente) es el "rival quieto" de la tarea 17, aqui en red.
	var fn_decidir: Callable
	if es_host:
		fn_decidir = func(tick: int) -> Array:
			if tick == 1:
				return [{
					"player": 0, "seq": 0, "type": Comandos.ATTACK_TARGET,
					"units": ids_lanceros, "target": id_centro_jugador1,
				}]
			return []
	else:
		fn_decidir = func(_tick: int) -> Array:
			return []

	var limite: int = Time.get_ticks_msec() + LIMITE_PARTIDA_MS
	while Time.get_ticks_msec() < limite:
		coordinador.actualizar(fn_decidir)
		if gestor.ganador != SistemaVictoria.SIGUE or gestor.tick >= MAXIMO_TICKS:
			break
		OS.delay_msec(1)

	_escribir_resultado(ruta_salida, gestor.tick, gestor.ganador, coordinador.ultimo_hash())
	quit(0)

func _escribir_resultado(ruta: String, tick: int, ganador: int, hash_final: int) -> void:
	if ruta.is_empty():
		return
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string("%d;%d;%d" % [tick, ganador, hash_final])
	archivo.close()
