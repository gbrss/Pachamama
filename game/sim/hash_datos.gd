## Hash de datos para el lobby y el replay. Ver docs/ESPECIFICACION_SIM.md,
## seccion "Hash de datos": por cada archivo JSON ordenado por ruta, se
## alimenta al FNV-1a la ruta en UTF-8, un byte 0, y el contenido canonico.
class_name HashDatos
extends RefCounted

## carpeta es una ruta res:// (por ejemplo "res://data") para que el hash
## no dependa de la ruta absoluta del sistema de archivos.
static func de_carpeta(carpeta: String) -> Dictionary:
	var rutas: Array[String] = _listar_json_ordenadas(carpeta)
	var h: int = HashFnv1a.inicio()
	for ruta in rutas:
		var cargado: Dictionary = CargadorDatos.cargar_archivo(ruta)
		if not cargado["ok"]:
			return {"ok": false, "hash": 0, "error": cargado["error"]}
		h = HashFnv1a.con_texto(h, ruta)
		h = HashFnv1a.con_byte(h, 0)
		h = HashFnv1a.con_texto(h, SerializadorCanonico.serializar(cargado["datos"]))
	return {"ok": true, "hash": h, "error": ""}

static func _listar_json_ordenadas(carpeta: String) -> Array[String]:
	var rutas: Array[String] = []
	var dir: DirAccess = DirAccess.open(carpeta)
	if dir == null:
		return rutas
	dir.list_dir_begin()
	var nombre: String = dir.get_next()
	while nombre != "":
		if not dir.current_is_dir() and nombre.ends_with(".json"):
			rutas.append(carpeta.path_join(nombre))
		nombre = dir.get_next()
	dir.list_dir_end()
	rutas.sort()
	return rutas
