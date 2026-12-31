## Test headless de los vectores de docs/ESPECIFICACION_SIM.md para el RNG
## xorshift64 y el hash FNV-1a. Correr con:
##   godot --headless --path game --script res://tests/test_rng_hash.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _test_rng_semilla_1() -> void:
	var rng := RngXorshift64.new(1)
	var esperados: Array[int] = [
		1082269761, 1152992998833853505, -7269227409276787159,
		-768720241707614171, -8787613929710185883, -670945072575735807,
		-6753709453369041295, -4166779903597258483, 9024654201992055039,
		8332670729032836398,
	]
	var rangos_esperados: Array[int] = [0, 2, 99, 67, 88, 22, 76, 49, 46, 89]
	var rng_rango := RngXorshift64.new(1)
	for i in range(10):
		_esperar("rng semilla 1 valor #%d" % (i + 1), rng.next(), esperados[i])
		_esperar("rng semilla 1 next_range(100) #%d" % (i + 1), rng_rango.next_range(100), rangos_esperados[i])

func _test_rng_semilla_12345() -> void:
	var rng := RngXorshift64.new(12345)
	_esperar("rng semilla 12345 primer valor", rng.next(), 13289605635609)

	var rng_rango := RngXorshift64.new(12345)
	var rangos_esperados: Array[int] = [94, 44, 46, 66, 40]
	for i in range(5):
		_esperar("rng semilla 12345 next_range(100) #%d" % (i + 1), rng_rango.next_range(100), rangos_esperados[i])

func _test_rng_semilla_cero() -> void:
	# Semilla 0 esta prohibida: se reemplaza por 0x9E3779B97F4A7C15.
	var rng_cero := RngXorshift64.new(0)
	var rng_constante := RngXorshift64.new(-7046029254386353131)
	_esperar("rng semilla 0 usa la constante de reemplazo", rng_cero.estado, rng_constante.estado)
	_esperar("rng semilla 0 primer valor", rng_cero.next(), rng_constante.next())

func _test_hash_bytes() -> void:
	_esperar("hash vacio", HashFnv1a.inicio(), -3750763034362895579)
	_esperar("hash 'a'", HashFnv1a.con_texto(HashFnv1a.inicio(), "a"), -5808556873153909620)
	_esperar("hash 'foobar'", HashFnv1a.con_texto(HashFnv1a.inicio(), "foobar"), -8821353812377114648)
	_esperar("hash 'PACHAMAMA'", HashFnv1a.con_texto(HashFnv1a.inicio(), "PACHAMAMA"), 6169457796255543036)

func _test_hash_enteros() -> void:
	var valores: Array[int] = [900, 1082269761, 1, 9600, 8400, 110]
	var h: int = HashFnv1a.inicio()
	for v in valores:
		h = HashFnv1a.con_entero(h, v)
	_esperar("hash secuencia de enteros", h, 5835240414622851887)

func _initialize() -> void:
	_test_rng_semilla_1()
	_test_rng_semilla_12345()
	_test_rng_semilla_cero()
	_test_hash_bytes()
	_test_hash_enteros()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
