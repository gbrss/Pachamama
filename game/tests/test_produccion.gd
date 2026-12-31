## Test headless de la tarea 10 del M1: colas de entrenamiento, poblacion
## reservada, cancelaciones con reembolso y topes de aldeanos/chasquis.
## Aceptacion de docs/BACKLOG_MVP.md: en Edad Clasica, construir un Cuartel
## y entrenar 5 lanceros por comandos; en Edad Arcaica el mismo comando se
## ignora.
##   godot --headless --path game --script res://tests/test_produccion.gd
extends SceneTree

var fallos: int = 0

const LANCERO: Dictionary = {
	"codigo": 3, "edad": 2, "costo": {"comida": 60, "oro": 20},
	"vida": 110, "velocidad_cm_s": 420, "radio_cm": 35, "poblacion": 1,
	"tiempo_entrenamiento_ticks": 180,
}

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

## En Edad Clasica: construir un Cuartel y entrenar 5 lanceros por comandos.
func _test_entrenar_cinco_lanceros_en_edad_clasica() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 500000, 0, 500000, 100)
	jugadores.edad[0] = Jugadores.EDAD_CLASICA

	_esperar("se puede iniciar el cuartel en Edad Clasica", SistemaConstruccion.puede_iniciar(2, jugadores.edad[0]), true)
	var id_cuartel: int = ent.crear_edificio(105, 0, 0, 0, 900, 0) # ya construido, el foco es la produccion

	var colas: Dictionary = {}
	for n in range(5):
		var ok: bool = SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, ent.contar_tipo(0, 3))
		_esperar("se encola el lancero %d de 5" % (n + 1), ok, true)

	_esperar("la sexta orden no entra (cola llena en 5)", SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, ent.contar_tipo(0, 3)), false)
	_esperar("se reservo la comida de los 5 lanceros (300)", jugadores.comida_milli[0], 500000 - 300000)
	_esperar("se reservo el oro de los 5 lanceros (100)", jugadores.oro_milli[0], 500000 - 100000)
	_esperar("se reservo la poblacion de los 5 lanceros", jugadores.poblacion_usada[0], 5)

	var creados: int = 0
	for _t in range(900): # 180 ticks * 5 lanceros = 900 ticks exactos
		var id_creado: int = SistemaProduccion.avanzar(colas, id_cuartel, ent, 0, 10, 10)
		if id_creado != -1:
			creados += 1

	_esperar("se entrenaron los 5 lanceros en exactamente 900 ticks", creados, 5)
	_esperar("la cola queda vacia", colas.get(id_cuartel, []).size(), 0)
	_esperar("hay 5 lanceros vivos del jugador 0", ent.contar_tipo(0, 3), 5)

## En Edad Arcaica el comando de entrenar lanceros se ignora: no cobra nada.
func _test_lancero_en_edad_arcaica_se_ignora() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 500000, 0, 500000, 100)
	# jugadores.edad[0] queda en EDAD_ARCAICA por defecto
	var id_cuartel: int = ent.crear_edificio(105, 0, 0, 0, 900, 0)
	var colas: Dictionary = {}

	var ok: bool = SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, 0)
	_esperar("entrenar lancero en Edad Arcaica se ignora", ok, false)
	_esperar("no se cobro comida", jugadores.comida_milli[0], 500000)
	_esperar("no se cobro oro", jugadores.oro_milli[0], 500000)
	_esperar("no se reservo poblacion", jugadores.poblacion_usada[0], 0)
	_esperar("la cola sigue vacia", colas.get(id_cuartel, []).size(), 0)

