## Test headless de la tarea 6 del M1: entidades en arreglos paralelos sin
## reutilizar ids, y carga de datos JSON a enteros con validacion. Correr con:
##   godot --headless --path game --script res://tests/test_entidades_datos.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _test_crear_y_matar_sin_reutilizar_ids() -> void:
	var ent := Entidades.new()
	var ids: Array[int] = []
	for i in range(5):
		ids.append(ent.crear(1, 0, 0, 0, 100, 380, 35))
	_esperar("se crean 5 entidades con ids 1..5", ids, [1, 2, 3, 4, 5])
	_esperar("cantidad tras crear", ent.cantidad(), 5)

	_esperar("matar id existente retorna true", ent.matar(3), true)
	_esperar("cantidad tras matar", ent.cantidad(), 4)
	_esperar("el id muerto ya no existe", ent.existe(3), false)
	_esperar("los ids restantes siguen ordenados y sin el muerto", Array(ent.id), [1, 2, 4, 5])

	_esperar("matar un id que no existe retorna false", ent.matar(3), false)
	_esperar("matar un id que nunca existio retorna false", ent.matar(999), false)

	var nuevo_id: int = ent.crear(2, 1, 0, 0, 50, 300, 35)
	_esperar("el id nuevo no reutiliza el id 3 muerto", nuevo_id, 6)
	_esperar("cantidad tras crear de nuevo", ent.cantidad(), 5)
	_esperar("el id 3 sigue sin existir", ent.existe(3), false)
	_esperar("el id nuevo si existe", ent.existe(6), true)

func _test_validador_json() -> void:
	_esperar("entero valido es aceptado", ValidadorJson.solo_enteros('{"vida": 65, "dano": -5}'), true)
	_esperar("decimal es rechazado", ValidadorJson.solo_enteros('{"vida": 65.0}'), false)
	_esperar("notacion cientifica es rechazada", ValidadorJson.solo_enteros('{"vida": 1e3}'), false)
	_esperar("un punto dentro de una cadena no cuenta", ValidadorJson.solo_enteros('{"nota": "5.5 cm de alcance"}'), true)
	_esperar("una letra e dentro de una cadena no cuenta", ValidadorJson.solo_enteros('{"clase": "explorador"}'), true)

func _test_cargador_datos() -> void:
	var valido := CargadorDatos.cargar_texto('{"b": 2, "a": {"x": 1, "costo": {"comida": 50}}}', "prueba")
	_esperar("json valido carga ok", valido["ok"], true)
	_esperar("los enteros quedan como int", typeof(valido["datos"]["b"]), TYPE_INT)
	_esperar("los enteros anidados tambien quedan como int", typeof(valido["datos"]["a"]["x"]), TYPE_INT)

	var invalido := CargadorDatos.cargar_texto('{"vida": 65.5}', "prueba_invalida")
	_esperar("json con decimal no carga", invalido["ok"], false)

func _test_hash_datos_estable() -> void:
	var primera: Dictionary = HashDatos.de_carpeta("res://data")
	_esperar("el hash de game/data/ carga ok", primera["ok"], true)

	var segunda: Dictionary = HashDatos.de_carpeta("res://data")
	_esperar("el hash de datos es estable entre corridas", segunda["hash"], primera["hash"])

	# El orden de insercion de las claves no debe afectar el resultado.
	var a := {"z": 1, "a": 2}
	var b := {"a": 2, "z": 1}
	_esperar("el orden de las claves no afecta el serializado canonico", SerializadorCanonico.serializar(a), SerializadorCanonico.serializar(b))
	_esperar("el serializado canonico no tiene espacios de formato", SerializadorCanonico.serializar(a).contains(" "), false)

func _initialize() -> void:
	_test_crear_y_matar_sin_reutilizar_ids()
	_test_validador_json()
	_test_cargador_datos()
	_test_hash_datos_estable()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
