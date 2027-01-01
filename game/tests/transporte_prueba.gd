## Transporte minimo para tests de game/red/ (Lobby, CoordinadorLockstep):
## dos colas compartidas, una por sentido, sin sockets ni procesos. Expone
## el mismo duck type que usan esas clases: poll/hay_paquete/leer_paquete/
## enviar/esta_conectado. No es un test en si (no empieza con "test_"), asi
## que tools/run_tests.sh no lo corre.
class_name TransportePrueba
extends RefCounted

var conectado: bool = true
var _entrada: Array = []
var _salida: Array = []
var _mutex: Mutex = Mutex.new()

## Crea dos transportes conectados entre si: lo que uno enviar() aparece en
## la cola del otro.
static func crear_par() -> Array:
	var mutex_compartido: Mutex = Mutex.new()
	var cola_a_b: Array = []
	var cola_b_a: Array = []
	var a := TransportePrueba.new()
	var b := TransportePrueba.new()
	a._salida = cola_a_b
	a._entrada = cola_b_a
	a._mutex = mutex_compartido
	b._salida = cola_b_a
	b._entrada = cola_a_b
	b._mutex = mutex_compartido
	return [a, b]

func poll() -> void:
	pass

func esta_conectado() -> bool:
	return conectado

func hay_paquete() -> bool:
	_mutex.lock()
	var hay: bool = not _entrada.is_empty()
	_mutex.unlock()
	return hay

func leer_paquete() -> PackedByteArray:
	_mutex.lock()
	var datos: PackedByteArray = _entrada.pop_front()
	_mutex.unlock()
	return datos

func enviar(datos: PackedByteArray) -> void:
	_mutex.lock()
	_salida.append(datos)
	_mutex.unlock()
