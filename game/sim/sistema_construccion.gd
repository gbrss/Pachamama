## Construccion con varios aldeanos (tarea 9 del M1). Ver docs/BALANCE_MVP.md
## y game/data/economia_mvp.json: construccion.velocidad_pct_por_aldeano.
## El progreso se mide en milesimas de tick para que el bonus porcentual de
## varios aldeanos sea entero exacto: a 100% un tick real suma 1000
## milesimas de progreso (un tick de avance), a 150% suma 1500, etc.
class_name SistemaConstruccion
extends RefCounted

## docs/GDD.md: "No hay unidades militares ni Cuartel hasta la Edad
## Clasica." El comando BUILD de un edificio de una edad mayor a la del
## jugador se ignora.
static func puede_iniciar(edad_edificio: int, edad_jugador: int) -> bool:
	return edad_jugador >= edad_edificio

## Retorna true si la construccion se termino justo en este tick.
static func avanzar(ent: Entidades, i: int, cantidad_aldeanos: int, velocidad_pct_por_aldeano: Array) -> bool:
	if ent.construccion_terminada(i):
		return false
	if cantidad_aldeanos <= 0:
		return false

	var indice_pct: int = min(cantidad_aldeanos, velocidad_pct_por_aldeano.size()) - 1
	var pct: int = velocidad_pct_por_aldeano[indice_pct]
	var incremento_milli: int = pct * 10 # pct% de 1000 milesimas de progreso

	ent.progreso_construccion_milli[i] += incremento_milli
	if ent.progreso_construccion_milli[i] >= ent.tiempo_construccion_milli[i]:
		ent.progreso_construccion_milli[i] = ent.tiempo_construccion_milli[i]
		return true
	return false
