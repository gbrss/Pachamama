## Orquestador de una partida completa (tarea 17 del M2, primer paso:
## docs/ARQUITECTURA.md "Orden fijo de sistemas por tick"). Conecta los
## comandos del jugador con las entidades y llama a los sistemas de
## simulacion en el orden canonico. Sin nodos de Godot, sin Time, sin
## float: la interfaz solo lo construye, le manda comandos y lee su estado.
##
## Alcance deliberado de este primer paso (ver resumen de la sesion que lo
## crea): solo MOVE, ATTACK_MOVE, ATTACK_TARGET, STOP y SURRENDER estan
## conectados. GATHER, BUILD, TRAIN, RESEARCH_AGE, CAST_POWER, SET_RALLY,
## CANCEL_QUEUE, CANCEL_AGE, REPAIR y OFFER se validan pero no hacen nada
## todavia: cada uno se conecta en su propio commit futuro, junto con el
## sistema que ya existe para el (produccion, economia, poderes...).
## El movimiento tampoco usa flow field todavia: cada unidad va en linea
## recta a su destino (SistemaMovimiento con campo de flujo real queda
## pendiente para cuando la interfaz pueda agrupar ordenes por destino).
class_name GestorPartida
extends RefCounted

const VERSION_SIM: int = 1
const TICKS_POR_HASH: int = 15

var tick: int = 0
var rng: RngXorshift64
var entidades: Entidades
var mapa: Mapa
var proyectiles: Proyectiles
var jugadores: Jugadores
var datos_unidades_por_codigo: Dictionary = {}
var datos_edificios_por_codigo: Dictionary = {}
var ganador: int = SistemaVictoria.SIGUE

func _init(semilla: int, datos_mapa: Dictionary, lista_datos_unidades: Array, lista_datos_edificios: Array) -> void:
	rng = RngXorshift64.new(semilla)
	entidades = Entidades.new()
	mapa = Mapa.new(datos_mapa)
	proyectiles = Proyectiles.new()
	jugadores = Jugadores.new(2)
	for datos_unidad in lista_datos_unidades:
		datos_unidades_por_codigo[int(datos_unidad["codigo"])] = datos_unidad
	for datos_edificio in lista_datos_edificios:
		datos_edificios_por_codigo[int(datos_edificio["codigo"])] = datos_edificio

## Recursos y poblacion iniciales de un jugador (game/data/economia_mvp.json
## "inicio"), para que la interfaz tenga algo real que mostrar en el HUD
## (tarea 18 del M2) desde el primer tick. La economia en si (recolectar,
## gastar) sigue pendiente: ver el docstring de arriba.
func fijar_recursos_iniciales(jugador: int, comida_milli: int, madera_milli: int, oro_milli: int, poblacion_maxima: int) -> void:
	jugadores.comida_milli[jugador] = comida_milli
	jugadores.madera_milli[jugador] = madera_milli
	jugadores.oro_milli[jugador] = oro_milli
	jugadores.poblacion_maxima[jugador] = poblacion_maxima

## Poblacion ocupada por las unidades vivas del jugador (campo "poblacion"
## de game/data/unidades_mvp.json). Los edificios no ocupan poblacion.
func poblacion_usada_de(jugador: int) -> int:
	var total: int = 0
	for i in range(entidades.cantidad()):
		if entidades.dueño[i] != jugador:
			continue
		var datos_unidad: Dictionary = datos_unidades_por_codigo.get(entidades.tipo[i], {})
		total += int(datos_unidad.get("poblacion", 0))
	return total

## Datos de balance (game/data/unidades_mvp.json o edificios_mvp.json) de
## un tipo de entidad, para que la interfaz pueda mostrar nombre/vida/etc.
## sin duplicar los JSON.
func datos_de_tipo(tipo: int) -> Dictionary:
	if datos_unidades_por_codigo.has(tipo):
		return datos_unidades_por_codigo[tipo]
	return datos_edificios_por_codigo.get(tipo, {})

## Crea una unidad ya entrenada (fuera de cola), para armar escenarios y
## para cuando la interfaz coloque la base inicial de cada jugador.
func crear_unidad(codigo_tipo: int, dueño: int, x_cm: int, y_cm: int) -> int:
	var datos_unidad: Dictionary = datos_unidades_por_codigo[codigo_tipo]
	return entidades.crear(codigo_tipo, dueño, x_cm, y_cm, int(datos_unidad["vida"]), int(datos_unidad["velocidad_cm_s"]), int(datos_unidad["radio_cm"]))

## Crea un edificio ya terminado (sin cola de construccion), con el mismo
## proposito que crear_unidad.
func crear_edificio_terminado(codigo_tipo: int, dueño: int, x_cm: int, y_cm: int) -> int:
	var datos_edificio: Dictionary = datos_edificios_por_codigo[codigo_tipo]
	var id_nuevo: int = entidades.crear_edificio(codigo_tipo, dueño, x_cm, y_cm, int(datos_edificio["vida"]), 0)
	entidades.radio_cm[entidades.indice_de(id_nuevo)] = int(datos_edificio.get("radio_cm", 0))
	return id_nuevo

