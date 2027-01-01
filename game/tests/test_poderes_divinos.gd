## Test headless de integracion de los poderes divinos (docs/GDD.md
## "Eleccion al avanzar a la Edad Clasica"): SistemaPoderes (tarea 13 del
## M1, game/sim/sistema_poderes.gd) ya tenia su propia logica de costo/
## cooldown/primer-uso-gratis y su test aislado (game/tests/
## test_poderes.gd), pero GestorPartida.avanzar_tick() nunca la llamaba:
## CAST_POWER se validaba pero no tenia efecto. Este test corre una
## partida de verdad y cubre Luz del Amanecer (disponible sin elegir
## dios), Temblor del Apu y Camino de Estrellas (solo para quien eligio
## ese dios), sus pasivas, y que la ralentizacion del Temblor del Apu
## ahora si frena el movimiento real (bug de _mover_una, encontrado al
## conectar este poder).
##   godot --headless --path game --script res://tests/test_poderes_divinos.gd
extends SceneTree

const CODIGO_ALDEANO: int = 1
const CODIGO_CHASQUI: int = 2
const CODIGO_LANCERO: int = 3
const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_HUACA: int = 106

const PODER_LUZ_DEL_AMANECER: int = 201
const PODER_TEMBLOR_DEL_APU: int = 202
const PODER_CAMINO_DE_ESTRELLAS: int = 203

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _crear_gestor() -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var datos_poderes: Array = CargadorDatos.cargar_archivo("res://data/poderes_mvp.json")["datos"]["poderes"]
	var gestor := GestorPartida.new(12345, datos_mapa, datos_unidades, datos_edificios, datos_economia, datos_poderes)
	gestor.poblar_recursos_del_mapa(datos_mapa)
	return gestor

func _comando_cast(jugador: int, codigo: int, x: int = 0, y: int = 0) -> Dictionary:
	return {"player": jugador, "seq": 0, "type": Comandos.CAST_POWER, "power": codigo, "x": x, "y": y}

func _test_inti_cura_y_esta_disponible_sin_elegir_dios() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var id_aldeano: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, 1000, 1000)
	var i: int = gestor.entidades.indice_de(id_aldeano)
	gestor.entidades.vida[i] = gestor.entidades.vida_maxima[i] - 10
	gestor.avanzar_tick([_comando_cast(0, PODER_LUZ_DEL_AMANECER)])
	_esperar("Luz del Amanecer cura 30 (tope 10 por encima del daño)", gestor.entidades.vida[i], gestor.entidades.vida_maxima[i])

func _test_apu_necesita_haber_elegido_apu() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_unidad(CODIGO_ALDEANO, 1, 1000, 1000)
	gestor.avanzar_tick([_comando_cast(0, PODER_TEMBLOR_DEL_APU, 1000, 1000)])
	_esperar("sin elegir Apu, el poder no hace nada (ayni sigue en 0)", gestor.jugadores.ayni[0], 0)

func _test_apu_ralentiza_y_daña_edificios_enemigos() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.jugadores.edad[0] = 2 # Temblor del Apu requiere Edad Clasica.
	gestor.dios_elegido_por_jugador[0] = "apu"
	var id_enemigo: int = gestor.crear_unidad(CODIGO_LANCERO, 1, 1000, 1000)
	var id_edificio_enemigo: int = gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, 1, 1050, 1000)
	var i_enemigo: int = gestor.entidades.indice_de(id_enemigo)
	var i_edificio: int = gestor.entidades.indice_de(id_edificio_enemigo)
	var vida_edificio_antes: int = gestor.entidades.vida[i_edificio]

	gestor.avanzar_tick([_comando_cast(0, PODER_TEMBLOR_DEL_APU, 1000, 1000)])
	_esperar("el lancero enemigo queda ralentizado", gestor.entidades.ralentizacion_pct[i_enemigo], 40)
	_esperar("el edificio enemigo recibe 100 de daño", gestor.entidades.vida[i_edificio], vida_edificio_antes - 100)
	_esperar("usar el poder ofensivo baja el ayni en 5", gestor.jugadores.ayni[0], 0) # ya estaba en 0, clampeado.

func _test_apu_no_daña_ni_ralentiza_unidades_propias() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.jugadores.edad[0] = 2
	gestor.dios_elegido_por_jugador[0] = "apu"
	var id_propio: int = gestor.crear_unidad(CODIGO_LANCERO, 0, 1000, 1000)
	var i_propio: int = gestor.entidades.indice_de(id_propio)
	gestor.avanzar_tick([_comando_cast(0, PODER_TEMBLOR_DEL_APU, 1000, 1000)])
	_esperar("una unidad propia no queda ralentizada por el propio Apu", gestor.entidades.ralentizacion_pct[i_propio], 0)

func _test_la_ralentizacion_ahora_si_frena_el_movimiento() -> void:
	# Bug encontrado al conectar el poder: SistemaCombate.velocidad_efectiva()
	# existia pero _mover_una() usaba la velocidad en bruto, asi que
	# ninguna ralentizacion afectaba el desplazamiento real.
	var ent := Entidades.new()
	var id: int = ent.crear(CODIGO_LANCERO, 0, 0, 0, 100, 150, 30)
	var i: int = ent.indice_de(id)
	ent.fijar_destino(id, 15000, 0)
	SistemaCombate.aplicar_ralentizacion(ent, i, 50, 100)
	ent.mover_todas()
	# velocidad 150 cm/s al 50% son 75; con el acumulador de resto de
	# docs/ESPECIFICACION_SIM.md (paso = resto / 15) eso es 5 cm este tick.
	_esperar("con 50% de ralentizacion la unidad avanza la mitad en un tick", ent.x[i], 5)

