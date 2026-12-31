## Formacion simple al llegar: en vez de que todo un grupo apunte al mismo
## punto exacto, cada entidad recibe un puesto en una grilla segun su
## indice, para que no se apilen (tarea 8 del M1). Puramente entero.
class_name SistemaFormacion
extends RefCounted

const COLUMNAS: int = 8

## Offset en centimetros respecto del centro del destino, para el puesto de
## grilla numero "indice" (orden de id ascendente), con espaciado de
## 2 * radio_cm para que los puestos vecinos no se superpongan.
static func offset_por_indice(indice: int, radio_cm: int) -> Array:
	var espaciado: int = max(1, 2 * radio_cm)
	var columna: int = indice % COLUMNAS
	var fila: int = indice / COLUMNAS
	var offset_x: int = (columna - COLUMNAS / 2) * espaciado
	var offset_y: int = fila * espaciado
	return [offset_x, offset_y]
