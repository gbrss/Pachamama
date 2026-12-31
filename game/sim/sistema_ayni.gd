## Niveles de ayni (tarea 12 del M1). Ver docs/GDD.md y
## game/data/economia_mvp.json "ayni.niveles": tres niveles por rango
## (dormida 0-24, atenta 25-59, generosa 60-100), cada uno con su
## anden_pct y, la ultima, su descuento_poderes_pct.
class_name SistemaAyni
extends RefCounted

static func nivel_de(ayni_actual: int, niveles: Array) -> Dictionary:
	for nivel in niveles:
		if ayni_actual >= int(nivel["desde"]) and ayni_actual <= int(nivel["hasta"]):
			return nivel
	return {}

static func anden_pct_de(ayni_actual: int, niveles: Array) -> int:
	var nivel: Dictionary = nivel_de(ayni_actual, niveles)
	return int(nivel.get("anden_pct", 0))

static func descuento_poderes_pct_de(ayni_actual: int, niveles: Array) -> int:
	var nivel: Dictionary = nivel_de(ayni_actual, niveles)
	return int(nivel.get("descuento_poderes_pct", 0))
