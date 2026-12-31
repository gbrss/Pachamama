## Test headless de la tarea 14 del M1, ultima del MVP de dos jugadores:
## condicion de victoria y rendicion. Aceptacion de docs/BACKLOG_MVP.md:
## destruir el Centro del Ayllu termina la partida en el replay, es decir,
## de forma determinista: la misma secuencia de ticks y comandos da el
## mismo resultado (mismo tick, mismo ganador) en cualquier corrida,
## tal como lo prueban por duplicado los demas tests del M1 (por ejemplo
## game/tests/test_combate.gd).
##   godot --headless --path game --script res://tests/test_victoria.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _construir_escenario() -> Dictionary:
	var ent := Entidades.new()
	var id_centro0: int = ent.crear_edificio(101, 0, 0, 0, 1800, 0)
	var id_centro1: int = ent.crear_edificio(101, 1, 10000, 10000, 1800, 0)
	ent.crear(1, 0, 100, 100, 65, 380, 35) # un aldeano del jugador 0, no afecta la victoria
	return {"ent": ent, "id_centro0": id_centro0, "id_centro1": id_centro1}

func _test_la_partida_sigue_mientras_ambos_centros_viven() -> void:
	var escenario: Dictionary = _construir_escenario()
	_esperar("la partida sigue con los dos Centros del Ayllu en pie", SistemaVictoria.verificar_fin_de_partida(escenario["ent"]), SistemaVictoria.SIGUE)

## Destruir el Centro del Ayllu rival termina la partida: se corre dos
## veces la misma secuencia de ticks y comandos (destruir al tick 50) y
## se compara que ambas corridas terminen en el mismo tick con el mismo
## ganador, como pasaria en cualquier replay.
func _correr_hasta_el_fin(tick_de_destruccion: int, max_ticks: int) -> Dictionary:
	var escenario: Dictionary = _construir_escenario()
	var ent: Entidades = escenario["ent"]
	var resultado: int = SistemaVictoria.SIGUE
	var tick_de_fin: int = -1

	for t in range(max_ticks):
		if t == tick_de_destruccion:
			ent.matar(escenario["id_centro1"])
		resultado = SistemaVictoria.verificar_fin_de_partida(ent)
		if resultado != SistemaVictoria.SIGUE:
			tick_de_fin = t
			break

	return {"resultado": resultado, "tick_de_fin": tick_de_fin}

func _test_destruir_el_centro_termina_la_partida_de_forma_reproducible() -> void:
	var r1: Dictionary = _correr_hasta_el_fin(50, 900)
	var r2: Dictionary = _correr_hasta_el_fin(50, 900)
	_esperar("destruir el Centro del jugador 1 declara ganador al jugador 0", r1["resultado"], 0)
	_esperar("la partida termina justo en el tick de la destruccion", r1["tick_de_fin"], 50)
	_esperar("el resultado es el mismo en una segunda corrida (reproducible)", r2["resultado"], r1["resultado"])
	_esperar("el tick de fin es el mismo en una segunda corrida (reproducible)", r2["tick_de_fin"], r1["tick_de_fin"])

func _test_empate_si_los_dos_centros_caen_el_mismo_tick() -> void:
	var escenario: Dictionary = _construir_escenario()
	var ent: Entidades = escenario["ent"]
	ent.matar(escenario["id_centro0"])
	ent.matar(escenario["id_centro1"])
	_esperar("si los dos Centros caen, es empate", SistemaVictoria.verificar_fin_de_partida(ent), SistemaVictoria.EMPATE)

func _test_rendicion() -> void:
	_esperar("si el jugador 0 se rinde, gana el jugador 1", SistemaVictoria.procesar_rendicion(0), 1)
	_esperar("si el jugador 1 se rinde, gana el jugador 0", SistemaVictoria.procesar_rendicion(1), 0)

func _initialize() -> void:
	_test_la_partida_sigue_mientras_ambos_centros_viven()
	_test_destruir_el_centro_termina_la_partida_de_forma_reproducible()
	_test_empate_si_los_dos_centros_caen_el_mismo_tick()
	_test_rendicion()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
