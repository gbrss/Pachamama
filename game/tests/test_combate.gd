## Test headless de la tarea 11 del M1: combate cuerpo a cuerpo, armadura,
## bonus, proyectiles y ralentizacion. Aceptacion de docs/BACKLOG_MVP.md:
## duelo lancero contra hondero y boleador contra hondero con resultado
## reproducible por hash.
##   godot --headless --path game --script res://tests/test_combate.gd
extends SceneTree

var fallos: int = 0

const LANCERO: Dictionary = {
	"codigo": 3, "id": "lancero", "clase": "infanteria", "vida": 110, "dano": 9,
	"alcance_cm": 140, "velocidad_cm_s": 420, "radio_cm": 35,
	"cooldown_ticks": 15, "armadura_pct": 10,
	"bonus_pct": {"boleador": 200, "mitica": 150},
}
const HONDERO: Dictionary = {
	"codigo": 4, "id": "hondero", "clase": "distancia", "vida": 75, "dano": 7,
	"alcance_cm": 1400, "velocidad_cm_s": 400, "radio_cm": 35,
	"cooldown_ticks": 18, "armadura_pct": 0,
	"bonus_pct": {"lancero": 150, "champi": 150},
	"velocidad_proyectil_cm_s": 2500,
}
const BOLEADOR: Dictionary = {
	"codigo": 5, "id": "boleador", "clase": "distancia", "vida": 85, "dano": 6,
	"alcance_cm": 800, "velocidad_cm_s": 560, "radio_cm": 35,
	"cooldown_ticks": 18, "armadura_pct": 5,
	"bonus_pct": {"hondero": 200},
	"ralentiza_pct": 30, "ralentiza_ticks": 30,
}

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

## Corre un duelo entre datos_a (dueño 0, en x=0) y datos_b (dueño 1, en
## x=distancia_inicial_cm), hasta que uno muera o se acaben los ticks.
func _correr_duelo(datos_a: Dictionary, datos_b: Dictionary, distancia_inicial_cm: int, max_ticks: int) -> Dictionary:
	var ent := Entidades.new()
	var proyectiles := Proyectiles.new()
	var id_a: int = ent.crear(int(datos_a["codigo"]), 0, 0, 0, int(datos_a["vida"]), int(datos_a["velocidad_cm_s"]), int(datos_a["radio_cm"]))
	var id_b: int = ent.crear(int(datos_b["codigo"]), 1, distancia_inicial_cm, 0, int(datos_b["vida"]), int(datos_b["velocidad_cm_s"]), int(datos_b["radio_cm"]))
	var i_a: int = ent.indice_de(id_a)
	var i_b: int = ent.indice_de(id_b)

	var hash_estado: int = HashFnv1a.inicio()
	var ticks_corridos: int = 0

	for t in range(max_ticks):
		if ent.vida[i_a] <= 0 or ent.vida[i_b] <= 0:
			break
		ticks_corridos = t + 1

		if SistemaCombate.en_rango(ent, i_a, i_b, int(datos_a["alcance_cm"])):
			ent.fijar_destino(id_a, ent.x[i_a], ent.y[i_a])
		else:
			ent.fijar_destino(id_a, ent.x[i_b], ent.y[i_b])
		if SistemaCombate.en_rango(ent, i_b, i_a, int(datos_b["alcance_cm"])):
			ent.fijar_destino(id_b, ent.x[i_b], ent.y[i_b])
		else:
			ent.fijar_destino(id_b, ent.x[i_a], ent.y[i_a])
		ent.mover_todas()

		SistemaCombate.avanzar_ataque(ent, i_a, i_b, datos_a, datos_b, proyectiles)
		if ent.vida[i_b] > 0:
			SistemaCombate.avanzar_ataque(ent, i_b, i_a, datos_b, datos_a, proyectiles)
		SistemaCombate.resolver_impactos(ent, proyectiles)
		SistemaCombate.avanzar_temporizadores(ent)

		hash_estado = HashFnv1a.con_entero(hash_estado, ent.vida[i_a])
		hash_estado = HashFnv1a.con_entero(hash_estado, ent.vida[i_b])

	return {
		"ticks": ticks_corridos, "vida_a": ent.vida[i_a], "vida_b": ent.vida[i_b],
		"hash": hash_estado,
	}

