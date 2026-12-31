## Test headless de la tarea 8 del M1: separacion local y formacion simple
## al llegar, para que las unidades no se apilen en un punto. Correr con:
##   godot --headless --path game --script res://tests/test_separacion_formacion.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _test_separacion_resuelve_superposicion_exacta() -> void:
	var ent := Entidades.new()
	ent.crear(1, 0, 1000, 1000, 100, 0, 35)
	ent.crear(1, 0, 1000, 1000, 100, 0, 35)
	_esperar("las dos entidades arrancan exactamente superpuestas", ent.x[0] == ent.x[1] and ent.y[0] == ent.y[1], true)

	for _t in range(50):
		SistemaSeparacion.separar_todas(ent)

	var dx: int = ent.x[0] - ent.x[1]
	var dy: int = ent.y[0] - ent.y[1]
	var dist2: int = dx * dx + dy * dy
	var radio_suma: int = ent.radio_cm[0] + ent.radio_cm[1]
	_esperar("tras separar ya no se superponen", dist2 >= radio_suma * radio_suma, true)

func _test_separacion_resuelve_grupo_apilado() -> void:
	# 20 entidades creadas todas en el mismo punto exacto: ninguna debe
	# quedar apilada con otra tras separar varias veces.
	var ent := Entidades.new()
	for _i in range(20):
		ent.crear(1, 0, 5000, 5000, 100, 0, 35)

	for _t in range(200):
		SistemaSeparacion.separar_todas(ent)

	var ninguna_superpuesta: bool = true
	for i in range(ent.cantidad()):
		for j in range(i + 1, ent.cantidad()):
			var dx: int = ent.x[i] - ent.x[j]
			var dy: int = ent.y[i] - ent.y[j]
			var dist2: int = dx * dx + dy * dy
			var radio_suma: int = ent.radio_cm[i] + ent.radio_cm[j]
			if dist2 < radio_suma * radio_suma:
				ninguna_superpuesta = false
	_esperar("ninguna de las 20 entidades apiladas queda superpuesta con otra", ninguna_superpuesta, true)

func _test_formacion_da_puestos_distintos() -> void:
	var vistos: Dictionary = {}
	for i in range(60):
		var offset: Array = SistemaFormacion.offset_por_indice(i, 35)
		var clave: String = "%d,%d" % [offset[0], offset[1]]
		vistos[clave] = true
	_esperar("los 60 puestos de formacion son todos distintos", vistos.size(), 60)

func _initialize() -> void:
	_test_separacion_resuelve_superposicion_exacta()
	_test_separacion_resuelve_grupo_apilado()
	_test_formacion_da_puestos_distintos()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
