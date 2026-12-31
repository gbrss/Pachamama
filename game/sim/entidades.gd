## Entidades en arreglos paralelos indexados por posicion (no por id), segun
## docs/ARQUITECTURA.md: sin un objeto por unidad. Por ahora solo los campos
## de movimiento (tarea 4 del M0, escenario de estres); el resto de los
## campos del modelo de entidades llega en la tarea 6 del M1 con carga,
## produccion, combate, etc.
##
## Las entidades se agregan en orden de id ascendente y todo recorrido
## (mover_todas) respeta ese orden, como exige docs/ARQUITECTURA.md.
class_name Entidades
extends RefCounted

var id: PackedInt64Array = PackedInt64Array()
var x: PackedInt64Array = PackedInt64Array()
var y: PackedInt64Array = PackedInt64Array()
var destino_x: PackedInt64Array = PackedInt64Array()
var destino_y: PackedInt64Array = PackedInt64Array()
var velocidad_cm_s: PackedInt64Array = PackedInt64Array()
var resto_movimiento: PackedInt64Array = PackedInt64Array()

func cantidad() -> int:
	return id.size()

## Agrega una entidad nueva. id_ debe ser mayor que el de la ultima agregada
## para mantener el orden ascendente de los arreglos.
func agregar(id_: int, x_: int, y_: int, destino_x_: int, destino_y_: int, velocidad_cm_s_: int) -> void:
	id.append(id_)
	x.append(x_)
	y.append(y_)
	destino_x.append(destino_x_)
	destino_y.append(destino_y_)
	velocidad_cm_s.append(velocidad_cm_s_)
	resto_movimiento.append(0)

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
