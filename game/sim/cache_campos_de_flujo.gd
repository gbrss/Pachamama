## Cache de flow fields con clave destino + version de obstaculos (docs/
## ARQUITECTURA.md): el resultado es el mismo se recalcule o no, asi que la
## cache no afecta el determinismo.
class_name CacheCamposDeFlujo
extends RefCounted

var _mapa: Mapa
var _cache: Dictionary = {}

func _init(mapa: Mapa) -> void:
	_mapa = mapa

func obtener(destino_gx: int, destino_gy: int) -> CampoDeFlujo:
	var clave: String = "%d,%d,%d" % [destino_gx, destino_gy, _mapa.version_obstaculos]
	if not _cache.has(clave):
		_cache[clave] = CampoDeFlujo.calcular(_mapa, destino_gx, destino_gy)
	return _cache[clave]
