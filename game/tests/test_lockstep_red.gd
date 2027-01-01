## Test headless de la tarea 21 del M3: lockstep en red local con ENet y
## retraso de entrada de 3 ticks. Aceptacion de docs/BACKLOG_MVP.md: dos
## instancias en la misma red terminan una partida con hashes iguales.
##
## Lanza dos procesos reales de Godot (host y cliente) que juegan la misma
## partida de game/red/prueba_lockstep.gd conectados por 127.0.0.1, espera
## a que los dos terminen y compara lo que cada uno escribio: mismo tick
## final, mismo ganador y mismo ultimo hash de estado.
##   godot --headless --path game --script res://tests/test_lockstep_red.gd
extends SceneTree

const PUERTO: int = 38123
const LIMITE_ESPERA_MS: int = 90000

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
	var godot_bin: String = OS.get_executable_path()
	var ruta_proyecto: String = ProjectSettings.globalize_path("res://")
	var ruta_salida_host: String = OS.get_temp_dir().path_join("pachamama_lockstep_host.txt")
	var ruta_salida_cliente: String = OS.get_temp_dir().path_join("pachamama_lockstep_cliente.txt")
	for ruta in [ruta_salida_host, ruta_salida_cliente]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)

	var args_comunes: Array = ["--headless", "--path", ruta_proyecto, "--script", "res://red/prueba_lockstep.gd", "--"]
	var pid_host: int = OS.create_process(godot_bin, args_comunes + ["--host", "--puerto=%d" % PUERTO, "--salida=%s" % ruta_salida_host])
	var pid_cliente: int = OS.create_process(godot_bin, args_comunes + ["--cliente", "--ip=127.0.0.1", "--puerto=%d" % PUERTO, "--salida=%s" % ruta_salida_cliente])

	_esperar_verdadero("el proceso host se pudo lanzar", pid_host > 0)
	_esperar_verdadero("el proceso cliente se pudo lanzar", pid_cliente > 0)

	var limite: int = Time.get_ticks_msec() + LIMITE_ESPERA_MS
	while Time.get_ticks_msec() < limite:
		var host_vivo: bool = pid_host > 0 and OS.is_process_running(pid_host)
		var cliente_vivo: bool = pid_cliente > 0 and OS.is_process_running(pid_cliente)
		if not host_vivo and not cliente_vivo:
			break
		OS.delay_msec(200)

	if pid_host > 0 and OS.is_process_running(pid_host):
		OS.kill(pid_host)
	if pid_cliente > 0 and OS.is_process_running(pid_cliente):
		OS.kill(pid_cliente)

	var resultado_host: Array = _leer_resultado(ruta_salida_host)
	var resultado_cliente: Array = _leer_resultado(ruta_salida_cliente)

	_esperar_verdadero("el host escribio su resultado", not resultado_host.is_empty())
	_esperar_verdadero("el cliente escribio su resultado", not resultado_cliente.is_empty())

	if not resultado_host.is_empty() and not resultado_cliente.is_empty():
		_esperar("mismo tick final en host y cliente", resultado_host[0], resultado_cliente[0])
		_esperar("mismo ganador en host y cliente", resultado_host[1], resultado_cliente[1])
		_esperar_verdadero("hubo al menos un hash de estado", resultado_host[2] != 0)
		_esperar("mismo ultimo hash de estado en host y cliente", resultado_host[2], resultado_cliente[2])
		_esperar("el jugador 0 gano (destruyo el Centro del Ayllu rival)", resultado_host[1], 0)

	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)

## Lee "tick;ganador;hash" de un archivo de resultado, o [] si no existe o
## esta mal formado (por ejemplo si el proceso no llego a escribirlo).
func _leer_resultado(ruta: String) -> Array:
	if not FileAccess.file_exists(ruta):
		return []
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.READ)
	var contenido: String = archivo.get_as_text()
	archivo.close()
	var partes: PackedStringArray = contenido.split(";")
	if partes.size() != 3:
		return []
	return [int(partes[0]), int(partes[1]), int(partes[2])]
