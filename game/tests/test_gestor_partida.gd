## Test headless de la tarea 17 del M2, primer paso: GestorPartida conecta
## comandos, entidades y el pipeline de 10 pasos de docs/ARQUITECTURA.md.
## Juega una partida completa por comandos (sin mouse: eso es el paso
## siguiente de la tarea 17) contra un rival quieto, hasta que gana el
## jugador 0, y confirma que un jugador que nunca manda comandos no rompe
## nada.
##   godot --headless --path game --script res://tests/test_gestor_partida.gd
extends SceneTree

const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_LANCERO: int = 3
const MAXIMO_TICKS: int = 2000

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _esperar_verdadero(nombre: String, condicion: bool) -> void:
	_esperar(nombre, condicion, true)

func _crear_gestor() -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	return GestorPartida.new(12345, datos_mapa, datos_unidades, datos_edificios)

func _test_partida_completa_contra_rival_quieto() -> void:
	var gestor: GestorPartida = _crear_gestor()

	var id_centro_jugador0: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	var id_centro_jugador1: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)

	var ids_lanceros: Array = []
	for i in range(6):
		ids_lanceros.append(gestor.crear_unidad(CODIGO_LANCERO, 0, 15600 + i * 50, 15700))

	# Un solo ATTACK_TARGET alcanza: cada tick, el paso 5 ("adquisicion de
	# objetivos") persigue el objetivo vivo y el paso 6 ataca si esta en
	# rango, sin volver a emitir la orden.
	var comandos_tick_1: Array = [{
		"player": 0, "seq": 0, "type": Comandos.ATTACK_TARGET,
		"units": ids_lanceros, "target": id_centro_jugador1,
	}]

	var tick_de_victoria: int = -1
	for t in range(1, MAXIMO_TICKS + 1):
		var comandos_de_este_tick: Array = comandos_tick_1 if t == 1 else []
		gestor.avanzar_tick(comandos_de_este_tick)
		if gestor.ganador != SistemaVictoria.SIGUE:
			tick_de_victoria = t
			break

	_esperar_verdadero("la partida termina antes de %d ticks" % MAXIMO_TICKS, tick_de_victoria != -1)
	_esperar("el jugador 0 gana (destruyo el centro del ayllu rival)", gestor.ganador, 0)
	_esperar_verdadero("el centro del ayllu del jugador 1 queda destruido", not gestor.entidades.existe(id_centro_jugador1))
	_esperar_verdadero("el centro del ayllu del jugador 0 sigue en pie", gestor.entidades.existe(id_centro_jugador0))

## El jugador 1 es el "rival quieto" de la aceptacion de la tarea 17: nunca
## recibe ni emite comandos. Confirma que un arreglo de comandos vacio
## tick a tick no rompe nada mientras el jugador 0 se acerca.
func _test_comandos_del_rival_nunca_se_emiten() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	var id_centro_jugador1: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)
	var id_lancero: int = gestor.crear_unidad(CODIGO_LANCERO, 0, 3700, 3700)

	gestor.avanzar_tick([{
		"player": 0, "seq": 0, "type": Comandos.MOVE,
		"units": [id_lancero], "x": 15600, "y": 15600,
	}])
	for _t in range(50):
		gestor.avanzar_tick([])

	_esperar("sin comandos del rival la partida sigue", gestor.ganador, SistemaVictoria.SIGUE)
	_esperar_verdadero("el centro del jugador 1 sigue intacto", gestor.entidades.existe(id_centro_jugador1))
	_esperar_verdadero("el lancero avanzo hacia el objetivo", gestor.entidades.x[gestor.entidades.indice_de(id_lancero)] > 3700)

func _test_rendicion_termina_la_partida() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 15600, 15600)

	gestor.avanzar_tick([{"player": 1, "seq": 0, "type": Comandos.SURRENDER}])

	_esperar("si el jugador 1 se rinde, gana el jugador 0", gestor.ganador, 0)

func _initialize() -> void:
	_test_partida_completa_contra_rival_quieto()
	_test_comandos_del_rival_nunca_se_emiten()
	_test_rendicion_termina_la_partida()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