## Aplica los comandos de un tick (orden canonico de docs/ARQUITECTURA.md
## "Orden fijo de sistemas por tick") y retorna el hash de estado si el
## tick resultante corresponde a uno de hash, o null si no.
func avanzar_tick(comandos: Array) -> Variant:
	tick += 1

	# 1. Aplicar comandos del tick.
	var ordenados: Array = comandos.duplicate()
	ordenados.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["player"] != b["player"]:
			return a["player"] < b["player"]
		return a["seq"] < b["seq"])
	for comando in ordenados:
		_aplicar_comando(comando)

	# 2. Produccion y avance de edad: pendiente (ver docstring de arriba).
	# 3. Economia: pendiente.

	# 4. Movimiento (linea recta, sin flow field todavia: ver docstring).
	entidades.mover_todas()
	SistemaSeparacion.separar_todas(entidades, mapa)

	# 5. Adquisicion de objetivos: perseguir al objetivo vivo asignado.
	_perseguir_objetivos()

	# 6. Combate y proyectiles.
	SistemaCombate.avanzar_temporizadores(entidades)
	_atacar_objetivos_en_rango()
	SistemaCombate.resolver_impactos(entidades, proyectiles)

	# 7. Poderes divinos: pendiente.

	# 8. Muertes y limpieza.
	_limpiar_muertas()

	# 9. Condicion de victoria.
	if ganador == SistemaVictoria.SIGUE:
		ganador = SistemaVictoria.verificar_fin_de_partida(entidades)

	# 10. Hash de estado cuando corresponda.
	if tick % TICKS_POR_HASH == 0:
		return _hash_estado()
	return null

func _aplicar_comando(comando: Dictionary) -> void:
	if not Comandos.es_valido(comando):
		return
	var jugador: int = int(comando.get("player", -1))
	match int(comando["type"]):
		Comandos.MOVE, Comandos.ATTACK_MOVE:
			for id_unidad in comando.get("units", []):
				var i: int = entidades.indice_de(id_unidad)
				if i == -1 or entidades.dueño[i] != jugador:
					continue
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				entidades.fijar_destino(id_unidad, int(comando["x"]), int(comando["y"]))
		Comandos.ATTACK_TARGET:
			var id_objetivo: int = int(comando.get("target", Entidades.SIN_OBJETIVO))
			if not entidades.existe(id_objetivo):
				return
			for id_unidad in comando.get("units", []):
				var i: int = entidades.indice_de(id_unidad)
				if i == -1 or entidades.dueño[i] != jugador or id_unidad == id_objetivo:
					continue
				entidades.objetivo_id[i] = id_objetivo
		Comandos.STOP:
			for id_unidad in comando.get("units", []):
				var i: int = entidades.indice_de(id_unidad)
				if i == -1 or entidades.dueño[i] != jugador:
					continue
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				entidades.fijar_destino(id_unidad, entidades.x[i], entidades.y[i])
		Comandos.SURRENDER:
			if ganador == SistemaVictoria.SIGUE:
				ganador = SistemaVictoria.procesar_rendicion(jugador)
		Comandos.GATHER, Comandos.BUILD, Comandos.TRAIN, Comandos.RESEARCH_AGE, \
		Comandos.CAST_POWER, Comandos.SET_RALLY, Comandos.CANCEL_QUEUE, \
		Comandos.CANCEL_AGE, Comandos.REPAIR, Comandos.OFFER:
			pass # Pendiente: ver docstring de arriba.

func _perseguir_objetivos() -> void:
	for i in range(entidades.cantidad()):
		var id_objetivo: int = entidades.objetivo_id[i]
		if id_objetivo == Entidades.SIN_OBJETIVO:
			continue
		var j: int = entidades.indice_de(id_objetivo)
		if j == -1:
			entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
			continue
		entidades.destino_x[i] = entidades.x[j]
		entidades.destino_y[i] = entidades.y[j]

func _atacar_objetivos_en_rango() -> void:
	for i in range(entidades.cantidad()):
		var id_objetivo: int = entidades.objetivo_id[i]
		if id_objetivo == Entidades.SIN_OBJETIVO:
			continue
		var j: int = entidades.indice_de(id_objetivo)
		if j == -1:
			entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
			continue
		var datos_atacante: Dictionary = datos_de_tipo(entidades.tipo[i])
		var datos_objetivo: Dictionary = datos_de_tipo(entidades.tipo[j])
		SistemaCombate.avanzar_ataque(entidades, i, j, datos_atacante, datos_objetivo, proyectiles)

func _limpiar_muertas() -> void:
	var ids_muertos: Array = []
	for i in range(entidades.cantidad()):
		if entidades.vida[i] <= 0:
			ids_muertos.append(entidades.id[i])
	for id_muerto in ids_muertos:
		entidades.matar(id_muerto)

func _hash_estado() -> int:
	var h: int = HashFnv1a.inicio()
	h = HashFnv1a.con_entero(h, VERSION_SIM)
	h = HashFnv1a.con_entero(h, tick)
	h = HashFnv1a.con_entero(h, rng.estado)
	h = HashFnv1a.con_entero(h, entidades.proximo_id())
	h = HashFnv1a.con_entero(h, ganador)
	for i in range(entidades.cantidad()):
		h = HashFnv1a.con_entero(h, entidades.id[i])
		h = HashFnv1a.con_entero(h, entidades.x[i])
		h = HashFnv1a.con_entero(h, entidades.y[i])
		h = HashFnv1a.con_entero(h, entidades.vida[i])
	return h
