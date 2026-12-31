## Test headless de la tarea 7 del M1: grilla del Valle Andino, rio, isla,
## puentes, huella de la huaca neutral y flow fields. Correr con:
##   godot --headless --path game --script res://tests/test_mapa_flow_field.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _cargar_mapa() -> Mapa:
	var cargado: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")
	if not cargado["ok"]:
		push_error("no se pudo cargar el mapa: %s" % cargado["error"])
	return Mapa.new(cargado["datos"])

func _test_geometria_del_rio() -> void:
	var mapa := _cargar_mapa()
	_esperar("el rio lejos de toda excepcion esta bloqueado", mapa.esta_bloqueada(20, 172), true)
	_esperar("un punto de la isla lejos de la huaca es transitable", mapa.esta_bloqueada(90, 96), false)
	_esperar("el centro del puente noroeste es transitable", mapa.esta_bloqueada(64, 128), false)
	_esperar("el centro del puente sureste es transitable", mapa.esta_bloqueada(128, 64), false)
	_esperar("la huaca neutral bloquea su propia celda central", mapa.esta_bloqueada(96, 96), true)
	_esperar("fuera del mapa cuenta como bloqueado", mapa.esta_bloqueada(-1, 0), true)
	_esperar("las bases de ambos jugadores son transitables", mapa.esta_bloqueada(36, 36) or mapa.esta_bloqueada(156, 156), false)

func _test_flow_field_conecta_las_bases() -> void:
	var mapa := _cargar_mapa()
	var campo := CampoDeFlujo.calcular(mapa, 156, 156)
	_esperar("el destino es alcanzable desde si mismo", campo.alcanzable(156, 156), true)
	_esperar("la base del jugador 1 puede llegar a la base del jugador 2 cruzando el rio", campo.alcanzable(36, 36), true)

func _test_cache_usa_version_de_obstaculos() -> void:
	var mapa := _cargar_mapa()
	var cache := CacheCamposDeFlujo.new(mapa)
	var campo_a := cache.obtener(156, 156)
	var campo_b := cache.obtener(156, 156)
	_esperar("la cache retorna el mismo objeto para la misma version", campo_a, campo_b)

	mapa.ocupar_rectangulo(96, 96, 1, 1) # sube la version de obstaculos
	var campo_c := cache.obtener(156, 156)
	_esperar("la cache recalcula tras subir la version de obstaculos", campo_c == campo_a, false)

func _test_60_unidades_cruzan_sin_atravesar_rio_ni_edificio() -> void:
	var mapa := _cargar_mapa()
	# Un "edificio" de prueba sobre parte de la isla, para probar que el flow
	# field tambien rodea obstaculos genericos, no solo el rio.
	mapa.ocupar_rectangulo(93, 93, 2, 2)

	var destino_gx := 156
	var destino_gy := 156
	var campo := CampoDeFlujo.calcular(mapa, destino_gx, destino_gy)
	_esperar("el destino sigue alcanzable con el edificio de prueba puesto", campo.alcanzable(36, 36), true)

	var ent := Entidades.new()
	var rng := RngXorshift64.new(555)
	const RADIO_UNIDAD_CM: int = 35
	for i in range(60):
		var dx: int = rng.next_range(401) - 200
		var dy: int = rng.next_range(401) - 200
		var x_cm: int = mapa.centro_x_cm(36) + dx
		var y_cm: int = mapa.centro_y_cm(36) + dy
		ent.crear(1, 0, x_cm, y_cm, 100, 380, RADIO_UNIDAD_CM)

	var centro_destino_x: int = mapa.centro_x_cm(destino_gx)
	var centro_destino_y: int = mapa.centro_y_cm(destino_gy)
	var ningun_bloqueo_cruzado: bool = true
	var llegaron: int = 0
	var max_ticks: int = 4000

	for t in range(max_ticks):
		SistemaMovimiento.avanzar(ent, mapa, campo)
		var todas_llegaron := true
		for i in range(ent.cantidad()):
			var gx: int = ent.x[i] / Mapa.CM_POR_CELDA
			var gy: int = ent.y[i] / Mapa.CM_POR_CELDA
			if mapa.esta_bloqueada(gx, gy):
				ningun_bloqueo_cruzado = false
			var offset: Array = SistemaFormacion.offset_por_indice(i, ent.radio_cm[i])
			if ent.x[i] != centro_destino_x + offset[0] or ent.y[i] != centro_destino_y + offset[1]:
				todas_llegaron = false
		if todas_llegaron:
			llegaron = ent.cantidad()
			break

	_esperar("ninguna unidad pisa una celda bloqueada por el rio o el edificio de prueba", ningun_bloqueo_cruzado, true)
	_esperar("las 60 unidades llegan a su puesto de formacion cruzando por la isla o un puente", llegaron, 60)

	var posiciones_unicas: Dictionary = {}
	for i in range(ent.cantidad()):
		posiciones_unicas["%d,%d" % [ent.x[i], ent.y[i]]] = true
	_esperar("las 60 unidades no quedan apiladas en el mismo punto", posiciones_unicas.size(), 60)

func _initialize() -> void:
	_test_geometria_del_rio()
	_test_flow_field_conecta_las_bases()
	_test_cache_usa_version_de_obstaculos()
	_test_60_unidades_cruzan_sin_atravesar_rio_ni_edificio()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
