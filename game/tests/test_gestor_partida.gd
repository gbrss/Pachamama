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

const CODIGO_ALDEANO: int = 1
const CODIGO_WASI: int = 102
const CODIGO_HUACA: int = 106

func _crear_gestor(poblar_economia: bool = false) -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var gestor := GestorPartida.new(12345, datos_mapa, datos_unidades, datos_edificios, datos_economia)
	if poblar_economia:
		gestor.poblar_recursos_del_mapa(datos_mapa)
	return gestor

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

## Tarea pedida por el usuario: recoleccion, construccion, entrenamiento,
## avance de edad y ofrenda conectados a GestorPartida. Cubre los cinco en
## una sola partida para no repetir el armado de escenario.
func _test_economia_conectada() -> void:
	var gestor: GestorPartida = _crear_gestor(true)
	gestor.fijar_recursos_iniciales(0, 1000000, 1000000, 1000000, 100)

	var id_centro: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, 3600, 3600)
	var id_huaca: int = gestor.crear_edificio_terminado(CODIGO_HUACA, 0, 5600, 3600)

	var id_nodo: int = gestor.nodos.id[0]
	var pos_nodo: Vector2i = gestor._posicion_nodo[id_nodo]
	var id_aldeano_recolector: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, pos_nodo.x, pos_nodo.y)

	var id_aldeano_constructor: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, 4600, 3600)
	var id_aldeano_ofrendante: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, 5600, 3600)

	var comida_antes: int = gestor.jugadores.comida_milli[0]
	var madera_antes: int = gestor.jugadores.madera_milli[0]

	var comandos: Array = [
		{"player": 0, "seq": 0, "type": Comandos.GATHER, "units": [id_aldeano_recolector], "target": id_nodo},
		{"player": 0, "seq": 1, "type": Comandos.BUILD, "units": [id_aldeano_constructor], "tipo_edificio": CODIGO_WASI, "x": 4600, "y": 3600},
		{"player": 0, "seq": 2, "type": Comandos.TRAIN, "building": id_centro, "unidad_codigo": CODIGO_ALDEANO},
		{"player": 0, "seq": 3, "type": Comandos.RESEARCH_AGE, "dios_elegido": "illapa"},
		{"player": 0, "seq": 4, "type": Comandos.OFFER, "units": [id_aldeano_ofrendante], "target": id_huaca},
	]

	var cantidad_aldeanos_antes: int = gestor.entidades.contar_tipo(0, CODIGO_ALDEANO)
	var id_wasi: int = -1

	for t in range(1, 951):
		var c: Array = comandos if t == 1 else []
		gestor.avanzar_tick(c)
		if id_wasi == -1:
			for i in range(gestor.entidades.cantidad()):
				if gestor.entidades.tipo[i] == CODIGO_WASI and gestor.entidades.dueño[i] == 0:
					id_wasi = gestor.entidades.id[i]
					break

	_esperar_verdadero("la recoleccion aumento la comida o la madera del jugador", gestor.jugadores.comida_milli[0] > comida_antes or gestor.jugadores.madera_milli[0] != madera_antes)
	_esperar_verdadero("se creo el wasi en construccion", id_wasi != -1)
	_esperar_verdadero("el wasi termino de construirse con un aldeano asignado", id_wasi != -1 and gestor.entidades.construccion_terminada(gestor.entidades.indice_de(id_wasi)))
	_esperar_verdadero("se entreno un aldeano nuevo en el centro del ayllu", gestor.entidades.contar_tipo(0, CODIGO_ALDEANO) > cantidad_aldeanos_antes)
	_esperar("el jugador avanzo a la edad clasica", gestor.jugadores.edad[0], Jugadores.EDAD_CLASICA)
	_esperar_verdadero("la ofrenda genero favor", gestor.jugadores.favor[0] > 0)

func _initialize() -> void:
	_test_partida_completa_contra_rival_quieto()
	_test_comandos_del_rival_nunca_se_emiten()
	_test_rendicion_termina_la_partida()
	_test_economia_conectada()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
