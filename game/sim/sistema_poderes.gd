## Poderes divinos (tarea 13 del M1). Ver game/data/poderes_mvp.json y
## docs/GDD.md: costo en favor con cooldown propio, primer uso de cada
## poder gratis, descuento por ayni generosa, y el poder ofensivo (Temblor
## del Apu) baja el ayni en 5.
##
## El estado (si ya se uso alguna vez y el cooldown restante) es externo,
## un Dictionary "jugador:codigo" -> {"usado_antes": bool,
## "cooldown_restante": int}, para no agregar un campo por poder a
## Jugadores cuando son pocos y distintos entre si.
class_name SistemaPoderes
extends RefCounted

const AYNI_AL_USAR_PODER_OFENSIVO: int = -5

static func _clave(jugador: int, codigo_poder: int) -> String:
	return "%d:%d" % [jugador, codigo_poder]

static func _estado_de(estado_poderes: Dictionary, jugador: int, codigo_poder: int) -> Dictionary:
	return estado_poderes.get(_clave(jugador, codigo_poder), {"usado_antes": false, "cooldown_restante": 0})

## Intenta usar un poder. Si el cooldown no esta listo o no alcanza el
## favor (fuera del primer uso gratis), no cobra nada y retorna
## {"ok": false}.
static func intentar_usar(estado_poderes: Dictionary, jugador: int, datos_poder: Dictionary, jugadores: Jugadores, ayni_maximo: int, niveles_ayni: Array) -> Dictionary:
	var codigo_poder: int = int(datos_poder["codigo"])
	var estado: Dictionary = _estado_de(estado_poderes, jugador, codigo_poder)

	if jugadores.edad[jugador] < int(datos_poder.get("edad", 1)):
		return {"ok": false, "motivo": "edad"}
	if estado["cooldown_restante"] > 0:
		return {"ok": false, "motivo": "cooldown"}

	var es_primer_uso_gratis: bool = not estado["usado_antes"] and bool(datos_poder.get("primer_uso_gratis", false))
	var costo_pagado: int = 0
	if not es_primer_uso_gratis:
		var descuento_pct: int = SistemaAyni.descuento_poderes_pct_de(jugadores.ayni[jugador], niveles_ayni)
		var costo_favor: int = int(datos_poder["costo_favor"])
		costo_pagado = (costo_favor * (100 - descuento_pct)) / 100
		if not jugadores.gastar_favor(jugador, costo_pagado):
			return {"ok": false, "motivo": "favor"}

	estado["usado_antes"] = true
	estado["cooldown_restante"] = int(datos_poder["cooldown_ticks"])
	estado_poderes[_clave(jugador, codigo_poder)] = estado

	if bool(datos_poder.get("ofensivo", false)):
		jugadores.agregar_ayni(jugador, AYNI_AL_USAR_PODER_OFENSIVO, ayni_maximo)

	return {"ok": true, "costo_pagado": costo_pagado, "gratis": es_primer_uso_gratis}

static func avanzar_cooldowns(estado_poderes: Dictionary) -> void:
	for clave in estado_poderes.keys():
		var estado: Dictionary = estado_poderes[clave]
		if estado["cooldown_restante"] > 0:
			estado["cooldown_restante"] -= 1
			estado_poderes[clave] = estado
