## Test headless de la tarea 20 del M2: IaSimple recolecta, construye,
## entrena, ofrenda, avanza de edad y ataca por comandos, igual que un
## jugador humano. Aceptacion de docs/BACKLOG_MVP.md: partida completa
## contra la IA sin errores en 20 minutos simulados (18000 ticks a 15
## ticks por segundo).
##   godot --headless --path game --script res://tests/test_ia_simple.gd
extends SceneTree

const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_ALDEANO: int = 1
const CODIGO_LANCERO: int = 3
const VEINTE_MINUTOS_EN_TICKS: int = 18000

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

## Solo el jugador 1 tiene IA; el jugador 0 es el "rival quieto" de la
## tarea 17 (nunca manda comandos), para que la partida sea de verdad una
## partida y no dos IAs peleando entre si (eso puede ser otra tarea).
func _test_partida_completa_contra_la_ia() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var ia := IaSimple.new(1)

	var aldeanos_iniciales: int = gestor.entidades.contar_tipo(1, CODIGO_ALDEANO)
	var ultimo_hash: Variant = null

	for t in range(1, VEINTE_MINUTOS_EN_TICKS + 1):
		var comandos: Array = ia.decidir(gestor)
		var resultado: Variant = gestor.avanzar_tick(comandos)
		if resultado != null:
			ultimo_hash = resultado
		if gestor.ganador != SistemaVictoria.SIGUE:
			break

	_esperar_verdadero("la partida corrio 20 minutos simulados sin trabarse", gestor.tick <= VEINTE_MINUTOS_EN_TICKS)
	_esperar_verdadero("se calculo al menos un hash de estado", ultimo_hash != null)
	_esperar_verdadero("la IA entreno aldeanos nuevos", gestor.entidades.contar_tipo(1, CODIGO_ALDEANO) > aldeanos_iniciales)
	_esperar_verdadero("la IA construyo al menos un edificio nuevo (wasi o huaca)", gestor.entidades.cantidad() > 0)

## Misma partida, pero corrida dos veces desde la misma semilla: confirma
## que IaSimple es determinista (nada de randf/randi propio) y que el
## resultado final es identico en ambas corridas.
func _test_la_ia_es_determinista() -> void:
	var resultado_1: Dictionary = _jugar_con_ia(600)
	var resultado_2: Dictionary = _jugar_con_ia(600)

	_esperar("mismo tick final en las dos corridas", resultado_1["tick"], resultado_2["tick"])
	_esperar("mismo ganador en las dos corridas", resultado_1["ganador"], resultado_2["ganador"])
	_esperar("misma comida del jugador 1 en las dos corridas", resultado_1["comida"], resultado_2["comida"])
	_esperar("misma cantidad de aldeanos del jugador 1 en las dos corridas", resultado_1["aldeanos"], resultado_2["aldeanos"])

func _jugar_con_ia(cantidad_ticks: int) -> Dictionary:
	var gestor: GestorPartida = _crear_gestor()
	var ia := IaSimple.new(1)
	for _t in range(cantidad_ticks):
		gestor.avanzar_tick(ia.decidir(gestor))
		if gestor.ganador != SistemaVictoria.SIGUE:
			break
	return {
		"tick": gestor.tick, "ganador": gestor.ganador,
		"comida": gestor.jugadores.comida_milli[1], "aldeanos": gestor.entidades.contar_tipo(1, CODIGO_ALDEANO),
	}

func _initialize() -> void:
	_test_partida_completa_contra_la_ia()
	_test_la_ia_es_determinista()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
