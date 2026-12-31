## Grilla del mapa (docs/MAPA_VALLE_ANDINO.md y docs/ARQUITECTURA.md), 1
## metro por celda. El rio, sus tres excepciones (isla central y los dos
## puentes) y la huella de la huaca neutral se calculan desde los datos de
## game/data/mapa_valle_andino.json, no se hardcodean numeros de diseño aqui.
##
## Todas las distancias se comparan al cuadrado para no usar sqrt ni
## flotantes, como exige docs/ESPECIFICACION_SIM.md.
class_name Mapa
extends RefCounted

const CM_POR_CELDA: int = 100

var celdas_lado: int
var bloqueada: PackedByteArray
var version_obstaculos: int = 0
var datos: Dictionary

func _init(datos_mapa: Dictionary) -> void:
	datos = datos_mapa
	celdas_lado = int(datos["ancho_m"])
	bloqueada = PackedByteArray()
	bloqueada.resize(celdas_lado * celdas_lado)
	_generar_rio()
	_ocupar_huaca_neutral()

func indice(gx: int, gy: int) -> int:
	return gy * celdas_lado + gx

func dentro_del_mapa(gx: int, gy: int) -> bool:
	return gx >= 0 and gx < celdas_lado and gy >= 0 and gy < celdas_lado

func esta_bloqueada(gx: int, gy: int) -> bool:
	if not dentro_del_mapa(gx, gy):
		return true
	return bloqueada[indice(gx, gy)] == 1

## Marca ocupado un rectangulo de celdas (huella de un edificio) y sube la
## version de obstaculos, segun docs/ARQUITECTURA.md: "los edificios ocupan
## celdas y suben la version de obstaculos".
func ocupar_rectangulo(gx0: int, gy0: int, ancho_celdas: int, alto_celdas: int) -> void:
	for gy in range(gy0, gy0 + alto_celdas):
		for gx in range(gx0, gx0 + ancho_celdas):
			if dentro_del_mapa(gx, gy):
				bloqueada[indice(gx, gy)] = 1
	version_obstaculos += 1

func centro_x_cm(gx: int) -> int:
	return gx * CM_POR_CELDA + CM_POR_CELDA / 2

func centro_y_cm(gy: int) -> int:
	return gy * CM_POR_CELDA + CM_POR_CELDA / 2

func _generar_rio() -> void:
	var rio: Dictionary = datos["rio"]
	var mitad_ancho_m: int = int(rio["ancho_m"]) / 2
	var excepciones: Array = rio["excepciones"]
	for gy in range(celdas_lado):
		for gx in range(celdas_lado):
			if _bloqueada_por_rio(gx, gy, mitad_ancho_m) and not _es_excepcion(gx, gy, excepciones):
				bloqueada[indice(gx, gy)] = 1
	version_obstaculos += 1

## El rio corre por x + y = celdas_lado (docs/MAPA_VALLE_ANDINO.md). Bloqueada
## si el centro de la celda, en (gx+0.5, gy+0.5), esta a menos de
## mitad_ancho_m metros de esa recta. Distancia al cuadrado por dos:
## d = gx + gy + 1 - celdas_lado; distancia_m = |d| / sqrt(2); comparar
## distancia_m < mitad_ancho_m equivale a d*d < 2 * mitad_ancho_m^2, sin
## flotantes ni raiz.
func _bloqueada_por_rio(gx: int, gy: int, mitad_ancho_m: int) -> bool:
	var d: int = gx + gy + 1 - celdas_lado
	return d * d < 2 * mitad_ancho_m * mitad_ancho_m

## Cada excepcion es un circulo (isla o puente). Distancia al cuadrado desde
## el centro de la celda al centro del circulo, doblada para evitar el 0.5:
## a = 2*gx + 1 - 2*cx, b = 2*gy + 1 - 2*cy; comparar con 4 * radio^2.
func _es_excepcion(gx: int, gy: int, excepciones: Array) -> bool:
	for excepcion in excepciones:
		var centro: Array = excepcion["centro_m"]
		var cx: int = int(centro[0])
		var cy: int = int(centro[1])
		var radio: int = int(excepcion["radio_m"])
		var a: int = 2 * gx + 1 - 2 * cx
		var b: int = 2 * gy + 1 - 2 * cy
		if a * a + b * b <= 4 * radio * radio:
			return true
	return false

func _ocupar_huaca_neutral() -> void:
	var huaca: Dictionary = datos["huaca_neutral"]
	var centro: Array = huaca["centro_m"]
	var huella: Array = huaca["huella_celdas"]
	var ancho_h: int = int(huella[0])
	var alto_h: int = int(huella[1])
	var gx0: int = int(centro[0]) - ancho_h / 2
	var gy0: int = int(centro[1]) - alto_h / 2
	ocupar_rectangulo(gx0, gy0, ancho_h, alto_h)
