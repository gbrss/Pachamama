## Test headless de la tarea 13 del M1: poderes divinos con costo,
## cooldown, primer uso gratis y descuento por ayni generosa. Aceptacion
## de docs/BACKLOG_MVP.md: los tres poderes del MVP funcionan por
## comandos, el primer uso no descuenta favor y el Temblor baja el ayni.
##   godot --headless --path game --script res://tests/test_poderes.gd
extends SceneTree

var fallos: int = 0

const NIVELES_AYNI: Array = [
	{"id": "dormida", "desde": 0, "hasta": 24},
	{"id": "atenta", "desde": 25, "hasta": 59, "anden_pct": 10},
	{"id": "generosa", "desde": 60, "hasta": 100, "anden_pct": 20, "descuento_poderes_pct": 20},
]

const LUZ_DEL_AMANECER: Dictionary = {
	"codigo": 201, "edad": 1, "costo_favor": 15, "cooldown_ticks": 2700,
	"primer_uso_gratis": true, "ofensivo": false,
}
const TEMBLOR_DEL_APU: Dictionary = {
	"codigo": 202, "edad": 2, "costo_favor": 20, "cooldown_ticks": 3600,
	"primer_uso_gratis": true, "ofensivo": true,
}
const CAMINO_DE_ESTRELLAS: Dictionary = {
	"codigo": 203, "edad": 2, "costo_favor": 15, "cooldown_ticks": 2700,
	"primer_uso_gratis": true, "ofensivo": false,
}

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _jugador_con_favor(favor_inicial: int, edad: int) -> Jugadores:
	var jugadores := Jugadores.new(2)
	jugadores.favor[0] = favor_inicial
	jugadores.edad[0] = edad
	return jugadores

## Los tres poderes del MVP funcionan por comandos: el primer uso no
## descuenta favor.
func _test_los_tres_poderes_funcionan_y_el_primer_uso_es_gratis() -> void:
	for datos_poder in [LUZ_DEL_AMANECER, TEMBLOR_DEL_APU, CAMINO_DE_ESTRELLAS]:
		var jugadores := _jugador_con_favor(0, Jugadores.EDAD_CLASICA)
		var estado_poderes: Dictionary = {}
		var r: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, 0, datos_poder, jugadores, 100, NIVELES_AYNI)
		_esperar("el poder %d funciona aunque el jugador no tenga favor" % int(datos_poder["codigo"]), r["ok"], true)
		_esperar("el primer uso del poder %d es gratis" % int(datos_poder["codigo"]), r["gratis"], true)
		_esperar("el primer uso del poder %d no descuenta favor" % int(datos_poder["codigo"]), jugadores.favor[0], 0)

func _test_el_segundo_uso_cobra_favor_y_respeta_el_cooldown() -> void:
	var jugadores := _jugador_con_favor(100, Jugadores.EDAD_ARCAICA)
	var estado_poderes: Dictionary = {}
	SistemaPoderes.intentar_usar(estado_poderes, 0, LUZ_DEL_AMANECER, jugadores, 100, NIVELES_AYNI)
	_esperar("tras el primer uso el favor sigue en 100", jugadores.favor[0], 100)

	var r_inmediato: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, 0, LUZ_DEL_AMANECER, jugadores, 100, NIVELES_AYNI)
	_esperar("usarlo de nuevo antes del cooldown se ignora", r_inmediato["ok"], false)
	_esperar("el favor no cambia si se ignora", jugadores.favor[0], 100)

	for _t in range(2700):
		SistemaPoderes.avanzar_cooldowns(estado_poderes)
	var r_segundo: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, 0, LUZ_DEL_AMANECER, jugadores, 100, NIVELES_AYNI)
	_esperar("tras el cooldown se puede volver a usar", r_segundo["ok"], true)
	_esperar("el segundo uso ya no es gratis", r_segundo["gratis"], false)
	_esperar("el segundo uso cobra los 15 de favor", jugadores.favor[0], 100 - 15)

func _test_descuento_por_ayni_generosa() -> void:
	var jugadores := _jugador_con_favor(100, Jugadores.EDAD_ARCAICA)
	jugadores.ayni[0] = 60 # tierra generosa: 20% de descuento
	var estado_poderes: Dictionary = {}
	SistemaPoderes.intentar_usar(estado_poderes, 0, LUZ_DEL_AMANECER, jugadores, 100, NIVELES_AYNI) # primer uso gratis
	for _t in range(2700):
		SistemaPoderes.avanzar_cooldowns(estado_poderes)
	var r: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, 0, LUZ_DEL_AMANECER, jugadores, 100, NIVELES_AYNI)
	_esperar("con ayni generosa el segundo uso cuesta 20% menos (12 de 15)", r["costo_pagado"], 12)
	_esperar("se descuenta el costo con el 20% de rebaja", jugadores.favor[0], 100 - 12)

## El Temblor del Apu, poder ofensivo, baja el ayni en 5.
func _test_el_temblor_baja_el_ayni() -> void:
	var jugadores := _jugador_con_favor(100, Jugadores.EDAD_CLASICA)
	jugadores.ayni[0] = 50
	var estado_poderes: Dictionary = {}
	SistemaPoderes.intentar_usar(estado_poderes, 0, TEMBLOR_DEL_APU, jugadores, 100, NIVELES_AYNI)
	_esperar("usar el Temblor (ofensivo) baja el ayni en 5", jugadores.ayni[0], 45)

	var jugadores_pasivo := _jugador_con_favor(100, Jugadores.EDAD_CLASICA)
	jugadores_pasivo.ayni[0] = 50
	var estado_poderes_pasivo: Dictionary = {}
	SistemaPoderes.intentar_usar(estado_poderes_pasivo, 0, CAMINO_DE_ESTRELLAS, jugadores_pasivo, 100, NIVELES_AYNI)
	_esperar("usar un poder no ofensivo no cambia el ayni", jugadores_pasivo.ayni[0], 50)

func _test_edad_insuficiente_ignora_el_poder() -> void:
	var jugadores := _jugador_con_favor(100, Jugadores.EDAD_ARCAICA)
	var estado_poderes: Dictionary = {}
	var r: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, 0, TEMBLOR_DEL_APU, jugadores, 100, NIVELES_AYNI)
	_esperar("el Temblor (edad 2) se ignora en Edad Arcaica", r["ok"], false)
	_esperar("no se cobra nada si se ignora por edad", jugadores.favor[0], 100)

func _initialize() -> void:
	_test_los_tres_poderes_funcionan_y_el_primer_uso_es_gratis()
	_test_el_segundo_uso_cobra_favor_y_respeta_el_cooldown()
	_test_descuento_por_ayni_generosa()
	_test_el_temblor_baja_el_ayni()
	_test_edad_insuficiente_ignora_el_poder()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
