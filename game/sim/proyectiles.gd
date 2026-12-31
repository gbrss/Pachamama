## Proyectiles en arreglos paralelos, ids ascendentes (tarea 11 del M1,
## docs/ESPECIFICACION_SIM.md: "Proyectiles en orden de id: id, dueño,
## objetivo id, x, y, daño, área"). No conocen a Entidades: al llegar a
## destino devuelven el impacto para que SistemaCombate aplique el daño.
class_name Proyectiles
extends RefCounted

var id: PackedInt64Array = PackedInt64Array()
var dueño: PackedInt64Array = PackedInt64Array()
var objetivo_id: PackedInt64Array = PackedInt64Array()
var x: PackedInt64Array = PackedInt64Array()
var y: PackedInt64Array = PackedInt64Array()
var destino_x: PackedInt64Array = PackedInt64Array()
var destino_y: PackedInt64Array = PackedInt64Array()
var velocidad_cm_s: PackedInt64Array = PackedInt64Array()
var resto_movimiento: PackedInt64Array = PackedInt64Array()
var dano: PackedInt64Array = PackedInt64Array()
var area_cm: PackedInt64Array = PackedInt64Array()

var _proximo_id: int = 1

func cantidad() -> int:
	return id.size()

func crear(dueño_: int, objetivo_id_: int, x_: int, y_: int, destino_x_: int, destino_y_: int, velocidad_cm_s_: int, dano_: int, area_cm_: int) -> int:
	var id_nuevo: int = _proximo_id
	_proximo_id += 1
	id.append(id_nuevo)
	dueño.append(dueño_)
	objetivo_id.append(objetivo_id_)
	x.append(x_)
	y.append(y_)
	destino_x.append(destino_x_)
	destino_y.append(destino_y_)
	velocidad_cm_s.append(velocidad_cm_s_)
	resto_movimiento.append(0)
	dano.append(dano_)
	area_cm.append(area_cm_)
	return id_nuevo

## Avanza todos un tick, en orden de id ascendente, con el mismo acumulador
## entero de docs/ESPECIFICACION_SIM.md. El que llega a destino se elimina
## y se reporta como impacto: {dueño, objetivo_id, x, y, dano, area_cm}.
func avanzar_todos() -> Array:
	var impactos: Array = []
	var i: int = 0
	while i < id.size():
		var dx: int = destino_x[i] - x[i]
		var dy: int = destino_y[i] - y[i]
		var distancia: int = MathEntero.sqrt_entera(dx * dx + dy * dy)

		var resto: int = resto_movimiento[i] + velocidad_cm_s[i]
		var paso: int = resto / 15
		resto_movimiento[i] = resto % 15

		var llega: bool = paso >= distancia
		if llega:
			x[i] = destino_x[i]
			y[i] = destino_y[i]
		else:
			x[i] += MathEntero.div_trunc(dx * paso, distancia)
			y[i] += MathEntero.div_trunc(dy * paso, distancia)

		if llega:
			impactos.append({
				"dueño": dueño[i], "objetivo_id": objetivo_id[i],
				"x": x[i], "y": y[i], "dano": dano[i], "area_cm": area_cm[i],
			})
			id.remove_at(i)
			dueño.remove_at(i)
			objetivo_id.remove_at(i)
			x.remove_at(i)
			y.remove_at(i)
			destino_x.remove_at(i)
			destino_y.remove_at(i)
			velocidad_cm_s.remove_at(i)
			resto_movimiento.remove_at(i)
			dano.remove_at(i)
			area_cm.remove_at(i)
		else:
			i += 1
	return impactos
