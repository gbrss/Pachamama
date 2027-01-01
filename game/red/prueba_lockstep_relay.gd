## Cabeza de proceso para probar CoordinadorLockstep a traves del relay en
## Go de server/ (tarea 22 del M3). La usa
## game/tests/test_lockstep_relay.gd, que levanta el relay y lanza una
## copia con --crear y otra con --unirse=<codigo> (o --codigo_desde para
## que lo lea de un archivo que escribe la copia --crear), y compara lo
## que cada una escribe en su --salida.
##
## godot --headless --path game --script res://red/prueba_lockstep_relay.gd -- --crear --ip_relay=127.0.0.1 --puerto_relay=7777 --salida=ruta.txt --codigo_salida=ruta_codigo.txt
## godot --headless --path game --script res://red/prueba_lockstep_relay.gd -- --codigo_desde=ruta_codigo.txt --ip_relay=127.0.0.1 --puerto_relay=7777 --salida=ruta.txt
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
	var es_creador: bool = argumentos.has("--crear")
	var ip_relay: String = "127.0.0.1"
	var puerto_relay: int = 7777
	var ruta_salida: String = ""
	var ruta_codigo_salida: String = ""
	var ruta_codigo_desde: String = ""
	for argumento in argumentos:
		if argumento.begins_with("--ip_relay="):
			ip_relay = argumento.substr(11)
		elif argumento.begins_with("--puerto_relay="):
			puerto_relay = int(argumento.substr(15))
		elif argumento.begins_with("--salida="):
			ruta_salida = argumento.substr(9)
		elif argumento.begins_with("--codigo_salida="):
			ruta_codigo_salida = argumento.substr(16)
		elif argumento.begins_with("--codigo_desde="):
			ruta_codigo_desde = argumento.substr(15)

	# Los dos procesos arman exactamente el mismo escenario inicial con el
	# mismo codigo: mismos ids de entidad, porque Entidades los asigna en
	# el mismo orden en los dos lados.
	var gestor: GestorPartida = _crear_gestor()
	var id_centro_jugador0: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	var id_centro_jugador1: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)
	var ids_lanceros: Array = []
	for i in range(6):
		ids_lanceros.append(gestor.crear_unidad(CODIGO_LANCERO, 0, 15600 + i * 50, 15700))

	var jugador_local: int = 0 if es_creador else 1
	var transporte := TransporteRelay.new()

	if es_creador:
		if transporte.crear_sala(ip_relay, puerto_relay) != OK:
			push_error("No se pudo conectar al relay")
			_escribir_resultado(ruta_salida, -1, -1, 0)
			quit(1)
			return
		if not transporte.esperar_confirmacion_sala(LIMITE_CONEXION_MS):
			push_error("El relay no confirmo la sala")
			_escribir_resultado(ruta_salida, -1, -1, 0)
			quit(1)
			return
		if not ruta_codigo_salida.is_empty():
			var archivo_codigo: FileAccess = FileAccess.open(ruta_codigo_salida, FileAccess.WRITE)
			archivo_codigo.store_string(transporte.codigo_sala)
			archivo_codigo.close()
	else:
		var codigo: String = _leer_codigo_con_espera(ruta_codigo_desde, LIMITE_CONEXION_MS)
		if codigo.is_empty():
			push_error("No se pudo leer el codigo de sala a tiempo")
			_escribir_resultado(ruta_salida, -1, -1, 0)
			quit(1)
			return
		if transporte.unirse_a_sala(ip_relay, puerto_relay, codigo) != OK:
			push_error("No se pudo conectar al relay")
			_escribir_resultado(ruta_salida, -1, -1, 0)
			quit(1)
			return

	if not transporte.esperar_listo(LIMITE_CONEXION_MS):
		push_error("El relay no aviso LISTO a tiempo (%s)" % transporte.error_control())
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

	# Jugador 0 (creador) ataca una sola vez al Centro rival en el tick 1;
	# jugador 1 (invitado) es el "rival quieto" de la tarea 17, aqui via relay.
	var fn_decidir: Callable
	if es_creador:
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

## El proceso --crear puede tardar unos milisegundos en escribir el archivo
## con el codigo de sala; se reintenta leerlo hasta el limite.
func _leer_codigo_con_espera(ruta: String, limite_ms: int) -> String:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		if FileAccess.file_exists(ruta):
			var archivo: FileAccess = FileAccess.open(ruta, FileAccess.READ)
			var codigo: String = archivo.get_as_text().strip_edges()
			archivo.close()
			if not codigo.is_empty():
				return codigo
		OS.delay_msec(20)
	return ""

func _escribir_resultado(ruta: String, tick: int, ganador: int, hash_final: int) -> void:
	if ruta.is_empty():
		return
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string("%d;%d;%d" % [tick, ganador, hash_final])
	archivo.close()