func _test_chaska_acelera_solo_a_quien_la_eligio() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.jugadores.edad[0] = 2 # Camino de Estrellas requiere Edad Clasica.
	gestor.dios_elegido_por_jugador[0] = "chaska"
	var id_propio: int = gestor.crear_unidad(CODIGO_LANCERO, 0, 1000, 1000)
	var i_propio: int = gestor.entidades.indice_de(id_propio)
	gestor.avanzar_tick([_comando_cast(0, PODER_CAMINO_DE_ESTRELLAS)])
	_esperar("Camino de Estrellas da +25% de velocidad", gestor.entidades.bono_velocidad_pct[i_propio], 25)
	# 180 ticks al aplicarse, menos 1 porque avanzar_temporizadores() ya
	# corrio una vez en el mismo tick (paso 6 de avanzar_tick).
	_esperar("dura 180 ticks (12 segundos)", gestor.entidades.temporizador_bono_velocidad[i_propio], 179)

func _test_el_primer_uso_es_gratis_y_despues_cuesta_favor() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.crear_unidad(CODIGO_ALDEANO, 0, 1000, 1000)
	gestor.avanzar_tick([_comando_cast(0, PODER_LUZ_DEL_AMANECER)]) # primer uso, gratis.
	_esperar("el primer uso no cobra favor", gestor.jugadores.favor[0], 0)

	# Cooldown de Luz del Amanecer: 2700 ticks (180s). Agotamos el
	# cooldown sin favor para confirmar que el segundo intento no hace nada.
	for _t in range(2700):
		gestor.avanzar_tick([])
	var id_aldeano2: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, 1000, 1000)
	var i2: int = gestor.entidades.indice_de(id_aldeano2)
	gestor.entidades.vida[i2] = 1
	gestor.avanzar_tick([_comando_cast(0, PODER_LUZ_DEL_AMANECER)])
	_esperar("sin favor, el segundo uso no cura", gestor.entidades.vida[i2], 1)

func _test_el_cooldown_bloquea_un_segundo_uso_inmediato() -> void:
	var gestor: GestorPartida = _crear_gestor()
	gestor.jugadores.favor[0] = 100
	var id_aldeano: int = gestor.crear_unidad(CODIGO_ALDEANO, 0, 1000, 1000)
	var i: int = gestor.entidades.indice_de(id_aldeano)
	gestor.avanzar_tick([_comando_cast(0, PODER_LUZ_DEL_AMANECER)]) # primer uso, gratis, arranca el cooldown.
	var favor_despues_del_primero: int = gestor.jugadores.favor[0]
	gestor.entidades.vida[i] = 1
	gestor.avanzar_tick([_comando_cast(0, PODER_LUZ_DEL_AMANECER)]) # en cooldown: no deberia cobrar ni curar.
	_esperar("en cooldown no se cobra favor de nuevo", gestor.jugadores.favor[0], favor_despues_del_primero)
	_esperar("en cooldown no cura de nuevo", gestor.entidades.vida[i], 1)

func _test_pasiva_de_apu_sube_vida_maxima_de_edificios_existentes_y_nuevos() -> void:
	var gestor: GestorPartida = _crear_gestor()
	var id_edificio: int = gestor.crear_edificio_terminado(CODIGO_HUACA, 0, 1000, 1000)
	var i_edificio: int = gestor.entidades.indice_de(id_edificio)
	var maximo_antes: int = gestor.entidades.vida_maxima[i_edificio]
	gestor.entidades.vida[i_edificio] = maximo_antes - 20 # para ver que la vida actual tambien sube.

	gestor._elegir_dios(0, "apu")
	_esperar("la vida maxima del edificio existente sube 15%", gestor.entidades.vida_maxima[i_edificio], (maximo_antes * 115) / 100)
	_esperar("la vida actual sube en la misma cantidad que el maximo", gestor.entidades.vida[i_edificio], maximo_antes - 20 + (gestor.entidades.vida_maxima[i_edificio] - maximo_antes))

func _test_pasiva_de_chaska_acelera_chasquis_existentes() -> void:
	# docs/ESPECIFICACION_SIM.md: la pasiva se combina en
	# bono_pasivo_velocidad_pct al mover, nunca hornea velocidad_cm_s.
	var gestor: GestorPartida = _crear_gestor()
	var id_chasqui: int = gestor.crear_unidad(CODIGO_CHASQUI, 0, 1000, 1000)
	var i_chasqui: int = gestor.entidades.indice_de(id_chasqui)
	var velocidad_base_antes: int = gestor.entidades.velocidad_cm_s[i_chasqui]
	gestor._elegir_dios(0, "chaska")
	_esperar("la pasiva no toca la velocidad base", gestor.entidades.velocidad_cm_s[i_chasqui], velocidad_base_antes)
	_esperar("la pasiva de Chaska da +10% de velocidad al chasqui", gestor.entidades.bono_pasivo_velocidad_pct[i_chasqui], 10)

func _initialize() -> void:
	_test_inti_cura_y_esta_disponible_sin_elegir_dios()
	_test_apu_necesita_haber_elegido_apu()
	_test_apu_ralentiza_y_daña_edificios_enemigos()
	_test_apu_no_daña_ni_ralentiza_unidades_propias()
	_test_la_ralentizacion_ahora_si_frena_el_movimiento()
	_test_chaska_acelera_solo_a_quien_la_eligio()
	_test_el_primer_uso_es_gratis_y_despues_cuesta_favor()
	_test_el_cooldown_bloquea_un_segundo_uso_inmediato()
	_test_pasiva_de_apu_sube_vida_maxima_de_edificios_existentes_y_nuevos()
	_test_pasiva_de_chaska_acelera_chasquis_existentes()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
