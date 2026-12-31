## Entidades en arreglos paralelos indexados por posicion (no por id), segun
## docs/ARQUITECTURA.md: sin un objeto por unidad. Los arreglos se mantienen
## siempre ordenados por id ascendente: se agregan al final (id creciente) y
## se borran con remove_at, que preserva el orden del resto.
##
## Los ids nunca se reutilizan: el contador interno solo sube, incluso
## despues de matar una entidad.
class_name Entidades
extends RefCounted

var id: PackedInt64Array = PackedInt64Array()
var tipo: PackedInt64Array = PackedInt64Array()
var dueño: PackedInt64Array = PackedInt64Array()
var x: PackedInt64Array = PackedInt64Array()
var y: PackedInt64Array = PackedInt64Array()
var destino_x: PackedInt64Array = PackedInt64Array()
var destino_y: PackedInt64Array = PackedInt64Array()
var velocidad_cm_s: PackedInt64Array = PackedInt64Array()
var resto_movimiento: PackedInt64Array = PackedInt64Array()
var vida: PackedInt64Array = PackedInt64Array()
var estado: PackedInt64Array = PackedInt64Array()
var objetivo_id: PackedInt64Array = PackedInt64Array()
var cooldown: PackedInt64Array = PackedInt64Array()
var tipo_carga: PackedInt64Array = PackedInt64Array()
var carga_milesimas: PackedInt64Array = PackedInt64Array()
var radio_cm: PackedInt64Array = PackedInt64Array()

const SIN_OBJETIVO: int = -1
const ESTADO_INACTIVA: int = 0

var _proximo_id: int = 1

func cantidad() -> int:
	return id.size()

func proximo_id() -> int:
	return _proximo_id

## Crea una entidad nueva al final de los arreglos y retorna su id, que
## nunca se reutiliza. El destino inicial es su propia posicion (quieta).
func crear(tipo_: int, dueño_: int, x_: int, y_: int, vida_: int, velocidad_cm_s_: int, radio_cm_: int) -> int:
	var id_nuevo: int = _proximo_id
	_proximo_id += 1
	id.append(id_nuevo)
	tipo.append(tipo_)
	dueño.append(dueño_)
	x.append(x_)
	y.append(y_)
	destino_x.append(x_)
	destino_y.append(y_)
	velocidad_cm_s.append(velocidad_cm_s_)
	resto_movimiento.append(0)
	vida.append(vida_)
	estado.append(ESTADO_INACTIVA)
	objetivo_id.append(SIN_OBJETIVO)
	cooldown.append(0)
	tipo_carga.append(0)
	carga_milesimas.append(0)
	radio_cm.append(radio_cm_)
	return id_nuevo

## Busqueda binaria por id: los arreglos siempre estan ordenados. -1 si no existe.
func indice_de(id_buscado: int) -> int:
	var lo: int = 0
	var hi: int = id.size() - 1
	while lo <= hi:
		var medio: int = (lo + hi) / 2
		var actual: int = id[medio]
		if actual == id_buscado:
			return medio
		elif actual < id_buscado:
			lo = medio + 1
		else:
			hi = medio - 1
	return -1

func existe(id_buscado: int) -> bool:
	return indice_de(id_buscado) != -1

## Borra la entidad. Su id no se reutiliza: _proximo_id no se toca.
func matar(id_buscado: int) -> bool:
	var i: int = indice_de(id_buscado)
	if i == -1:
		return false
	id.remove_at(i)
	tipo.remove_at(i)
	dueño.remove_at(i)
	x.remove_at(i)
	y.remove_at(i)
	destino_x.remove_at(i)
	destino_y.remove_at(i)
	velocidad_cm_s.remove_at(i)
	resto_movimiento.remove_at(i)
	vida.remove_at(i)
	estado.remove_at(i)
	objetivo_id.remove_at(i)
	cooldown.remove_at(i)
	tipo_carga.remove_at(i)
	carga_milesimas.remove_at(i)
	radio_cm.remove_at(i)
	return true

func fijar_destino(id_buscado: int, destino_x_: int, destino_y_: int) -> bool:
	var i: int = indice_de(id_buscado)
	if i == -1:
		return false
	destino_x[i] = destino_x_
	destino_y[i] = destino_y_
	return true

## Avanza el movimiento de todas las entidades un tick, en orden de id
## ascendente, segun el acumulador de resto de docs/ESPECIFICACION_SIM.md.
func mover_todas() -> void:
	for i in range(id.size()):
		_mover_una(i)

func _mover_una(i: int) -> void:
	var resto: int = resto_movimiento[i] + velocidad_cm_s[i]
	var paso: int = resto / 15
	resto_movimiento[i] = resto % 15

	var dx: int = destino_x[i] - x[i]
	var dy: int = destino_y[i] - y[i]
	var distancia: int = MathEntero.sqrt_entera(dx * dx + dy * dy)

	if paso >= distancia:
		x[i] = destino_x[i]
		y[i] = destino_y[i]
	else:
		x[i] += MathEntero.div_trunc(dx * paso, distancia)
		y[i] += MathEntero.div_trunc(dy * paso, distancia)
