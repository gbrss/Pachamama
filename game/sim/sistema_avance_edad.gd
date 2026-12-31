## Avance a la Edad Clasica (tarea 12 del M1). Ver game/data/
## economia_mvp.json "avance_edad_clasica" y docs/GDD.md: cuesta 400 de
## comida, toma 900 ticks (60 segundos), requiere una Huaca propia
## terminada, elige dios menor al iniciar (irreversible), y si se cancela
## se devuelve la mitad de la comida.
class_name SistemaAvanceEdad
extends RefCounted

## Intenta iniciar el avance. Si no se cumple algun requisito, no cobra
## nada y retorna {"ok": false}.
static func iniciar(jugadores: Jugadores, jugador: int, costo_comida_milli: int, tiempo_ticks: int, tiene_huaca_propia_terminada: bool, dios_elegido: String) -> Dictionary:
	if jugadores.edad[jugador] != Jugadores.EDAD_ARCAICA:
		return {"ok": false}
	if not tiene_huaca_propia_terminada:
		return {"ok": false}
	if not jugadores.gastar(jugador, Jugadores.COMIDA, costo_comida_milli):
		return {"ok": false}
	return {
		"ok": true, "ticks_restantes": tiempo_ticks, "dios_elegido": dios_elegido,
		"costo_pagado_milli": costo_comida_milli, "terminado": false,
	}

## Avanza un tick el proceso. Al llegar a 0 sube la edad del jugador.
static func avanzar(proceso: Dictionary, jugadores: Jugadores, jugador: int) -> Dictionary:
	proceso["ticks_restantes"] -= 1
	if proceso["ticks_restantes"] <= 0:
		jugadores.edad[jugador] = Jugadores.EDAD_CLASICA
		proceso["terminado"] = true
	return proceso

## Cancela el avance en curso: devuelve reembolso_pct del costo pagado
## (entero, redondeado hacia abajo) y la eleccion de dios menor queda sin
## efecto (el llamador simplemente descarta el proceso).
static func cancelar(proceso: Dictionary, jugadores: Jugadores, jugador: int, reembolso_pct: int) -> void:
	var reembolso: int = (int(proceso["costo_pagado_milli"]) * reembolso_pct) / 100
	jugadores.depositar(jugador, Jugadores.COMIDA, reembolso)
