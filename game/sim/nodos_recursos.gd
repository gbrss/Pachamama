## Nodos de recursos (papas, arbol, veta de oro) en arreglos paralelos,
## indexados por id ascendente. Ver docs/ESPECIFICACION_SIM.md, seccion de
## hash: "Nodos de recursos en orden de id: id, codigo de tipo, cantidad
## restante en milesimas".
class_name NodosRecursos
extends RefCounted

var id: PackedInt64Array = PackedInt64Array()
var tipo: PackedInt64Array = PackedInt64Array()
var cantidad_restante_milli: PackedInt64Array = PackedInt64Array()

var _proximo_id: int = 1

func cantidad() -> int:
	return id.size()

func crear(tipo_: int, cantidad_inicial_unidades: int) -> int:
	var id_nuevo: int = _proximo_id
	_proximo_id += 1
	id.append(id_nuevo)
	tipo.append(tipo_)
	cantidad_restante_milli.append(cantidad_inicial_unidades * 1000)
	return id_nuevo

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

func agotado(id_nodo: int) -> bool:
	var i: int = indice_de(id_nodo)
	return i == -1 or cantidad_restante_milli[i] <= 0

## Extrae hasta cantidad_milli, limitado por lo que queda. Retorna lo que
## realmente se pudo extraer.
func extraer(id_nodo: int, cantidad_milli: int) -> int:
	var i: int = indice_de(id_nodo)
	if i == -1 or cantidad_milli <= 0:
		return 0
	var disponible: int = cantidad_restante_milli[i]
	var extraido: int = min(cantidad_milli, disponible)
	cantidad_restante_milli[i] -= extraido
	return extraido