func _test_formula_de_dano() -> void:
	# docs/ESPECIFICACION_SIM.md: max(1, piso(dano * bonus_pct * (100 - armadura_pct) / 10000))
	_esperar("dano sin bonus ni armadura", SistemaCombate.calcular_dano(9, 100, 0), 9)
	_esperar("dano de lancero (9) contra hondero (sin armadura)", SistemaCombate.calcular_dano(9, 100, 0), 9)
	_esperar("dano de hondero (7) contra lancero con bonus 150% y armadura 10%", SistemaCombate.calcular_dano(7, 150, 10), (7 * 150 * 90) / 10000)
	_esperar("el dano minimo es 1 aunque la armadura lo anule", SistemaCombate.calcular_dano(1, 100, 100), 1)

func _test_bonus_por_id_o_clase() -> void:
	_esperar("el hondero tiene 150% de bonus contra el lancero (por id)", SistemaCombate.bonus_pct_de(HONDERO, LANCERO), 150)
	_esperar("el boleador tiene 200% de bonus contra el hondero (por id)", SistemaCombate.bonus_pct_de(BOLEADOR, HONDERO), 200)
	_esperar("el lancero no tiene bonus contra el hondero", SistemaCombate.bonus_pct_de(LANCERO, HONDERO), 100)

func _test_duelo_lancero_contra_hondero() -> void:
	var resultado1: Dictionary = _correr_duelo(LANCERO, HONDERO, 1000, 900)
	var resultado2: Dictionary = _correr_duelo(LANCERO, HONDERO, 1000, 900)
	_esperar("el duelo lancero-hondero termina antes de los 900 ticks", resultado1["ticks"] < 900, true)
	_esperar("alguien muere (no quedan los dos con vida)", resultado1["vida_a"] <= 0 or resultado1["vida_b"] <= 0, true)
	_esperar("el duelo lancero-hondero es reproducible por hash (misma corrida)", resultado2["hash"], resultado1["hash"])
	_esperar("mismos ticks en ambas corridas", resultado2["ticks"], resultado1["ticks"])
	_esperar("misma vida final del lancero en ambas corridas", resultado2["vida_a"], resultado1["vida_a"])
	_esperar("misma vida final del hondero en ambas corridas", resultado2["vida_b"], resultado1["vida_b"])

func _test_duelo_boleador_contra_hondero() -> void:
	var resultado1: Dictionary = _correr_duelo(BOLEADOR, HONDERO, 1000, 900)
	var resultado2: Dictionary = _correr_duelo(BOLEADOR, HONDERO, 1000, 900)
	_esperar("el duelo boleador-hondero termina antes de los 900 ticks", resultado1["ticks"] < 900, true)
	_esperar("alguien muere (no quedan los dos con vida)", resultado1["vida_a"] <= 0 or resultado1["vida_b"] <= 0, true)
	_esperar("el duelo boleador-hondero es reproducible por hash (misma corrida)", resultado2["hash"], resultado1["hash"])
	_esperar("mismos ticks en ambas corridas", resultado2["ticks"], resultado1["ticks"])
	_esperar("misma vida final del boleador en ambas corridas", resultado2["vida_a"], resultado1["vida_a"])
	_esperar("misma vida final del hondero en ambas corridas", resultado2["vida_b"], resultado1["vida_b"])

func _test_ralentizacion() -> void:
	var ent := Entidades.new()
	var id_u: int = ent.crear(5, 0, 0, 0, 85, 560, 35)
	var i: int = ent.indice_de(id_u)
	_esperar("sin ralentizacion, la velocidad efectiva es la normal", SistemaCombate.velocidad_efectiva(ent, i), 560)

	SistemaCombate.aplicar_ralentizacion(ent, i, 30, 30)
	_esperar("con 30% de ralentizacion, la velocidad baja a 70%", SistemaCombate.velocidad_efectiva(ent, i), (560 * 70) / 100)

	# una ralentizacion mas debil no reemplaza a la mas fuerte activa
	SistemaCombate.aplicar_ralentizacion(ent, i, 10, 30)
	_esperar("una ralentizacion mas debil no la reemplaza", ent.ralentizacion_pct[i], 30)

	for _t in range(30):
		SistemaCombate.avanzar_temporizadores(ent)
	_esperar("la ralentizacion termina tras sus ticks y la velocidad vuelve a la normal", SistemaCombate.velocidad_efectiva(ent, i), 560)

func _initialize() -> void:
	_test_formula_de_dano()
	_test_bonus_por_id_o_clase()
	_test_duelo_lancero_contra_hondero()
	_test_duelo_boleador_contra_hondero()
	_test_ralentizacion()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
