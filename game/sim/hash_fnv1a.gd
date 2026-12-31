## Hash FNV-1a de 64 bits determinista. Ver docs/ESPECIFICACION_SIM.md.
## Funciones estaticas puras: el estado del hash es el entero que se va pasando.
class_name HashFnv1a
extends RefCounted

const BASE: int = -3750763034362895579 # 0xCBF29CE484222325
const PRIMO: int = 1099511628211 # 0x100000001B3

static func inicio() -> int:
	return BASE

static func con_byte(h: int, byte: int) -> int:
	h ^= byte & 0xFF
	h *= PRIMO
	return h

static func con_bytes(h: int, datos: PackedByteArray) -> int:
	for byte in datos:
		h = con_byte(h, byte)
	return h

## Alimenta un entero como 8 bytes little-endian de su patron de bits.
static func con_entero(h: int, valor: int) -> int:
	for i in range(8):
		var byte: int = (valor >> (8 * i)) & 0xFF
		h = con_byte(h, byte)
	return h

static func con_texto(h: int, texto: String) -> int:
	return con_bytes(h, texto.to_utf8_buffer())
