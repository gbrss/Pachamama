## Test headless de IaSimple contra otra IaSimple (docs/DECISIONES.md
## D40/D43): el playtest simulado de la tarea 30 encontro que ningun
## jugador llegaba nunca a la Edad Clasica contra otra IA, solo contra el
## "rival quieto" de test_ia_simple.gd. Causas reales, todas corregidas
## en el mismo commit:
##   1. GestorPartida.poblar_recursos_del_mapa() creaba un solo nodo por
##      cluster, ignorando "nodos" y "radio_m": el mapa tenia 16 nodos de
##      verdad en vez de los ~140 que describe docs/MAPA_VALLE_ANDINO.md,
##      y con dos economias activas se agotaba del todo en minutos.
##   2. IaSimple._ofrendar() gastaba comida sin limite, compitiendo para
##      siempre con ahorrar los 400 del avance de edad.
##   3. IaSimple.decidir() llamaba a _recolectar() antes que a
##      _construir(): con nodos de sobra (tras el arreglo 1) todo
##      aldeano libre encontraba nodo antes de que _construir() pudiera
##      sacar uno para el wasi, asi que nunca se construia nada.
##   godot --headless --path game --script res://tests/test_ia_vs_ia.gd
extends SceneTree

const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_ALDEANO: int = 1
const CODIGO_HUACA: int = 106
const CODIGO_WASI: int = 103
const TREINTA_MINUTOS_EN_TICKS: int = 27000

var fallos: int = 0

func _esperar_verdadero(nombre: String, condicion: bool) -> void:
	if not condicion:
		fallos += 1
		print("FALLO %s" % nombre)
	else:
		print("ok %s" % nombre)

func _crear_gestor() -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var gestor := GestorPartida.new(12345, datos_mapa, datos_unidades, datos_edificios, datos_economia)
	gestor.poblar_recursos_del_mapa(datos_mapa)
	var inicio: Dictionary = datos_economia["inicio"]
	for jugador in range(2):
		gestor.fijar_recursos_iniciales(jugador, int(inicio["comida"]) * 1000, int(inicio["madera"]) * 1000, int(inicio["oro"]) * 1000, int(inicio["poblacion_maxima"]))
	for base in datos_mapa["bases"]:
		var jugador: int = int(base["jugador"])
		var centro: Array = base["centro_ayllu_m"]
		gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, jugador, int(centro[0]) * 100, int(centro[1]) * 100)
		for pos_aldeano in base["aldeanos_m"]:
			gestor.crear_unidad(CODIGO_ALDEANO, jugador, int(pos_aldeano[0]) * 100, int(pos_aldeano[1]) * 100)
	return gestor

func _test_poblar_recursos_crea_todos_los_nodos_de_cada_cluster() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var esperados: int = 0
	for cluster in datos_mapa["clusters_recursos"]:
		esperados += int(cluster.get("nodos", 1))
	_esperar_verdadero("se crea un nodo por cada uno que describe el cluster (no uno por cluster)", gestor.nodos.id.size() == esperados)

func _test_dos_ia_llegan_a_la_edad_clasica() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var ia0 := IaSimple.new(0)
	var ia1 := IaSimple.new(1)
	var clasica0: bool = false
	var clasica1: bool = false
	for _t in range(1, TREINTA_MINUTOS_EN_TICKS + 1):
		var comandos: Array = []
		comandos.append_array(ia0.decidir(gestor))
		comandos.append_array(ia1.decidir(gestor))
		gestor.avanzar_tick(comandos)
		if gestor.jugadores.edad[0] == Jugadores.EDAD_CLASICA:
			clasica0 = true
		if gestor.jugadores.edad[1] == Jugadores.EDAD_CLASICA:
			clasica1 = true
		if gestor.ganador != SistemaVictoria.SIGUE:
			break
	_esperar_verdadero("el jugador 0 llega a la Edad Clasica (o gana antes)", clasica0 or gestor.ganador == 0)
	_esperar_verdadero("el jugador 1 llega a la Edad Clasica (o gana antes)", clasica1 or gestor.ganador == 1)

func _initialize() -> void:
	_test_poblar_recursos_crea_todos_los_nodos_de_cada_cluster()
	_test_dos_ia_llegan_a_la_edad_clasica()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
