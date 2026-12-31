## Carga JSON de datos de juego a enteros, con validacion de que no haya
## numeros no enteros (docs/ESPECIFICACION_SIM.md). Godot parsea todo
## numero JSON como float; aqui se convierte a int despues de validar el
## texto crudo, para no perder la distincion entre "1" y "1.0".
class_name CargadorDatos
extends RefCounted

static func cargar_archivo(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {"ok": false, "datos": null, "error": "no existe: %s" % ruta}
	var texto: String = FileAccess.get_file_as_string(ruta)
	return cargar_texto(texto, ruta)

static func cargar_texto(texto: String, nombre: String = "") -> Dictionary:
	if not ValidadorJson.solo_enteros(texto):
		return {"ok": false, "datos": null, "error": "numero no entero en %s" % nombre}
	var resultado: Variant = JSON.parse_string(texto)
	if resultado == null:
		return {"ok": false, "datos": null, "error": "JSON invalido en %s" % nombre}
	return {"ok": true, "datos": _convertir(resultado), "error": ""}

static func _convertir(valor: Variant) -> Variant:
	if valor is Dictionary:
		var fuera: Dictionary = {}
		for clave in valor.keys():
			fuera[clave] = _convertir(valor[clave])
		return fuera
	elif valor is Array:
		var fuera_arr: Array = []
		for elemento in valor:
			fuera_arr.append(_convertir(elemento))
		return fuera_arr
	elif valor is float:
		return int(valor)
	else:
		return valor
