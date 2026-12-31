## Ayudas de aritmetica entera determinista. Ver docs/ESPECIFICACION_SIM.md:
## division entera truncada hacia cero (tambien con negativos) y raiz
## cuadrada entera por piso via Newton. Prohibido sqrt de punto flotante en
## game/sim/.
class_name MathEntero
extends RefCounted

## Division truncada hacia cero, igual con negativos. b distinto de cero.
static func div_trunc(a: int, b: int) -> int:
	if b == 0:
		return 0
	var resultado: int = absi(a) / absi(b)
	if (a < 0) != (b < 0):
		resultado = -resultado
	return resultado

## Raiz cuadrada entera por piso (Newton entero). n >= 0.
static func sqrt_entera(n: int) -> int:
	if n <= 0:
		return 0
	var x: int = n
	var y: int = (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x
