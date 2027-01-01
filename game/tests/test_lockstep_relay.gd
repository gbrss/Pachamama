## Test headless de la tarea 22 del M3: relay en Go con salas por codigo de
## 6 caracteres. Aceptacion de docs/BACKLOG_MVP.md: partida entre dos redes
## distintas via relay.
##
## Levanta el relay de server/ (con "go run .") y dos procesos reales de
## Godot que juegan la misma partida de game/red/prueba_lockstep_relay.gd
## conectados a el por 127.0.0.1 (simula "dos redes distintas" porque, a
## diferencia de la tarea 21, los dos clientes nunca se conectan entre si
## directo: los dos salen solamente hacia el relay), espera a que los dos
## terminen y compara lo que cada uno escribio: mismo tick final, mismo
## ganador y mismo ultimo hash de estado.
##   godot --headless --path game --script res://tests/test_lockstep_relay.gd
extends SceneTree

const PUERTO_RELAY: int = 38300
const LIMITE_ESPERA_RELAY_MS: int = 15000
const LIMITE_ESPERA_PARTIDA_MS: int = 90000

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
	var carpeta_juego: String = ProjectSettings.globalize_path("res://").trim_suffix("/")
	var raiz_proyecto: String = carpeta_juego.get_base_dir()
	var carpeta_servidor: String = raiz_proyecto.path_join("server")

	var pid_relay_real: int = _lanzar_relay(carpeta_servidor)
	_esperar_verdadero("el relay se pudo lanzar", pid_relay_real > 0)
	if pid_relay_real <= 0:
		_terminar()
		return
	_esperar_verdadero("el relay quedo escuchando a tiempo", _esperar_puerto_abierto("127.0.0.1", PUERTO_RELAY, LIMITE_ESPERA_RELAY_MS))

	var godot_bin: String = OS.get_executable_path()
	var ruta_proyecto: String = ProjectSettings.globalize_path("res://")
	var ruta_salida_creador: String = OS.get_temp_dir().path_join("pachamama_relay_creador.txt")
	var ruta_salida_invitado: String = OS.get_temp_dir().path_join("pachamama_relay_invitado.txt")
	var ruta_codigo: String = OS.get_temp_dir().path_join("pachamama_relay_codigo.txt")
	for ruta in [ruta_salida_creador, ruta_salida_invitado, ruta_codigo]:
		if FileAccess.file_exists(ruta):
			DirAccess.remove_absolute(ruta)

	var args_comunes: Array = ["--headless", "--path", ruta_proyecto, "--script", "res://red/prueba_lockstep_relay.gd", "--", "--ip_relay=127.0.0.1", "--puerto_relay=%d" % PUERTO_RELAY]
	var pid_creador: int = OS.create_process(godot_bin, args_comunes + ["--crear", "--salida=%s" % ruta_salida_creador, "--codigo_salida=%s" % ruta_codigo])
	var pid_invitado: int = OS.create_process(godot_bin, args_comunes + ["--codigo_desde=%s" % ruta_codigo, "--salida=%s" % ruta_salida_invitado])

	_esperar_verdadero("el proceso creador se pudo lanzar", pid_creador > 0)
	_esperar_verdadero("el proceso invitado se pudo lanzar", pid_invitado > 0)

	var limite: int = Time.get_ticks_msec() + LIMITE_ESPERA_PARTIDA_MS
	while Time.get_ticks_msec() < limite:
		var creador_vivo: bool = pid_creador > 0 and OS.is_process_running(pid_creador)
		var invitado_vivo: bool = pid_invitado > 0 and OS.is_process_running(pid_invitado)
		if not creador_vivo and not invitado_vivo:
			break
		OS.delay_msec(200)

	if pid_creador > 0 and OS.is_process_running(pid_creador):
		OS.kill(pid_creador)
	if pid_invitado > 0 and OS.is_process_running(pid_invitado):
		OS.kill(pid_invitado)
	if pid_relay_real > 0 and OS.is_process_running(pid_relay_real):
		OS.kill(pid_relay_real)

	var resultado_creador: Array = _leer_resultado(ruta_salida_creador)
	var resultado_invitado: Array = _leer_resultado(ruta_salida_invitado)

	_esperar_verdadero("el creador escribio su resultado", not resultado_creador.is_empty())
	_esperar_verdadero("el invitado escribio su resultado", not resultado_invitado.is_empty())

	if not resultado_creador.is_empty() and not resultado_invitado.is_empty():
		_esperar("mismo tick final en creador e invitado", resultado_creador[0], resultado_invitado[0])
		_esperar("mismo ganador en creador e invitado", resultado_creador[1], resultado_invitado[1])
		_esperar_verdadero("hubo al menos un hash de estado", resultado_creador[2] != 0)
		_esperar("mismo ultimo hash de estado en creador e invitado", resultado_creador[2], resultado_invitado[2])
		_esperar("el jugador 0 gano (destruyo el Centro del Ayllu rival)", resultado_creador[1], 0)

	_terminar()

## OS.create_process no permite fijar el directorio de trabajo, asi que en
## vez de "go run ." (que necesita correr desde server/ para encontrar su
## go.mod) se compila una sola vez a un binario de ruta absoluta y se lo
## lanza directo, sin ningun shell de por medio: asi matar el pid que
## devuelve create_process mata exactamente al relay, sin procesos
## intermedios (cmd.exe/go run) que queden huerfanos.
func _lanzar_relay(carpeta_servidor: String) -> int:
	var nombre_binario: String = "pachamama_relay.exe" if OS.get_name() == "Windows" else "pachamama_relay"
	var ruta_binario: String = carpeta_servidor.path_join(nombre_binario)
	if not _compilar_relay(carpeta_servidor, ruta_binario):
		return -1
	return OS.create_process(ruta_binario, ["-puerto=%d" % PUERTO_RELAY])

## "go" a secas puede no estar en el PATH del proceso que corre este test
## (por ejemplo si Go se instalo recien y el proceso actual arranco con un
## PATH viejo): se prueba primero con la ruta default de instalacion en
## Windows y se cae a "go" a secas si no existe.
func _ejecutable_go() -> String:
	var ruta_default: String = "C:/Program Files/Go/bin/go.exe"
	if OS.get_name() == "Windows" and FileAccess.file_exists(ruta_default):
		return ruta_default
	return "go"

func _compilar_relay(carpeta_servidor: String, ruta_binario: String) -> bool:
	var salida: Array = []
	var comando_build: String = "\"%s\" build -o \"%s\" ." % [_ejecutable_go(), ruta_binario]
	var codigo: int
	if OS.get_name() == "Windows":
		codigo = OS.execute("cmd.exe", ["/C", "cd /d \"%s\" && %s" % [carpeta_servidor, comando_build]], salida, true)
	else:
		codigo = OS.execute("/bin/sh", ["-c", "cd \"%s\" && %s" % [carpeta_servidor, comando_build]], salida, true)
	if codigo != 0:
		print("FALLO al compilar el relay: ", salida)
		return false
	return true

func _esperar_puerto_abierto(ip: String, puerto: int, limite_ms: int) -> bool:
	var limite: int = Time.get_ticks_msec() + limite_ms
	while Time.get_ticks_msec() < limite:
		var socket: StreamPeerTCP = StreamPeerTCP.new()
		if socket.connect_to_host(ip, puerto) == OK:
			for intento in range(50):
				socket.poll()
				if socket.get_status() == StreamPeerTCP.STATUS_CONNECTED:
					socket.disconnect_from_host()
					return true
				OS.delay_msec(20)
		OS.delay_msec(100)
	return false

func _terminar() -> void:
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