## Cancelar lo no iniciado devuelve todo.
func _test_cancelar_no_iniciado_devuelve_todo() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 500000, 0, 500000, 100)
	jugadores.edad[0] = Jugadores.EDAD_CLASICA
	var id_cuartel: int = ent.crear_edificio(105, 0, 0, 0, 900, 0)
	var colas: Dictionary = {}

	SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, 0)
	SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, 0)
	# cancela el segundo (indice 1): nunca empezo a descontar ticks
	var ok: bool = SistemaProduccion.cancelar(colas, id_cuartel, 1, jugadores, 0)
	_esperar("se cancela el segundo lancero", ok, true)
	_esperar("se devuelve toda la comida del cancelado (solo se gasto la del primero)", jugadores.comida_milli[0], 500000 - 60000)
	_esperar("se devuelve todo el oro del cancelado", jugadores.oro_milli[0], 500000 - 20000)
	_esperar("se libera su poblacion", jugadores.poblacion_usada[0], 1)
	_esperar("queda un solo item en la cola", colas[id_cuartel].size(), 1)

## Cancelar lo que esta en curso devuelve la mitad, redondeando hacia abajo.
func _test_cancelar_en_curso_devuelve_la_mitad() -> void:
	var ent := Entidades.new()
	var jugadores := Jugadores.new(2, 500000, 0, 500000, 100)
	jugadores.edad[0] = Jugadores.EDAD_CLASICA
	var id_cuartel: int = ent.crear_edificio(105, 0, 0, 0, 900, 0)
	var colas: Dictionary = {}

	SistemaProduccion.encolar(colas, id_cuartel, jugadores, 0, LANCERO, 0)
	for _t in range(50):
		SistemaProduccion.avanzar(colas, id_cuartel, ent, 0, 10, 10)

	var ok: bool = SistemaProduccion.cancelar(colas, id_cuartel, 0, jugadores, 0)
	_esperar("se cancela el que esta en curso", ok, true)
	# costo total 60 comida + 20 oro -> milesimas 60000 y 20000, mitad entera: 30000 y 10000
	_esperar("se devuelve la mitad de la comida (60000 / 2 = 30000)", jugadores.comida_milli[0], 500000 - 60000 + 30000)
	_esperar("se devuelve la mitad del oro (20000 / 2 = 10000)", jugadores.oro_milli[0], 500000 - 20000 + 10000)
	_esperar("se libera su poblacion", jugadores.poblacion_usada[0], 0)

## El tope de aldeanos (35) y chasquis (3) de game/data/unidades_mvp.json.
func _test_topes_de_aldeano_y_chasqui() -> void:
	var jugadores := Jugadores.new(2, 500000, 0, 500000, 100)
	var colas: Dictionary = {}
	var id_centro: int = 1
	var aldeano: Dictionary = {
		"codigo": 1, "edad": 1, "costo": {"comida": 50}, "vida": 65,
		"velocidad_cm_s": 380, "radio_cm": 35, "poblacion": 1,
		"tiempo_entrenamiento_ticks": 180, "maximo": 35,
	}
	var chasqui: Dictionary = {
		"codigo": 2, "edad": 1, "costo": {"comida": 60}, "vida": 70,
		"velocidad_cm_s": 650, "radio_cm": 35, "poblacion": 1,
		"tiempo_entrenamiento_ticks": 150, "maximo": 3,
	}

	_esperar("se puede encolar un aldeano si hay 34 vivos", SistemaProduccion.encolar(colas, id_centro, jugadores, 0, aldeano, 34), true)
	_esperar("no se puede encolar un aldeano si ya hay 35 vivos", SistemaProduccion.encolar(colas, id_centro, jugadores, 0, aldeano, 35), false)
	_esperar("se puede encolar un chasqui si hay 2 vivos", SistemaProduccion.encolar(colas, id_centro, jugadores, 0, chasqui, 2), true)
	_esperar("no se puede encolar un chasqui si ya hay 3 vivos", SistemaProduccion.encolar(colas, id_centro, jugadores, 0, chasqui, 3), false)

func _initialize() -> void:
	_test_entrenar_cinco_lanceros_en_edad_clasica()
	_test_lancero_en_edad_arcaica_se_ignora()
	_test_cancelar_no_iniciado_devuelve_todo()
	_test_cancelar_en_curso_devuelve_la_mitad()
	_test_topes_de_aldeano_y_chasqui()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
