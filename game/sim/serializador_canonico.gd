## Serializa a JSON canonico para el hash de datos: claves de diccionario
## ordenadas alfabeticamente, sin espacios, enteros sin decimales, texto
## UTF-8. Ver docs/ESPECIFICACION_SIM.md, seccion "Hash de datos".
class_name SerializadorCanonico
extends RefCounted

static func serializar(valor: Variant) -> String:
	if valor is Dictionary:
		var claves: Array = valor.keys()
		claves.sort()
		var partes: PackedStringArray = PackedStringArray()
		for clave in claves:
			partes.append(_serializar_string(str(clave)) + ":" + serializar(valor[clave]))
		return "{" + ",".join(partes) + "}"
	elif valor is Array:
		var partes_arr: PackedStringArray = PackedStringArray()
		for elemento in valor:
			partes_arr.append(serializar(elemento))
		return "[" + ",".join(partes_arr) + "]"
	elif valor is bool:
		return "true" if valor else "false"
	elif valor is int:
		return str(valor)
	elif valor is float:
		return str(int(valor)) # ya deberia venir convertido por CargadorDatos
	elif valor is String:
		return _serializar_string(valor)
	elif valor == null:
		return "null"
	else:
		return _serializar_string(str(valor))

static func _serializar_string(s: String) -> String:
	var escapado: String = s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "\\r").replace("\t", "\\t")
	return "\"" + escapado + "\""
