## Test headless de la tarea 9 del M1: recoleccion, carga en milesimas,
## deposito, andenes, construccion con varios aldeanos y reparacion.
## Los valores esperados estan calculados a mano (ver el commit) usando que
## 900 ticks son exactamente 60 segundos y que las tasas del MVP son
## multiplos de 15 o tienen periodo exacto, asi que no hay arrastre de
## redondeo en el acumulador de milesimas. Correr con:
##   godot --headless --path game --script res://tests/test_economia.gd
extends SceneTree

const TICKS_POR_60_SEGUNDOS: int = 900

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

## Un aldeano trabajando un anden: 650 milli/s de comida, sin viaje ni
## capacidad. 650 * 900 = 585000, exactamente divisible por 15 (900/15=60),
## asi que el acumulador no deja resto: comida tras 60s = 650 * 60 = 39000.
func _test_anden_sin_viaje() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2)
	var id_aldeano: int = ent.crear(1, 0, 0, 0, 65, 0, 35)
	var i: int = ent.indice_de(id_aldeano)

	for _t in range(TICKS_POR_60_SEGUNDOS):
		SistemaRecoleccion.avanzar_anden(ent, i, jugadores, 650)

	_esperar("comida del jugador tras 60s de anden", jugadores.comida_milli[0], 39000)
	_esperar("el anden no deja resto en el acumulador (900 es multiplo de 15)", ent.resto_recoleccion[i], 0)

## Un aldeano recolectando papas: tasa 900 milli/s (multiplo de 15: 60
## milli exactos por tick), capacidad 10000, viaje fijo de 30 ticks.
## Ciclo completo = 167 ticks de recoleccion (166 de 60 + 1 parcial de 40
## para completar exacto 10000) + 30 de viaje = 197 ticks, entrega 10000.
## En 900 ticks caben 4 ciclos completos (4*197=788, entrega 40000) y
## quedan 112 ticks del quinto ciclo, todavia recolectando:
## carga = 112 * 60 = 6720 (no llega a la capacidad, no se agota el nodo).
func _test_recoleccion_nodo_con_viaje() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2)
	var nodos := NodosRecursos.new()
	var id_nodo: int = nodos.crear(301, 125) # papas, igual que game/data/economia_mvp.json

	var id_aldeano: int = ent.crear(1, 0, 0, 0, 65, 0, 35)
	var i: int = ent.indice_de(id_aldeano)
	ent.objetivo_id[i] = id_nodo
	ent.tipo_carga[i] = 301

	for _t in range(TICKS_POR_60_SEGUNDOS):
		SistemaRecoleccion.avanzar_nodo(ent, i, nodos, jugadores, 900, 10000, 30)

	_esperar("comida depositada tras 4 ciclos completos en 60s", jugadores.comida_milli[0], 40000)
	_esperar("carga del aldeano a mitad del quinto ciclo", ent.carga_milesimas[i], 6720)
	_esperar("el aldeano sigue recolectando, no volviendo", ent.estado[i], SistemaRecoleccion.RECOLECTANDO)
	_esperar("el nodo de papas no se agoto (125000 - 46720 > 0)", nodos.agotado(id_nodo), false)

## Dos aldeanos construyendo un Wasi (tiempo_construccion_ticks = 300,
## costo 50 de madera): a 2 aldeanos el bonus es 150% (game/data/
## economia_mvp.json), 1500 milesimas de progreso por tick. 300000 / 1500 =
## 200 ticks exactos para terminar, bien dentro de los 900 de la prueba.
func _test_construccion_con_varios_aldeanos() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 0, 50000, 0) # 50 de madera, el costo del Wasi
	var velocidad_pct_por_aldeano: Array = [100, 150, 200, 250] # game/data/economia_mvp.json

	_esperar("el jugador puede pagar el costo del Wasi", jugadores.gastar(0, Jugadores.MADERA, 50000), true)
	var id_wasi: int = ent.crear_edificio(102, 0, 0, 0, 350, 300)
	var i: int = ent.indice_de(id_wasi)
	_esperar("el wasi arranca sin terminar", ent.construccion_terminada(i), false)

	var tick_de_termino: int = -1
	for t in range(TICKS_POR_60_SEGUNDOS):
		var termino: bool = SistemaConstruccion.avanzar(ent, i, 2, velocidad_pct_por_aldeano)
		if termino and tick_de_termino == -1:
			tick_de_termino = t + 1

	_esperar("el wasi termina exactamente al tick 200 con 2 aldeanos", tick_de_termino, 200)
	_esperar("el wasi queda terminado", ent.construccion_terminada(i), true)
	_esperar("el progreso no se pasa de la meta tras seguir llamando avanzar", ent.progreso_construccion_milli[i], ent.tiempo_construccion_milli[i])
	_esperar("el costo de madera quedo descontado", jugadores.madera_milli[0], 0)

## Un aldeano reparando: 5 de vida por segundo (periodo exacto de 3 ticks,
## 5*3=15), cuesta 1 de madera cada 10 de vida. En 900 ticks (multiplo de
## 3) se reparan exactamente 300 de vida: de 50 a 350 (la vida maxima del
## Wasi), gastando exactamente 30 de madera (300 / 10).
func _test_reparacion() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 0, 250000, 0) # 250 de madera, como el inicio del MVP
	var id_wasi: int = ent.crear_edificio(102, 0, 0, 0, 350, 0) # ya construido
	var i: int = ent.indice_de(id_wasi)
	ent.vida[i] = 50 # dañado

	for _t in range(TICKS_POR_60_SEGUNDOS):
		SistemaReparacion.avanzar(ent, i, jugadores, 1, 5, 10)

	_esperar("la vida llega exactamente al maximo tras 60s", ent.vida[i], 350)
	_esperar("se gastaron exactamente 30 de madera (300 de vida / 10)", jugadores.madera_milli[0], 250000 - 30000)
	_esperar("no se sigue gastando madera una vez en el maximo", ent.vida[i] >= ent.vida_maxima[i], true)

func _initialize() -> void:
	_test_anden_sin_viaje()
	_test_recoleccion_nodo_con_viaje()
	_test_construccion_con_varios_aldeanos()
	_test_reparacion()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
