## Test headless de integracion de la huaca neutral (docs/DECISIONES.md
## D39): SistemaHuacaNeutral (tarea 12 del M1) ya tenia tests aislados,
## pero GestorPartida.avanzar_tick() nunca lo llamaba, asi que en una
## partida real la huaca neutral nunca cambiaba de dueño. Este test corre
## una partida de verdad (mapa real, con game/data/mapa_valle_andino.json
## "huaca_neutral" en (96, 96)) y confirma que la captura y el tributo
## funcionan de punta a punta.
##   godot --headless --path game --script res://tests/test_huaca_neutral_integracion.gd
extends SceneTree

const CODIGO_ALDEANO: int = 1
const CODIGO_CENTRO_AYLLU: int = 101

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _crear_gestor() -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var gestor := GestorPartida.new(12345, datos_mapa, datos_unidades, datos_edificios, datos_economia)
	gestor.poblar_recursos_del_mapa(datos_mapa)
	return gestor

## Centro de la huaca neutral en game/data/mapa_valle_andino.json: (96, 96) m.
const CENTRO_HUACA_X_CM: int = 9600
const CENTRO_HUACA_Y_CM: int = 9600

func _test_jugador_0_captura_la_huaca_sin_rival() -> void:
	var gestor: GestorPartida = _crear_gestor()
	_esperar("arranca sin dueño", gestor.huaca_neutral_progreso, 0)
	gestor.crear_unidad(CODIGO_ALDEANO, 0, CENTRO_HUACA_X_CM, CENTRO_HUACA_Y_CM)

	# docs/MAPA_VALLE_ANDINO.md: "33 segundos" para darla vuelta completa
	# si estaba neutral, con 3 unidades (1 punto/seg c/u); con 1 unidad son
	# unos 100 segundos = 1500 ticks para ir de 0 a 100.
	for _t in range(1500):
		gestor.avanzar_tick([])
	_esperar("el jugador 0 termina controlando la huaca neutral", gestor.huaca_neutral_progreso, 100)

func _test_los_edificios_no_capturan() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 0, CENTRO_HUACA_X_CM, CENTRO_HUACA_Y_CM)
	for _t in range(300):
		gestor.avanzar_tick([])
	_esperar("un edificio dentro del radio no mueve el progreso", gestor.huaca_neutral_progreso, 0)

func _test_el_favor_y_el_ayni_suben_solo_mientras_hay_dueño() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var favor_antes: int = gestor.jugadores.favor[0]
	gestor.crear_unidad(CODIGO_ALDEANO, 0, CENTRO_HUACA_X_CM, CENTRO_HUACA_Y_CM)
	for _t in range(75):
		gestor.avanzar_tick([]) # todavia sin dueño (progreso < 100): 1 unidad sola, 75 ticks = 5s.
	_esperar("sin dueño todavia, el favor no sube", gestor.jugadores.favor[0], favor_antes)

	for _t in range(1500):
		gestor.avanzar_tick([]) # ahora si, llega a dueño 0 y tributa.
	_esperar("con la huaca capturada, el jugador 0 gana favor", gestor.jugadores.favor[0] > favor_antes, true)

func _test_enfrentados_el_progreso_se_congela() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_unidad(CODIGO_ALDEANO, 0, CENTRO_HUACA_X_CM, CENTRO_HUACA_Y_CM)
	gestor.crear_unidad(CODIGO_ALDEANO, 1, CENTRO_HUACA_X_CM, CENTRO_HUACA_Y_CM)
	for _t in range(300):
		gestor.avanzar_tick([])
	_esperar("con un defensor de cada lado, el progreso no se mueve", gestor.huaca_neutral_progreso, 0)

func _initialize() -> void:
	_test_jugador_0_captura_la_huaca_sin_rival()
	_test_los_edificios_no_capturan()
	_test_el_favor_y_el_ayni_suben_solo_mientras_hay_dueño()
	_test_enfrentados_el_progreso_se_congela()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
