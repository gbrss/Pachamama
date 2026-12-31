## Test headless de la tarea 12 del M1: ofrendas, favor, ayni, captura de
## la huaca neutral y avance de edad con eleccion de dios menor.
## Aceptacion de docs/BACKLOG_MVP.md: test del ciclo completo de ofrenda,
## de la captura y del avance, incluyendo cancelar el avance.
##   godot --headless --path game --script res://tests/test_ofrenda_ayni_huaca.gd
extends SceneTree

var fallos: int = 0

const FAVOR_POR_ALDEANO: Array = [2, 2, 1, 1]

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

## docs/BALANCE_MVP.md: "con un aldeano son 12 de favor por minuto; con
## cuatro, 36." Un minuto son 900 ticks = 6 ciclos de 150 ticks.
func _test_ciclo_de_ofrenda() -> void:
	var jugadores := Jugadores.new(2, 250000)
	var contador: int = 0
	for _t in range(900):
		var r: Dictionary = SistemaOfrenda.avanzar_ciclo(contador, 1, jugadores, 0, 150, 10, FAVOR_POR_ALDEANO, 2, 100, 100)
		contador = r["contador_ticks"]
	_esperar("1 aldeano ofrendando 60s da 12 de favor", jugadores.favor[0], 12)
	_esperar("1 aldeano ofrendando 60s da 12 de ayni (2 por ciclo x 6)", jugadores.ayni[0], 12)
	_esperar("se gasto 60 de comida (10 por ciclo x 6)", jugadores.comida_milli[0], 250000 - 60000)

	var jugadores4 := Jugadores.new(2, 250000)
	contador = 0
	for _t in range(900):
		var r: Dictionary = SistemaOfrenda.avanzar_ciclo(contador, 4, jugadores4, 0, 150, 10, FAVOR_POR_ALDEANO, 2, 100, 100)
		contador = r["contador_ticks"]
	_esperar("4 aldeanos ofrendando 60s dan 36 de favor", jugadores4.favor[0], 36)
	_esperar("se gasto 240 de comida (10 por aldeano x 4 x 6 ciclos)", jugadores4.comida_milli[0], 250000 - 240000)

func _test_favor_no_pasa_el_tope() -> void:
	var jugadores := Jugadores.new(2, 10000000)
	var contador: int = 0
	# Muchos ciclos con 4 aldeanos para forzar el tope de 100 de favor.
	for _t in range(150 * 20):
		var r: Dictionary = SistemaOfrenda.avanzar_ciclo(contador, 4, jugadores, 0, 150, 10, FAVOR_POR_ALDEANO, 2, 100, 100)
		contador = r["contador_ticks"]
	_esperar("el favor no pasa de 100", jugadores.favor[0], 100)

func _test_niveles_de_ayni() -> void:
	var niveles: Array = [
		{"id": "dormida", "desde": 0, "hasta": 24},
		{"id": "atenta", "desde": 25, "hasta": 59, "anden_pct": 10},
		{"id": "generosa", "desde": 60, "hasta": 100, "anden_pct": 20, "descuento_poderes_pct": 20},
	]
	_esperar("ayni 0 es tierra dormida, sin bonus de anden", SistemaAyni.anden_pct_de(0, niveles), 0)
	_esperar("ayni 24 sigue dormida", SistemaAyni.anden_pct_de(24, niveles), 0)
	_esperar("ayni 25 es tierra atenta, anden +10%", SistemaAyni.anden_pct_de(25, niveles), 10)
	_esperar("ayni 59 sigue atenta", SistemaAyni.anden_pct_de(59, niveles), 10)
	_esperar("ayni 60 es tierra generosa, anden +20%", SistemaAyni.anden_pct_de(60, niveles), 20)
	_esperar("tierra generosa da 20% de descuento en poderes", SistemaAyni.descuento_poderes_pct_de(60, niveles), 20)
	_esperar("tierra atenta no da descuento en poderes", SistemaAyni.descuento_poderes_pct_de(25, niveles), 0)

