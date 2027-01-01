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
var vida_maxima: PackedInt64Array = PackedInt64Array()
var resto_recoleccion: PackedInt64Array = PackedInt64Array()
## Progreso de construccion en milesimas de tick, y la meta para terminar.
## tiempo_construccion_milli == 0 significa "ya construida, no aplica"
## (unidades, y edificios como el Centro del Ayllu que no se construyen).
var progreso_construccion_milli: PackedInt64Array = PackedInt64Array()
var tiempo_construccion_milli: PackedInt64Array = PackedInt64Array()
## Ralentizacion activa (tarea 11 del M1): solo cuenta la mas fuerte, no se
## acumula, se refresca la duracion. temporizador_efecto en 0 = sin efecto.
var ralentizacion_pct: PackedInt64Array = PackedInt64Array()
var temporizador_efecto: PackedInt64Array = PackedInt64Array()

## Bono de velocidad temporal (tarea de poderes divinos, Camino de
## Estrellas de Chaska): mismo patron que ralentizacion_pct/
## temporizador_efecto, pero para unidades propias y en sentido
## contrario (sube la velocidad en vez de bajarla). Separado del par de
## arriba a proposito: son conceptos distintos (enemigo ralentizado vs.
## aliado con bono) y mezclarlos rompia la regla de "solo cuenta la mas
## fuerte" que es especifica de las ralentizaciones.
var bono_velocidad_pct: PackedInt64Array = PackedInt64Array()
var temporizador_bono_velocidad: PackedInt64Array = PackedInt64Array()

## Pasiva de dios menor sobre la velocidad (game/data/economia_mvp.json
## "pasivas_dios_menor" "chaska"), fija mientras la unidad viva: 0 si no
## aplica. Por que no se mezcla en velocidad_cm_s: docs/ESPECIFICACION_SIM.md
## exige combinar pasiva, poder y ralentizacion en ese orden fijo cada vez,
## no hornear la pasiva en la base de una vez.
var bono_pasivo_velocidad_pct: PackedInt64Array = PackedInt64Array()

const SIN_OBJETIVO: int = -1
const ESTADO_INACTIVA: int = 0

var _proximo_id: int = 1

func cantidad() -> int:
	return id.size()

func proximo_id() -> int:
	return _proximo_id

## Crea una entidad nueva al final de los arreglos y retorna su id, que
## nunca se reutiliza. El destino inicial es su propia posicion (quieta).
## Ya cuenta como construida (tiempo_construccion_milli = 0).
func crear(tipo_: int, dueño_: int, x_: int, y_: int, vida_: int, velocidad_cm_s_: int, radio_cm_: int) -> int:
	var id_nuevo: int = _agregar_comun(tipo_, dueño_, x_, y_, vida_, vida_, velocidad_cm_s_, radio_cm_)
	tiempo_construccion_milli.append(0)
	return id_nuevo

## Crea un edificio: no se mueve, y si tiempo_construccion_ticks_ > 0 queda
## en construccion (progreso en 0) hasta que SistemaConstruccion lo termine.
func crear_edificio(tipo_: int, dueño_: int, x_: int, y_: int, vida_maxima_: int, tiempo_construccion_ticks_: int) -> int:
	var id_nuevo: int = _agregar_comun(tipo_, dueño_, x_, y_, vida_maxima_, vida_maxima_, 0, 0)
	tiempo_construccion_milli.append(tiempo_construccion_ticks_ * 1000)
	return id_nuevo

func _agregar_comun(tipo_: int, dueño_: int, x_: int, y_: int, vida_: int, vida_maxima_: int, velocidad_cm_s_: int, radio_cm_: int) -> int:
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
	vida_maxima.append(vida_maxima_)
	estado.append(ESTADO_INACTIVA)
	objetivo_id.append(SIN_OBJETIVO)
	cooldown.append(0)
	tipo_carga.append(0)
	carga_milesimas.append(0)
	radio_cm.append(radio_cm_)
	resto_recoleccion.append(0)
	progreso_construccion_milli.append(0)
	ralentizacion_pct.append(0)
	temporizador_efecto.append(0)
	bono_velocidad_pct.append(0)
	temporizador_bono_velocidad.append(0)
	bono_pasivo_velocidad_pct.append(0)
	return id_nuevo

func construccion_terminada(i: int) -> bool:
	return tiempo_construccion_milli[i] == 0 or progreso_construccion_milli[i] >= tiempo_construccion_milli[i]

## Cuenta las entidades vivas de un tipo y dueño, para los topes de
## poblacion por unidad (docs/BACKLOG_MVP.md tarea 10).
func contar_tipo(dueño_buscado: int, tipo_buscado: int) -> int:
	var total: int = 0
	for i in range(id.size()):
		if dueño[i] == dueño_buscado and tipo[i] == tipo_buscado:
			total += 1
	return total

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
	vida_maxima.remove_at(i)
	resto_recoleccion.remove_at(i)
	progreso_construccion_milli.remove_at(i)
	tiempo_construccion_milli.remove_at(i)
	ralentizacion_pct.remove_at(i)
	temporizador_efecto.remove_at(i)
	bono_velocidad_pct.remove_at(i)
	temporizador_bono_velocidad.remove_at(i)
	bono_pasivo_velocidad_pct.remove_at(i)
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

## Velocidad de movimiento real. docs/ESPECIFICACION_SIM.md: "velocidad_
## efectiva = max(1, piso(velocidad * pct_total / 100))", con pct_total
## combinando pasiva, poder y ralentizacion en ese orden fijo, cada uno
## multiplicando y dividiendo por 100. Antes este calculo existia solo en
## SistemaCombate.velocidad_efectiva() pero nada lo llamaba: el
## movimiento siempre usaba velocidad_cm_s en bruto, asi que ninguna
## ralentizacion afectaba el desplazamiento real. Encontrado al conectar
## el poder Temblor del Apu.
func _velocidad_de_movimiento(i: int) -> int:
	var pct: int = 100
	pct = (pct * (100 + bono_pasivo_velocidad_pct[i])) / 100
	if temporizador_bono_velocidad[i] > 0:
		pct = (pct * (100 + bono_velocidad_pct[i])) / 100
	if temporizador_efecto[i] > 0:
		pct = (pct * (100 - ralentizacion_pct[i])) / 100
	return max(1, (velocidad_cm_s[i] * pct) / 100)

func _mover_una(i: int) -> void:
	var resto: int = resto_movimiento[i] + _velocidad_de_movimiento(i)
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
