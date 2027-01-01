## Playtest automatizado de la tarea 30 del M4 (cierra el MVP). No es un
## test de aceptacion (no falla tools/run_tests.sh si cambia un numero):
## corre varias partidas completas de IaSimple contra IaSimple y junta
## los datos que pide la aceptacion de docs/BACKLOG_MVP.md.
##
## Limite real de este entorno, dicho sin vueltas: no hay jugadores
## humanos para probar "comprension del ayni". Eso necesita un playtest
## de verdad con personas; lo que sigue mide todo lo demas (duracion,
## edad de avance, uso de poderes, control de la huaca neutral) jugando
## muchas partidas IA contra IA.
##   godot --headless --path game --script res://tests/playtest_simulado.gd
extends SceneTree

const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_ALDEANO: int = 1
const TICKS_POR_SEGUNDO: int = 15
const MINUTOS_MAXIMOS: int = 15
const TICKS_MAXIMOS: int = MINUTOS_MAXIMOS * 60 * TICKS_POR_SEGUNDO
const CANTIDAD_PARTIDAS: int = 3

func _crear_gestor(semilla: int) -> GestorPartida:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var gestor := GestorPartida.new(semilla, datos_mapa, datos_unidades, datos_edificios, datos_economia)
	gestor.poblar_recursos_del_mapa(datos_mapa)
	var inicio: Dictionary = datos_economia["inicio"]
	for jugador in range(2):
		gestor.fijar_recursos_iniciales(jugador, int(inicio["comida"]) * 1000, int(inicio["madera"]) * 1000, int(inicio["oro"]) * 1000, int(inicio["poblacion_maxima"]))
	for base in datos_mapa["bases"]:
		var jugador: int = int(base["jugador"])
		var centro: Array = base["centro_ayllu_m"]
		gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, jugador, int(centro[0]) * 100, int(centro[1]) * 100)
		for pos_aldeano in base["aldeanos_m"]:
			gestor.crear_unidad(CODIGO_ALDEANO, jugador, int(pos_aldeano[0]) * 100, int(pos_aldeano[1]) * 100)
	return gestor

func _initialize() -> void:
	var duraciones_ticks: Array = []
	var ticks_avance_edad: Array = [] # uno por jugador que llego a avanzar, de todas las partidas
	var partidas_sin_ganador: int = 0
	var cast_power_total: int = 0 # IaSimple no manda CAST_POWER todavia (ver docs/DECISIONES.md): siempre da 0.

	for numero_partida in range(CANTIDAD_PARTIDAS):
		var gestor: GestorPartida = _crear_gestor(1000 + numero_partida)
		var ias: Array = [IaSimple.new(0), IaSimple.new(1)]
		var edad_anterior: Array = [gestor.jugadores.edad[0], gestor.jugadores.edad[1]]
		var tick_final: int = TICKS_MAXIMOS
		var hubo_ganador: bool = false

		for t in range(1, TICKS_MAXIMOS + 1):
			var comandos: Array = []
			for ia in ias:
				comandos.append_array(ia.decidir(gestor))
			gestor.avanzar_tick(comandos)

			for jugador in range(2):
				if gestor.jugadores.edad[jugador] != edad_anterior[jugador]:
					edad_anterior[jugador] = gestor.jugadores.edad[jugador]
					ticks_avance_edad.append(t)

			var vivo0: bool = _tiene_centro_ayllu(gestor, 0)
			var vivo1: bool = _tiene_centro_ayllu(gestor, 1)
			if not vivo0 or not vivo1:
				tick_final = t
				hubo_ganador = true
				break

		duraciones_ticks.append(tick_final)
		if not hubo_ganador:
			partidas_sin_ganador += 1
		print("partida %d: duro %.1f minutos (%d ticks), %s" % [
			numero_partida + 1, tick_final / float(TICKS_POR_SEGUNDO) / 60.0, tick_final,
			"hubo ganador" if hubo_ganador else "sin ganador al limite de %d minutos" % MINUTOS_MAXIMOS,
		])

	var duracion_media_min: float = 0.0
	for d in duraciones_ticks:
		duracion_media_min += d
	duracion_media_min = duracion_media_min / duraciones_ticks.size() / float(TICKS_POR_SEGUNDO) / 60.0

	var minuto_avance_medio: float = -1.0
	if not ticks_avance_edad.is_empty():
		var suma: float = 0.0
		for t in ticks_avance_edad:
			suma += t
		minuto_avance_medio = suma / ticks_avance_edad.size() / float(TICKS_POR_SEGUNDO) / 60.0

	print("")
	print("=== INFORME (%d partidas IaSimple vs IaSimple) ===" % CANTIDAD_PARTIDAS)
	print("Duracion media: %.1f minutos" % duracion_media_min)
	if minuto_avance_medio >= 0.0:
		print("Edad Clasica alcanzada %d veces (de %d jugadores x %d partidas posibles), minuto medio: %.1f" % [ticks_avance_edad.size(), 2, CANTIDAD_PARTIDAS, minuto_avance_medio])
	else:
		print("Edad Clasica: NINGUN jugador la alcanzo en ninguna partida")
	print("Partidas sin ganador al limite de %d minutos: %d de %d" % [MINUTOS_MAXIMOS, partidas_sin_ganador, CANTIDAD_PARTIDAS])
	print("Poderes usados (CAST_POWER): %d (IaSimple no los manda todavia: ver docs/DECISIONES.md)" % cast_power_total)
	print("Tiempo de control de la huaca neutral: NO MEDIBLE. SistemaHuacaNeutral (game/sim/sistema_huaca_neutral.gd) existe y tiene tests aislados, pero GestorPartida.avanzar_tick() nunca lo llama: la huaca neutral nunca cambia de dueno en una partida real. Hueco a cerrar antes del proximo playtest.")
	print("Comprension del ayni: NO MEDIBLE por simulacion. Requiere jugadores humanos; no hay ninguno en este entorno. No se corta la mecanica por falta de datos (cortarla sin evidencia seria peor que no medirla).")
	quit(0)

func _tiene_centro_ayllu(gestor: GestorPartida, jugador: int) -> bool:
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == jugador and gestor.entidades.tipo[i] == CODIGO_CENTRO_AYLLU:
			return true
	return false
