## RNG xorshift64 determinista. Ver docs/ESPECIFICACION_SIM.md.
## Sin nodos de Godot: solo estado y funciones puras sobre enteros de 64 bits.
class_name RngXorshift64
extends RefCounted

const SEMILLA_CERO_REEMPLAZO: int = -7046029254386353131 # 0x9E3779B97F4A7C15

var estado: int

func _init(semilla: int = 1) -> void:
	estado = SEMILLA_CERO_REEMPLAZO if semilla == 0 else semilla

## Avanza el estado y retorna el nuevo valor, como entero de 64 bits con signo.
func next() -> int:
	var x: int = estado
	x ^= x << 13
	x ^= (x >> 7) & ((1 << 57) - 1) # desplazamiento logico a la derecha
	x ^= x << 17
	estado = x
	return x

## Entero en [0, n) a partir de los 32 bits altos del siguiente valor. n > 0.
func next_range(n: int) -> int:
	var valor: int = next()
	var altos: int = (valor >> 32) & 0xFFFFFFFF
	return altos % n
