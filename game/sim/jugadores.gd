## Recursos por jugador, en milesimas enteras (docs/ESPECIFICACION_SIM.md:
## "250 de comida son 250000"). Arreglos paralelos indexados por id de
## jugador (0 o 1 en el MVP).
class_name Jugadores
extends RefCounted

const COMIDA: int = 0
const MADERA: int = 1
const ORO: int = 2

var comida_milli: PackedInt64Array = PackedInt64Array()
var madera_milli: PackedInt64Array = PackedInt64Array()
var oro_milli: PackedInt64Array = PackedInt64Array()
const EDAD_ARCAICA: int = 1
const EDAD_CLASICA: int = 2
var edad: PackedInt64Array = PackedInt64Array()
var poblacion_usada: PackedInt64Array = PackedInt64Array()
var poblacion_maxima: PackedInt64Array = PackedInt64Array()
## Favor (tope 100) y ayni (0 a 100), enteros, no en milesimas: ver
## docs/GDD.md y game/data/economia_mvp.json.
var favor: PackedInt64Array = PackedInt64Array()
var ayni: PackedInt64Array = PackedInt64Array()

func _init(cantidad_jugadores: int, comida_inicial_milli: int = 0, madera_inicial_milli: int = 0, oro_inicial_milli: int = 0, poblacion_maxima_inicial: int = 0) -> void:
	for _i in range(cantidad_jugadores):
		comida_milli.append(comida_inicial_milli)
		madera_milli.append(madera_inicial_milli)
		oro_milli.append(oro_inicial_milli)
		edad.append(EDAD_ARCAICA)
		poblacion_usada.append(0)
		poblacion_maxima.append(poblacion_maxima_inicial)
		favor.append(0)
		ayni.append(0)

func agregar_favor(jugador: int, cantidad: int, favor_maximo: int) -> void:
	favor[jugador] = clampi(favor[jugador] + cantidad, 0, favor_maximo)

func agregar_ayni(jugador: int, cantidad: int, ayni_maximo: int) -> void:
	ayni[jugador] = clampi(ayni[jugador] + cantidad, 0, ayni_maximo)

func gastar_favor(jugador: int, cantidad: int) -> bool:
	if favor[jugador] < cantidad:
		return false
	favor[jugador] -= cantidad
	return true

func saldo(jugador: int, tipo: int) -> int:
	match tipo:
		COMIDA:
			return comida_milli[jugador]
		MADERA:
			return madera_milli[jugador]
		ORO:
			return oro_milli[jugador]
	return 0

func depositar(jugador: int, tipo: int, cantidad_milli: int) -> void:
	match tipo:
		COMIDA:
			comida_milli[jugador] += cantidad_milli
		MADERA:
			madera_milli[jugador] += cantidad_milli
		ORO:
			oro_milli[jugador] += cantidad_milli

## Descuenta cantidad_milli si alcanza el saldo; si no alcanza, no descuenta
## nada y retorna false (igual que la validacion de comandos de docs/
## ESPECIFICACION_SIM.md: si no alcanza, se ignora sin cobrar).
func gastar(jugador: int, tipo: int, cantidad_milli: int) -> bool:
	if saldo(jugador, tipo) < cantidad_milli:
		return false
	depositar(jugador, tipo, -cantidad_milli)
	return true