func _test_captura_de_huaca_neutral() -> void:
	var progreso: int = 0
	var resto: int = 0
	var ticks: int = 0
	# 2 unidades del jugador 0 presentes, ninguna del 1: el progreso sube
	# hasta que el jugador 0 la controla.
	while SistemaHuacaNeutral.dueño_de(progreso, 100) == -1 and ticks < 10000:
		var r: Dictionary = SistemaHuacaNeutral.avanzar_captura(progreso, resto, 2, 0, 3, 1, 100)
		progreso = r["progreso"]
		resto = r["resto"]
		ticks += 1
	_esperar("el jugador 0 termina controlando la huaca neutral", SistemaHuacaNeutral.dueño_de(progreso, 100), 0)
	_esperar("el progreso de captura no pasa de 100", progreso, 100)

	# Mas unidades del jugador 1 revierten la captura: el signo cambia.
	for _t in range(2000):
		var r: Dictionary = SistemaHuacaNeutral.avanzar_captura(progreso, resto, 0, 2, 3, 1, 100)
		progreso = r["progreso"]
		resto = r["resto"]
	_esperar("el jugador 1 revierte la captura", SistemaHuacaNeutral.dueño_de(progreso, 100), 1)

	# Tributo: cada 75 ticks da 1 de favor, cada 150 ticks 1 de ayni, a
	# quien controla la huaca.
	var jugadores := Jugadores.new(2)
	var contador_favor: int = 0
	var contador_ayni: int = 0
	for _t in range(150):
		var r: Dictionary = SistemaHuacaNeutral.avanzar_tributo(contador_favor, contador_ayni, 1, jugadores, 75, 1, 150, 1, 100, 100)
		contador_favor = r["contador_favor"]
		contador_ayni = r["contador_ayni"]
	_esperar("en 150 ticks el dueño gano 2 de favor (cada 75 ticks)", jugadores.favor[1], 2)
	_esperar("en 150 ticks el dueño gano 1 de ayni (cada 150 ticks)", jugadores.ayni[1], 1)
	_esperar("el otro jugador no recibe nada", jugadores.favor[0], 0)

func _test_avance_de_edad_completo() -> void:
	var jugadores := Jugadores.new(2, 500000)
	var proceso: Dictionary = SistemaAvanceEdad.iniciar(jugadores, 0, 400000, 900, true, "apu")
	_esperar("el avance arranca con huaca propia terminada", proceso["ok"], true)
	_esperar("se cobran los 400 de comida al iniciar", jugadores.comida_milli[0], 500000 - 400000)

	for _t in range(900):
		proceso = SistemaAvanceEdad.avanzar(proceso, jugadores, 0)
	_esperar("tras 900 ticks (60s) el jugador queda en Edad Clasica", jugadores.edad[0], Jugadores.EDAD_CLASICA)
	_esperar("el proceso queda marcado como terminado", proceso["terminado"], true)
	_esperar("el dios elegido queda registrado", proceso["dios_elegido"], "apu")

func _test_avance_de_edad_se_ignora_sin_huaca() -> void:
	var jugadores := Jugadores.new(2, 500000)
	var proceso: Dictionary = SistemaAvanceEdad.iniciar(jugadores, 0, 400000, 900, false, "apu")
	_esperar("sin huaca propia terminada, el avance no arranca", proceso["ok"], false)
	_esperar("no se cobra nada si no arranca", jugadores.comida_milli[0], 500000)

func _test_cancelar_avance_devuelve_la_mitad() -> void:
	var jugadores := Jugadores.new(2, 500000)
	var proceso: Dictionary = SistemaAvanceEdad.iniciar(jugadores, 0, 400000, 900, true, "chaska")
	for _t in range(100):
		proceso = SistemaAvanceEdad.avanzar(proceso, jugadores, 0)
	_esperar("el avance sigue en Edad Arcaica a mitad de camino", jugadores.edad[0], Jugadores.EDAD_ARCAICA)

	SistemaAvanceEdad.cancelar(proceso, jugadores, 0, 50)
	_esperar("al cancelar se devuelve la mitad de la comida pagada (200 de 400)", jugadores.comida_milli[0], 500000 - 400000 + 200000)
	_esperar("cancelar no hace subir de edad", jugadores.edad[0], Jugadores.EDAD_ARCAICA)

func _initialize() -> void:
	_test_ciclo_de_ofrenda()
	_test_favor_no_pasa_el_tope()
	_test_niveles_de_ayni()
	_test_captura_de_huaca_neutral()
	_test_avance_de_edad_completo()
	_test_avance_de_edad_se_ignora_sin_huaca()
	_test_cancelar_avance_devuelve_la_mitad()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
