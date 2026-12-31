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

func _init(cantidad_jugadores: int, comida_inicial_milli: int = 0, madera_inicial_milli: int = 0, oro_inicial_milli: int = 0) -> void:
	for _i in range(cantidad_jugadores):
		comida_milli.append(comida_inicial_milli)
		madera_milli.append(madera_inicial_milli)
		oro_milli.append(oro_inicial_milli)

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
