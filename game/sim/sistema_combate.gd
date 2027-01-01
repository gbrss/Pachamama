## Combate cuerpo a cuerpo, armadura, bonus, proyectiles y ralentizacion
## (tarea 11 del M1). Formula de daño de docs/ESPECIFICACION_SIM.md:
## "max(1, piso(dano * bonus_pct * (100 - armadura_pct) / 10000))".
##
## Las unidades a distancia con velocidad_proyectil_cm_s crean un
## Proyectil que viaja y aplica el daño al llegar; las demas (boleador
## incluido: su dato no trae velocidad de proyectil) aplican el daño de
## inmediato al atacar.
class_name SistemaCombate
extends RefCounted

static func distancia_cuadrada(ax: int, ay: int, bx: int, by: int) -> int:
	var dx: int = ax - bx
	var dy: int = ay - by
	return dx * dx + dy * dy

static func en_rango(ent: Entidades, i: int, j: int, alcance_cm: int) -> bool:
	return distancia_cuadrada(ent.x[i], ent.y[i], ent.x[j], ent.y[j]) <= alcance_cm * alcance_cm

static func calcular_dano(dano_base: int, bonus_pct: int, armadura_pct: int) -> int:
	return max(1, (dano_base * bonus_pct * (100 - armadura_pct)) / 10000)

## Las claves de bonus_pct en game/data/unidades_mvp.json mezclan el id de
## una unidad puntual (p.ej. "boleador") con la clase de un grupo (p.ej.
## "mitica" para amaru, "edificio" para cualquier edificio): se busca
## primero por id exacto y, si no hay, por clase.
static func bonus_pct_de(datos_atacante: Dictionary, datos_objetivo: Dictionary) -> int:
	var bonos: Dictionary = datos_atacante.get("bonus_pct", {})
	var id_objetivo: String = String(datos_objetivo.get("id", ""))
	if bonos.has(id_objetivo):
		return int(bonos[id_objetivo])
	var clase_objetivo: String = String(datos_objetivo.get("clase", ""))
	if bonos.has(clase_objetivo):
		return int(bonos[clase_objetivo])
	return 100

static func _aplicar_dano(ent: Entidades, i: int, dano: int) -> void:
	ent.vida[i] = max(0, ent.vida[i] - dano)

## docs/ESPECIFICACION_SIM.md: "si hay varias ralentizaciones, solo cuenta
## la mas fuerte; no se acumulan, se refresca la duracion".
static func aplicar_ralentizacion(ent: Entidades, i: int, pct: int, ticks: int) -> void:
	if ent.temporizador_efecto[i] <= 0 or pct >= ent.ralentizacion_pct[i]:
		ent.ralentizacion_pct[i] = pct
		ent.temporizador_efecto[i] = ticks

static func velocidad_efectiva(ent: Entidades, i: int) -> int:
	if ent.temporizador_efecto[i] <= 0:
		return ent.velocidad_cm_s[i]
	return max(1, (ent.velocidad_cm_s[i] * (100 - ent.ralentizacion_pct[i])) / 100)

## Baja los cooldowns y los temporizadores de efecto de todas las
## entidades un tick. Se llama una vez por tick, independiente de quien
## ataco.
static func avanzar_temporizadores(ent: Entidades) -> void:
	for i in range(ent.id.size()):
		if ent.cooldown[i] > 0:
			ent.cooldown[i] -= 1
		if ent.temporizador_efecto[i] > 0:
			ent.temporizador_efecto[i] -= 1
			if ent.temporizador_efecto[i] <= 0:
				ent.ralentizacion_pct[i] = 0
		if ent.temporizador_bono_velocidad[i] > 0:
			ent.temporizador_bono_velocidad[i] -= 1
			if ent.temporizador_bono_velocidad[i] <= 0:
				ent.bono_velocidad_pct[i] = 0

## Aplica un bono de velocidad temporal (poder Camino de Estrellas de
## Chaska). A diferencia de aplicar_ralentizacion() no hay "el mas
## fuerte gana": un bono nuevo siempre refresca (son aliados beneficiados
## por su propio jugador, no un enemigo intentando anular el efecto).
static func aplicar_bono_velocidad(ent: Entidades, i: int, pct: int, ticks: int) -> void:
	ent.bono_velocidad_pct[i] = pct
	ent.temporizador_bono_velocidad[i] = ticks

## Intenta un ataque de i_atacante contra i_objetivo. No hace nada si el
## cooldown no esta listo o el objetivo esta fuera de rango.
static func avanzar_ataque(ent: Entidades, i_atacante: int, i_objetivo: int, datos_atacante: Dictionary, datos_objetivo: Dictionary, proyectiles: Proyectiles) -> void:
	if ent.cooldown[i_atacante] > 0:
		return
	var alcance_cm: int = int(datos_atacante["alcance_cm"])
	if not en_rango(ent, i_atacante, i_objetivo, alcance_cm):
		return

	ent.cooldown[i_atacante] = int(datos_atacante["cooldown_ticks"])
	var bonus_pct: int = bonus_pct_de(datos_atacante, datos_objetivo)
	var dano_calculado: int = calcular_dano(int(datos_atacante["dano"]), bonus_pct, int(datos_objetivo.get("armadura_pct", 0)))

	if datos_atacante.has("velocidad_proyectil_cm_s"):
		proyectiles.crear(ent.dueño[i_atacante], ent.id[i_objetivo], ent.x[i_atacante], ent.y[i_atacante], ent.x[i_objetivo], ent.y[i_objetivo], int(datos_atacante["velocidad_proyectil_cm_s"]), dano_calculado, int(datos_atacante.get("area_cm", 0)))
	else:
		_aplicar_dano(ent, i_objetivo, dano_calculado)
		if datos_atacante.has("ralentiza_pct"):
			aplicar_ralentizacion(ent, i_objetivo, int(datos_atacante["ralentiza_pct"]), int(datos_atacante["ralentiza_ticks"]))

## Avanza los proyectiles un tick y aplica el daño de los que llegaron.
static func resolver_impactos(ent: Entidades, proyectiles: Proyectiles) -> void:
	var impactos: Array = proyectiles.avanzar_todos()
	for impacto in impactos:
		if impacto["area_cm"] > 0:
			for i in range(ent.id.size()):
				if ent.dueño[i] == impacto["dueño"]:
					continue
				if distancia_cuadrada(ent.x[i], ent.y[i], impacto["x"], impacto["y"]) <= impacto["area_cm"] * impacto["area_cm"]:
					_aplicar_dano(ent, i, impacto["dano"])
		else:
			var i: int = ent.indice_de(impacto["objetivo_id"])
			if i != -1:
				_aplicar_dano(ent, i, impacto["dano"])
