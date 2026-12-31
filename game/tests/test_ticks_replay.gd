## Test headless del bucle de ticks, comandos canonicos y replay en memoria.
## Correr con:
##   godot --headless --path game --script res://tests/test_ticks_replay.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

## Genera un escenario determinista de comandos de prueba para n_ticks, con
## algunos comandos invalidos a proposito (unidades desordenadas o tipo
## desconocido) intercalados.
func _generar_escenario(semilla_escenario: int, n_ticks: int) -> Array:
	var rng := RngXorshift64.new(semilla_escenario)
	var comandos_por_tick: Array = []
	for t in range(1, n_ticks + 1):
		var comandos: Array = []
		var n_comandos: int = rng.next_range(3)
		for i in range(n_comandos):
			var jugador: int = rng.next_range(2)
			var tipo: int = Comandos.TIPOS_VALIDOS[rng.next_range(Comandos.TIPOS_VALIDOS.size())]
			var comando: Dictionary = {"tick": t, "player": jugador, "seq": i, "type": tipo}
			if tipo == Comandos.MOVE or tipo == Comandos.ATTACK_MOVE:
				comando["units"] = [1, 2, 3]
				comando["x"] = 9600
				comando["y"] = 8400
			comandos.append(comando)
		if t % 37 == 0:
			comandos.append({"tick": t, "player": 0, "seq": 99, "type": Comandos.MOVE, "units": [3, 1, 2], "x": 0, "y": 0})
		if t % 53 == 0:
			comandos.append({"tick": t, "player": 1, "seq": 98, "type": 999})
		comandos_por_tick.append(comandos)
	return comandos_por_tick

func _test_replay_900_ticks() -> void:
	var escenario: Array = _generar_escenario(777, 900)

	var sim_vivo := Simulacion.new(42)
	var replay := Replay.new(42)
	var hashes_vivo: Array[int] = []
	for comandos in escenario:
		replay.grabar_tick(comandos)
		var h = sim_vivo.avanzar_tick(comandos)
		if h != null:
			hashes_vivo.append(h)

	_esperar("se grabaron 900 ticks", replay.comandos_por_tick.size(), 900)
	_esperar("hay un hash cada 15 ticks", hashes_vivo.size(), 60)

	var hashes_replay: Array[int] = replay.reproducir()
	_esperar("el replay produce la misma cantidad de hashes", hashes_replay.size(), hashes_vivo.size())
	for i in range(hashes_vivo.size()):
		_esperar("hash del tick %d coincide entre corrida y replay" % ((i + 1) * 15), hashes_replay[i], hashes_vivo[i])

func _test_comando_invalido_se_ignora() -> void:
	var comando_desordenado: Dictionary = {"tick": 1, "player": 0, "seq": 0, "type": Comandos.MOVE, "units": [5, 1]}
	_esperar("comando con unidades desordenadas es invalido", Comandos.es_valido(comando_desordenado), false)

	var comando_tipo_desconocido: Dictionary = {"tick": 1, "player": 0, "seq": 0, "type": 12345}
	_esperar("comando con tipo desconocido es invalido", Comandos.es_valido(comando_tipo_desconocido), false)

	var comando_duplicado: Dictionary = {"tick": 1, "player": 0, "seq": 0, "type": Comandos.MOVE, "units": [1, 1, 2]}
	_esperar("comando con unidades duplicadas es invalido", Comandos.es_valido(comando_duplicado), false)

	var sim_con_invalido := Simulacion.new(5)
	var sim_sin_nada := Simulacion.new(5)
	sim_con_invalido.avanzar_tick([comando_desordenado])
	sim_sin_nada.avanzar_tick([])
	_esperar("el comando invalido no cambia el proximo id de entidad", sim_con_invalido.proximo_id_entidad, sim_sin_nada.proximo_id_entidad)
	_esperar("el comando invalido no consume el rng", sim_con_invalido.rng.estado, sim_sin_nada.rng.estado)
	_esperar("el comando invalido no cambia el tick de forma distinta", sim_con_invalido.tick, sim_sin_nada.tick)

	var sim_otra_corrida := Simulacion.new(5)
	sim_otra_corrida.avanzar_tick([comando_desordenado])
	_esperar("el comando invalido se ignora igual en dos corridas separadas", sim_otra_corrida.rng.estado, sim_con_invalido.rng.estado)

func _initialize() -> void:
	_test_replay_900_ticks()
	_test_comando_invalido_se_ignora()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
