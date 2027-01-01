## Orquestador de una partida completa (tarea 17 del M2, primer paso;
## economia conectada despues a pedido del usuario: docs/ARQUITECTURA.md
## "Orden fijo de sistemas por tick"). Conecta los comandos del jugador con
## las entidades y llama a los sistemas de simulacion en el orden canonico.
## Sin nodos de Godot, sin Time, sin float: la interfaz solo lo construye,
## le manda comandos y lee su estado.
##
## Alcance deliberado: MOVE, ATTACK_MOVE, ATTACK_TARGET, STOP, SURRENDER,
## GATHER, BUILD, TRAIN, RESEARCH_AGE, OFFER y CAST_POWER estan
## conectados. SET_RALLY, CANCEL_QUEUE, CANCEL_AGE y REPAIR se validan
## pero todavia no hacen nada: cada uno se conecta en su propio commit
## futuro. El
## movimiento tampoco usa flow field todavia: cada unidad va en linea recta
## a su destino. El hash de estado cubre entidades, jugadores y nodos de
## recursos; las colas de produccion, el proceso de avance de edad, el
## contador de ofrenda y el modo de cada unidad todavia no entran al hash
## (conocido, pendiente de un commit de replay dedicado).
class_name GestorPartida
extends RefCounted

const VERSION_SIM: int = 1
const TICKS_POR_HASH: int = 15

## "Modo" economico de una unidad: de donde sale el codigo la interpreta,
## no Entidades (que es compartida por todos los sistemas del M1 y no
## necesita saber de colas ni ofrendas). objetivo_id guarda, segun el
## modo, un id de nodo de recursos (RECOLECTANDO) o un id de entidad
## (ATACANDO, CONSTRUYENDO, OFRENDANDO).
const MODO_NINGUNO: int = 0
const MODO_ATACANDO: int = 1
const MODO_RECOLECTANDO: int = 2
const MODO_CONSTRUYENDO: int = 3
const MODO_OFRENDANDO: int = 4

const RADIO_LLEGADA_ECONOMIA_CM: int = 200

const CODIGO_ALDEANO: int = 1
const CODIGO_HUACA: int = 106

var tick: int = 0
var rng: RngXorshift64
var entidades: Entidades
var mapa: Mapa
var proyectiles: Proyectiles
var jugadores: Jugadores
var nodos: NodosRecursos
var datos_unidades_por_codigo: Dictionary = {}
var datos_edificios_por_codigo: Dictionary = {}
var datos_economia: Dictionary = {}
var ganador: int = SistemaVictoria.SIGUE

var colas_produccion: Dictionary = {} # id_edificio:int -> Array de items de SistemaProduccion
var _procesos_avance_edad: Dictionary = {} # jugador:int -> Dictionary (ausente si no hay uno en curso)
var _contador_ofrenda_ticks: Dictionary = {0: 0, 1: 0}
var _modo_unidad: Dictionary = {} # id_unidad:int -> MODO_*
var _posicion_nodo: Dictionary = {} # id_nodo:int -> Vector2i en cm

## Huaca neutral (tarea 12 del M1, conectada recien ahora: ver
## docs/DECISIONES.md D39). Progreso con signo de -progreso_maximo
## (jugador 1) a +progreso_maximo (jugador 0); dueño() de
## SistemaHuacaNeutral decide quien la controla. Publicas para que la
## interfaz pueda leerlas sin escribirlas (docs/ARQUITECTURA.md).
var huaca_neutral_progreso: int = 0
var _huaca_neutral_resto: int = 0
var _huaca_neutral_contador_favor: int = 0
var _huaca_neutral_contador_ayni: int = 0

## Dios menor elegido por cada jugador al llegar a la Edad Clasica
## (docs/GDD.md "Eleccion al avanzar a la Edad Clasica"): "apu" o
## "chaska", ausente si todavia no eligio. _procesos_avance_edad lo
## guarda mientras el avance esta en curso, pero se borra al terminar;
## este diccionario es lo que queda despues, para CAST_POWER y las
## pasivas.
var dios_elegido_por_jugador: Dictionary = {}

## Estado externo de SistemaPoderes (tarea 13 del M1, game/sim/
## sistema_poderes.gd): "jugador:codigo" -> {"usado_antes", "cooldown_
## restante"}. datos_poderes_por_codigo sale de game/data/poderes_mvp.json.
var estado_poderes: Dictionary = {}
var datos_poderes_por_codigo: Dictionary = {}

func _init(semilla: int, datos_mapa: Dictionary, lista_datos_unidades: Array, lista_datos_edificios: Array, datos_economia_: Dictionary = {}, lista_datos_poderes: Array = []) -> void:
	rng = RngXorshift64.new(semilla)
	entidades = Entidades.new()
	mapa = Mapa.new(datos_mapa)
	proyectiles = Proyectiles.new()
	jugadores = Jugadores.new(2)
	nodos = NodosRecursos.new()
	datos_economia = datos_economia_
	for datos_poder in lista_datos_poderes:
		datos_poderes_por_codigo[int(datos_poder["codigo"])] = datos_poder
	for datos_unidad in lista_datos_unidades:
		datos_unidades_por_codigo[int(datos_unidad["codigo"])] = datos_unidad
	for datos_edificio in lista_datos_edificios:
		datos_edificios_por_codigo[int(datos_edificio["codigo"])] = datos_edificio

## Recursos y poblacion iniciales de un jugador (game/data/economia_mvp.json
## "inicio"), para que la interfaz tenga algo real que mostrar en el HUD
## desde el primer tick.
func fijar_recursos_iniciales(jugador: int, comida_milli: int, madera_milli: int, oro_milli: int, poblacion_maxima: int) -> void:
	jugadores.comida_milli[jugador] = comida_milli
	jugadores.madera_milli[jugador] = madera_milli
	jugadores.oro_milli[jugador] = oro_milli
	jugadores.poblacion_maxima[jugador] = poblacion_maxima

## Crea los nodos de recursos de cada cluster de game/data/
## mapa_valle_andino.json ("clusters_recursos"), con la cantidad por
## nodo de game/data/economia_mvp.json ("nodos").
## Cada cluster de docs/MAPA_VALLE_ANDINO.md ("Recursos") tiene varios
## nodos, no uno: el campo "nodos" dice cuantos y "radio_m" donde
## dispersarlos. Antes se creaba un solo nodo por cluster ignorando
## ambos campos, asi que el mapa real tenia muchos menos recursos de los
## que el diseño y el JSON describen (docs/DECISIONES.md D43): se
## agotaba por completo en minutos. La dispersion usa una semilla fija
## del mapa, no la de la partida (mismo mapa en todas las partidas, por
## docs/MAPA_VALLE_ANDINO.md).
const SEMILLA_DISPERSION_RECURSOS: int = 1847502711

func poblar_recursos_del_mapa(datos_mapa: Dictionary) -> void:
	var datos_nodos: Dictionary = datos_economia.get("nodos", {})
	var rng_mapa := RngXorshift64.new(SEMILLA_DISPERSION_RECURSOS)
	for cluster in datos_mapa.get("clusters_recursos", []):
		var tipo_str: String = str(cluster.get("tipo", ""))
		if not datos_nodos.has(tipo_str):
			continue
		var info: Dictionary = datos_nodos[tipo_str]
		var centro: Array = cluster["centro_m"]
		var centro_x_cm: int = int(centro[0]) * 100
		var centro_y_cm: int = int(centro[1]) * 100
		var radio_cm: int = int(cluster.get("radio_m", 0)) * 100
		var cantidad_nodos: int = max(1, int(cluster.get("nodos", 1)))
		for _n in range(cantidad_nodos):
			var desplazamiento: Vector2i = _punto_en_circulo(rng_mapa, radio_cm)
			var id_nodo: int = nodos.crear(int(info["codigo"]), int(info["cantidad"]))
			_posicion_nodo[id_nodo] = Vector2i(centro_x_cm + desplazamiento.x, centro_y_cm + desplazamiento.y)

## Un punto entero a radio_cm o menos del origen, por rechazo (sin sqrt
## ni flotantes): se sortea dentro del cuadrado que circunscribe el
## circulo y se descarta si cae fuera. Si radio_cm es 0, todos los nodos
## del cluster caen en el mismo punto.
func _punto_en_circulo(rng: RngXorshift64, radio_cm: int) -> Vector2i:
	if radio_cm <= 0:
		return Vector2i.ZERO
	for _intento in range(20):
		var x: int = rng.next_range(radio_cm * 2 + 1) - radio_cm
		var y: int = rng.next_range(radio_cm * 2 + 1) - radio_cm
		if x * x + y * y <= radio_cm * radio_cm:
			return Vector2i(x, y)
	return Vector2i.ZERO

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

## Modo economico/de combate actual de una unidad (MODO_*), para que un
## jugador IA (game/sim/ia_simple.gd) sepa si esta libre o ya ocupada sin
## tocar el Dictionary interno.
func modo_de(id_unidad: int) -> int:
	return _modo_unidad.get(id_unidad, MODO_NINGUNO)

## Posicion en cm de un nodo de recursos, o Vector2i(-1, -1) si no existe.
func posicion_de_nodo(id_nodo: int) -> Vector2i:
	return _posicion_nodo.get(id_nodo, Vector2i(-1, -1))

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

	# 2. Produccion y avance de edad.
	_avanzar_produccion_y_edad()

	# 3. Economia: recoleccion, construccion y ofrenda.
	_avanzar_economia()

	# 3b. Huaca neutral: captura por presencia y tributo a quien la controla.
	_avanzar_huaca_neutral()

	# 4. Movimiento (linea recta, sin flow field todavia: ver docstring).
	entidades.mover_todas()
	SistemaSeparacion.separar_todas(entidades, mapa)

	# 5. Adquisicion de objetivos: perseguir al objetivo vivo asignado,
	# sea de ataque, de recoleccion, de construccion o de ofrenda.
	_perseguir_objetivos()

	# 6. Combate y proyectiles.
	SistemaCombate.avanzar_temporizadores(entidades)
	_atacar_objetivos_en_rango()
	SistemaCombate.resolver_impactos(entidades, proyectiles)

	# 7. Poderes divinos: bajar cooldowns (CAST_POWER ya se aplico en el
	# paso 1, junto con el resto de los comandos del tick).
	SistemaPoderes.avanzar_cooldowns(estado_poderes)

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
				_modo_unidad.erase(id_unidad)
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
				_modo_unidad[id_unidad] = MODO_ATACANDO
				entidades.objetivo_id[i] = id_objetivo
		Comandos.STOP:
			for id_unidad in comando.get("units", []):
				var i: int = entidades.indice_de(id_unidad)
				if i == -1 or entidades.dueño[i] != jugador:
					continue
				_modo_unidad.erase(id_unidad)
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				entidades.fijar_destino(id_unidad, entidades.x[i], entidades.y[i])
		Comandos.SURRENDER:
			if ganador == SistemaVictoria.SIGUE:
				ganador = SistemaVictoria.procesar_rendicion(jugador)
		Comandos.GATHER:
			_aplicar_gather(jugador, comando)
		Comandos.BUILD:
			_aplicar_build(jugador, comando)
		Comandos.TRAIN:
			_aplicar_train(jugador, comando)
		Comandos.RESEARCH_AGE:
			_aplicar_research_age(jugador, comando)
		Comandos.OFFER:
			_aplicar_offer(jugador, comando)
		Comandos.CAST_POWER:
			_aplicar_cast_power(jugador, comando)
		Comandos.SET_RALLY, Comandos.CANCEL_QUEUE, Comandos.CANCEL_AGE, Comandos.REPAIR:
			pass # Pendiente: ver docstring de arriba.

## docs/PROTOCOLO_RED.md "CAST_POWER: power (codigo), x, y si el poder es
## de punto". Codigos de game/data/poderes_mvp.json: 201 Luz del
## Amanecer (Inti, disponible desde la Edad Arcaica, sin dios elegido),
## 202 Temblor del Apu (de punto, solo para quien eligio Apu), 203
## Camino de Estrellas (sobre todas las unidades propias, solo para
## quien eligio Chaska). Costo, cooldown, primer uso gratis y descuento
## de ayni "Tierra generosa" los resuelve SistemaPoderes (tarea 13 del
## M1, game/sim/sistema_poderes.gd), que ya existia y no se usaba desde
## ningun lado: aca solo se aplican los efectos de juego.
func _aplicar_cast_power(jugador: int, comando: Dictionary) -> void:
	var codigo: int = int(comando.get("power", -1))
	var datos_poder: Dictionary = datos_poderes_por_codigo.get(codigo, {})
	if datos_poder.is_empty():
		return
	var dios_del_poder: String = str(datos_poder.get("dios", ""))
	if dios_del_poder != "inti" and dios_elegido_por_jugador.get(jugador, "") != dios_del_poder:
		return

	var niveles_ayni: Array = datos_economia.get("ayni", {}).get("niveles", [])
	var ayni_maximo: int = int(datos_economia.get("ayni", {}).get("maximo", 100))
	var resultado: Dictionary = SistemaPoderes.intentar_usar(estado_poderes, jugador, datos_poder, jugadores, ayni_maximo, niveles_ayni)
	if not resultado.get("ok", false):
		return

	match str(datos_poder.get("id", "")):
		"luz_del_amanecer":
			for i in range(entidades.cantidad()):
				if entidades.dueño[i] == jugador and datos_unidades_por_codigo.has(entidades.tipo[i]):
					entidades.vida[i] = min(entidades.vida_maxima[i], entidades.vida[i] + int(datos_poder.get("cura_unidades_aliadas", 0)))
			# revela_mapa_ticks: fog-of-war, puramente de render, ver
			# docs/DECISIONES.md.
		"temblor_del_apu":
			var centro_x: int = int(comando.get("x", 0))
			var centro_y: int = int(comando.get("y", 0))
			var radio_cm: int = int(datos_poder.get("radio_cm", 0))
			var radio_cm2: int = radio_cm * radio_cm
			for i in range(entidades.cantidad()):
				if entidades.dueño[i] == jugador:
					continue
				var dx: int = entidades.x[i] - centro_x
				var dy: int = entidades.y[i] - centro_y
				if dx * dx + dy * dy > radio_cm2:
					continue
				if datos_unidades_por_codigo.has(entidades.tipo[i]):
					SistemaCombate.aplicar_ralentizacion(entidades, i, int(datos_poder.get("ralentiza_pct", 0)), int(datos_poder.get("ralentiza_ticks", 0)))
				elif datos_edificios_por_codigo.has(entidades.tipo[i]):
					entidades.vida[i] = max(0, entidades.vida[i] - int(datos_poder.get("dano_edificios", 0)))
			# SistemaPoderes.intentar_usar() ya bajo el ayni por ser
			# "ofensivo" (game/data/poderes_mvp.json).
		"camino_de_estrellas":
			for i in range(entidades.cantidad()):
				if entidades.dueño[i] == jugador and datos_unidades_por_codigo.has(entidades.tipo[i]):
					SistemaCombate.aplicar_bono_velocidad(entidades, i, int(datos_poder.get("velocidad_pct", 0)), int(datos_poder.get("duracion_ticks", 0)))
			# vision_extra_cm: fog-of-war, puramente de render.

func _aplicar_gather(jugador: int, comando: Dictionary) -> void:
	var id_nodo: int = int(comando.get("target", -1))
	if not _posicion_nodo.has(id_nodo) or nodos.agotado(id_nodo):
		return
	var pos: Vector2i = _posicion_nodo[id_nodo]
	var codigo_recurso: int = nodos.tipo[nodos.indice_de(id_nodo)]
	for id_unidad in comando.get("units", []):
		var i: int = entidades.indice_de(id_unidad)
		if i == -1 or entidades.dueño[i] != jugador or entidades.tipo[i] != CODIGO_ALDEANO:
			continue
		_modo_unidad[id_unidad] = MODO_RECOLECTANDO
		entidades.objetivo_id[i] = id_nodo
		entidades.tipo_carga[i] = codigo_recurso
		entidades.estado[i] = Entidades.ESTADO_INACTIVA
		entidades.fijar_destino(id_unidad, pos.x, pos.y)

func _aplicar_build(jugador: int, comando: Dictionary) -> void:
	var tipo_edificio: int = int(comando.get("building", -1))
	var datos_edificio: Dictionary = datos_edificios_por_codigo.get(tipo_edificio, {})
	if datos_edificio.is_empty() or not datos_edificio.get("construible", true):
		return
	if not SistemaConstruccion.puede_iniciar(int(datos_edificio["edad"]), jugadores.edad[jugador]):
		return
	if not _cobrar_costo(jugador, datos_edificio.get("costo", {})):
		return

	var x: int = int(comando["x"])
	var y: int = int(comando["y"])
	var id_edificio: int = entidades.crear_edificio(tipo_edificio, jugador, x, y, int(datos_edificio["vida"]), int(datos_edificio.get("tiempo_construccion_ticks", 0)))
	var i_edificio_nuevo: int = entidades.indice_de(id_edificio)
	entidades.radio_cm[i_edificio_nuevo] = int(datos_edificio.get("radio_cm", 0))
	if dios_elegido_por_jugador.get(jugador, "") == "apu":
		var pct_apu: int = int(datos_economia.get("pasivas_dios_menor", {}).get("apu", {}).get("vida_edificios_pct", 0))
		_aplicar_bono_vida_maxima(i_edificio_nuevo, pct_apu)

	for id_unidad in comando.get("units", []):
		var i: int = entidades.indice_de(id_unidad)
		if i == -1 or entidades.dueño[i] != jugador or entidades.tipo[i] != CODIGO_ALDEANO:
			continue
		_modo_unidad[id_unidad] = MODO_CONSTRUYENDO
		entidades.objetivo_id[i] = id_edificio

func _aplicar_train(jugador: int, comando: Dictionary) -> void:
	var id_edificio: int = int(comando.get("building", -1))
	var i_edificio: int = entidades.indice_de(id_edificio)
	if i_edificio == -1 or entidades.dueño[i_edificio] != jugador or not entidades.construccion_terminada(i_edificio):
		return
	var datos_edificio: Dictionary = datos_de_tipo(entidades.tipo[i_edificio])
	var codigo_unidad: int = int(comando.get("unit", -1))
	var datos_unidad: Dictionary = datos_unidades_por_codigo.get(codigo_unidad, {})
	if datos_unidad.is_empty():
		return
	if not datos_edificio.get("entrena", []).has(datos_unidad.get("id", "")):
		return
	SistemaProduccion.encolar(colas_produccion, id_edificio, jugadores, jugador, datos_unidad, entidades.contar_tipo(jugador, codigo_unidad))

func _aplicar_research_age(jugador: int, comando: Dictionary) -> void:
	if _procesos_avance_edad.has(jugador):
		return
	var tiene_huaca: bool = false
	for i in range(entidades.cantidad()):
		if entidades.dueño[i] == jugador and entidades.tipo[i] == CODIGO_HUACA and entidades.construccion_terminada(i):
			tiene_huaca = true
			break
	var datos_avance: Dictionary = datos_economia.get("avance_edad_clasica", {})
	if datos_avance.is_empty():
		return
	var dios_elegido: String = _nombre_de_codigo_dios(int(comando.get("god", -1)))
	if dios_elegido.is_empty():
		return
	var proceso: Dictionary = SistemaAvanceEdad.iniciar(jugadores, jugador, int(datos_avance["costo"]["comida"]) * 1000, int(datos_avance["tiempo_ticks"]), tiene_huaca, dios_elegido)
	if proceso.get("ok", false):
		_procesos_avance_edad[jugador] = proceso

func _aplicar_offer(jugador: int, comando: Dictionary) -> void:
	var id_huaca: int = int(comando.get("target", -1))
	var i_huaca: int = entidades.indice_de(id_huaca)
	if i_huaca == -1 or entidades.dueño[i_huaca] != jugador or entidades.tipo[i_huaca] != CODIGO_HUACA:
		return
	for id_unidad in comando.get("units", []):
		var i: int = entidades.indice_de(id_unidad)
		if i == -1 or entidades.dueño[i] != jugador or entidades.tipo[i] != CODIGO_ALDEANO:
			continue
		_modo_unidad[id_unidad] = MODO_OFRENDANDO
		entidades.objetivo_id[i] = id_huaca

## Descuenta un costo {"comida":int, "madera":int, "oro":int} (unidades
## enteras, como en los JSON de datos) solo si el jugador puede pagarlo
## entero: nunca cobra una parte y deja la otra sin cobrar.
func _cobrar_costo(jugador: int, costo: Dictionary) -> bool:
	var montos: Dictionary = {}
	for nombre in costo.keys():
		var tipo_recurso: int = _tipo_jugador_de_nombre(nombre)
		if tipo_recurso == -1:
			continue
		var monto: int = int(costo[nombre]) * 1000
		if jugadores.saldo(jugador, tipo_recurso) < monto:
			return false
		montos[tipo_recurso] = monto
	for tipo_recurso in montos.keys():
		jugadores.gastar(jugador, tipo_recurso, montos[tipo_recurso])
	return true

func _tipo_jugador_de_nombre(nombre: String) -> int:
	match nombre:
		"comida":
			return Jugadores.COMIDA
		"madera":
			return Jugadores.MADERA
		"oro":
			return Jugadores.ORO
	return -1

func _avanzar_produccion_y_edad() -> void:
	for jugador in range(2):
		if not _procesos_avance_edad.has(jugador):
			continue
		var proceso: Dictionary = SistemaAvanceEdad.avanzar(_procesos_avance_edad[jugador], jugadores, jugador)
		if proceso.get("terminado", false):
			_procesos_avance_edad.erase(jugador)
			# CANCEL_AGE todavia no esta conectado (ver docstring de
			# _aplicar_comando): "terminado" siempre es exito real.
			_elegir_dios(jugador, proceso["dios_elegido"])
		else:
			_procesos_avance_edad[jugador] = proceso

	for id_edificio in colas_produccion.keys():
		var i_edificio: int = entidades.indice_de(id_edificio)
		if i_edificio == -1:
			continue
		var jugador_edificio: int = entidades.dueño[i_edificio]
		var id_unidad_nueva: int = SistemaProduccion.avanzar(colas_produccion, id_edificio, entidades, jugador_edificio, entidades.x[i_edificio], entidades.y[i_edificio])
		if id_unidad_nueva != -1 and dios_elegido_por_jugador.get(jugador_edificio, "") == "chaska":
			_aplicar_pasiva_velocidad_chaska(entidades.indice_de(id_unidad_nueva), datos_economia.get("pasivas_dios_menor", {}))

## Registra el dios menor elegido (docs/GDD.md "Eleccion al avanzar a la
## Edad Clasica") y aplica su pasiva a lo que el jugador ya tiene. Lo que
## construya o entrene despues recibe la pasiva al nacer (_aplicar_build
## y el retorno de SistemaProduccion.avanzar en _avanzar_produccion_y_edad).
func _elegir_dios(jugador: int, dios: String) -> void:
	dios_elegido_por_jugador[jugador] = dios
	var pasivas_dios_menor: Dictionary = datos_economia.get("pasivas_dios_menor", {})
	if dios == "apu":
		var pct: int = int(pasivas_dios_menor.get("apu", {}).get("vida_edificios_pct", 0))
		for i in range(entidades.cantidad()):
			if entidades.dueño[i] == jugador and datos_edificios_por_codigo.has(entidades.tipo[i]):
				_aplicar_bono_vida_maxima(i, pct)
	elif dios == "chaska":
		for i in range(entidades.cantidad()):
			if entidades.dueño[i] == jugador:
				_aplicar_pasiva_velocidad_chaska(i, pasivas_dios_menor)

## docs/ESPECIFICACION_SIM.md: la pasiva de velocidad se combina en
## bono_pasivo_velocidad_pct, nunca horneada en velocidad_cm_s (que debe
## quedar como la base pura para el poder y la ralentizacion).
func _aplicar_pasiva_velocidad_chaska(i: int, pasivas_dios_menor: Dictionary) -> void:
	var id_unidad: String = str(datos_unidades_por_codigo.get(entidades.tipo[i], {}).get("id", ""))
	var pct_por_tipo: Dictionary = pasivas_dios_menor.get("chaska", {}).get("velocidad_pct", {})
	if pct_por_tipo.has(id_unidad):
		entidades.bono_pasivo_velocidad_pct[i] = int(pct_por_tipo[id_unidad])

## Sube la vida maxima de un edificio en pct por ciento y su vida actual
## en la misma cantidad, sin pasar el nuevo maximo (docs/DECISIONES.md:
## pasiva de Apu sobre edificios existentes).
func _aplicar_bono_vida_maxima(i_edificio: int, pct: int) -> void:
	var maximo_viejo: int = entidades.vida_maxima[i_edificio]
	var maximo_nuevo: int = (maximo_viejo * (100 + pct)) / 100
	entidades.vida_maxima[i_edificio] = maximo_nuevo
	entidades.vida[i_edificio] = min(maximo_nuevo, entidades.vida[i_edificio] + (maximo_nuevo - maximo_viejo))

func _avanzar_economia() -> void:
	var tasas: Dictionary = datos_economia.get("recoleccion", {}).get("tasas_milli_s", {})
	var capacidad: int = int(datos_economia.get("recoleccion", {}).get("capacidad_carga_milli", 0))
	var datos_ofrenda: Dictionary = datos_economia.get("ofrenda", {})
	var datos_ayni: Dictionary = datos_economia.get("ayni", {})
	var favor_maximo: int = int(datos_economia.get("favor_maximo", 100))
	var ayni_maximo: int = int(datos_ayni.get("maximo", 100))

	var constructores_por_edificio: Dictionary = {}
	var ofrendantes_por_jugador: Dictionary = {0: 0, 1: 0}

	for i in range(entidades.cantidad()):
		var id_unidad: int = entidades.id[i]
		var modo: int = _modo_unidad.get(id_unidad, MODO_NINGUNO)
		if modo != MODO_RECOLECTANDO and modo != MODO_CONSTRUYENDO and modo != MODO_OFRENDANDO:
			continue
		var id_objetivo: int = entidades.objetivo_id[i]
		if id_objetivo == Entidades.SIN_OBJETIVO:
			_modo_unidad.erase(id_unidad)
			continue

		if modo == MODO_RECOLECTANDO:
			if not _posicion_nodo.has(id_objetivo) or nodos.agotado(id_objetivo):
				_modo_unidad.erase(id_unidad)
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				continue
			var pos: Vector2i = _posicion_nodo[id_objetivo]
			if not _llego(i, pos.x, pos.y) and entidades.estado[i] != SistemaRecoleccion.VOLVIENDO_A_DEPOSITAR:
				continue
			var tasa: int = int(tasas.get(_nombre_de_codigo_recurso(entidades.tipo_carga[i]), 0))
			var ticks_viaje: int = _ticks_viaje_a_deposito(entidades.dueño[i], pos.x, pos.y, entidades.velocidad_cm_s[i])
			SistemaRecoleccion.avanzar_nodo(entidades, i, nodos, jugadores, tasa, capacidad, ticks_viaje)
		elif modo == MODO_CONSTRUYENDO:
			var j: int = entidades.indice_de(id_objetivo)
			if j == -1 or entidades.construccion_terminada(j):
				_modo_unidad.erase(id_unidad)
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				continue
			if _llego(i, entidades.x[j], entidades.y[j]):
				constructores_por_edificio[id_objetivo] = constructores_por_edificio.get(id_objetivo, 0) + 1
		elif modo == MODO_OFRENDANDO:
			var j2: int = entidades.indice_de(id_objetivo)
			if j2 == -1:
				_modo_unidad.erase(id_unidad)
				entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
				continue
			if _llego(i, entidades.x[j2], entidades.y[j2]):
				ofrendantes_por_jugador[entidades.dueño[i]] += 1

	if not constructores_por_edificio.is_empty():
		var velocidad_pct_por_aldeano: Array = datos_economia.get("construccion", {}).get("velocidad_pct_por_aldeano", [100])
		for id_edificio in constructores_por_edificio.keys():
			var j: int = entidades.indice_de(id_edificio)
			if j != -1:
				SistemaConstruccion.avanzar(entidades, j, constructores_por_edificio[id_edificio], velocidad_pct_por_aldeano)

	if not datos_ofrenda.is_empty():
		var ofrendantes_max: int = int(datos_ofrenda.get("ofrendantes_max_por_huaca", 0))
		for jugador in range(2):
			var cantidad: int = min(ofrendantes_por_jugador[jugador], ofrendantes_max)
			var resultado: Dictionary = SistemaOfrenda.avanzar_ciclo(
				_contador_ofrenda_ticks.get(jugador, 0), cantidad, jugadores, jugador,
				int(datos_ofrenda["ciclo_ticks"]), int(datos_ofrenda["costo_comida_por_aldeano"]),
				datos_ofrenda["favor_por_aldeano"], int(datos_ofrenda["ayni_por_ciclo"]),
				favor_maximo, ayni_maximo)
			_contador_ofrenda_ticks[jugador] = resultado["contador_ticks"]

## Huaca neutral (docs/MAPA_VALLE_ANDINO.md "Huaca neutral y captura"):
## cuenta unidades propias (no edificios, "los edificios no capturan")
## dentro del radio de captura, avanza el progreso con signo y reparte
## favor/ayni a quien la controla. Todo en cm enteros, sin sqrt ni
## flotantes (distancia al cuadrado contra radio al cuadrado).
func _avanzar_huaca_neutral() -> void:
	var config: Dictionary = datos_economia.get("huaca_neutral", {})
	if config.is_empty():
		return
	var centro: Array = mapa.datos["huaca_neutral"]["centro_m"]
	var centro_x_cm: int = int(centro[0]) * 100
	var centro_y_cm: int = int(centro[1]) * 100
	var radio_cm: int = int(config.get("radio_captura_cm", 0))
	var radio_cm2: int = radio_cm * radio_cm
	var progreso_maximo: int = int(config.get("progreso_maximo", 100))

	var cantidad_jugador0: int = 0
	var cantidad_jugador1: int = 0
	for i in range(entidades.cantidad()):
		if not datos_unidades_por_codigo.has(entidades.tipo[i]):
			continue # los edificios no capturan.
		var dx: int = entidades.x[i] - centro_x_cm
		var dy: int = entidades.y[i] - centro_y_cm
		if dx * dx + dy * dy > radio_cm2:
			continue
		if entidades.dueño[i] == 0:
			cantidad_jugador0 += 1
		else:
			cantidad_jugador1 += 1

	var resultado_captura: Dictionary = SistemaHuacaNeutral.avanzar_captura(
		huaca_neutral_progreso, _huaca_neutral_resto, cantidad_jugador0, cantidad_jugador1,
		int(config.get("unidades_que_cuentan_max", 0)), int(config.get("progreso_por_segundo_por_unidad", 0)), progreso_maximo)
	huaca_neutral_progreso = resultado_captura["progreso"]
	_huaca_neutral_resto = resultado_captura["resto"]

	var dueño: int = SistemaHuacaNeutral.dueño_de(huaca_neutral_progreso, progreso_maximo)
	var datos_ayni: Dictionary = datos_economia.get("ayni", {})
	var resultado_tributo: Dictionary = SistemaHuacaNeutral.avanzar_tributo(
		_huaca_neutral_contador_favor, _huaca_neutral_contador_ayni, dueño, jugadores,
		int(config.get("favor_cada_ticks", 0)), int(config.get("favor_por_ciclo", 0)),
		int(config.get("ayni_cada_ticks", 0)), int(config.get("ayni_por_ciclo", 0)),
		int(datos_economia.get("favor_maximo", 100)), int(datos_ayni.get("maximo", 100)))
	_huaca_neutral_contador_favor = resultado_tributo["contador_favor"]
	_huaca_neutral_contador_ayni = resultado_tributo["contador_ayni"]

func _llego(i: int, objetivo_x: int, objetivo_y: int) -> bool:
	var dx: int = entidades.x[i] - objetivo_x
	var dy: int = entidades.y[i] - objetivo_y
	return dx * dx + dy * dy <= RADIO_LLEGADA_ECONOMIA_CM * RADIO_LLEGADA_ECONOMIA_CM

## docs/PROTOCOLO_RED.md: "RESEARCH_AGE: god (1 Apu, 2 Chaska)". Nombres
## del glosario del GDD (CLAUDE.md): "apu, chaska".
func _nombre_de_codigo_dios(codigo: int) -> String:
	match codigo:
		1:
			return "apu"
		2:
			return "chaska"
	return ""

## Inverso de _nombre_de_codigo_dios(), para el hash de estado: 0 si
## todavia no eligio.
func _codigo_de_nombre_dios(nombre: String) -> int:
	match nombre:
		"apu":
			return 1
		"chaska":
			return 2
	return 0

func _nombre_de_codigo_recurso(codigo: int) -> String:
	match codigo:
		301:
			return "comida"
		302:
			return "madera"
		303:
			return "oro"
	return "comida"

## Ticks de viaje (ida y vuelta) al deposito propio mas cercano (edificio
## con "deposito": true en game/data/edificios_mvp.json) ya terminado, para
## pasarselos a SistemaRecoleccion.avanzar_nodo. Calcular el camino real es
## tarea de flow field (pendiente, ver docstring de arriba); esto alcanza
## para que la recoleccion funcione de verdad sin esa pieza.
func _ticks_viaje_a_deposito(jugador: int, origen_x: int, origen_y: int, velocidad_cm_s: int) -> int:
	var mejor_distancia2: int = -1
	for i in range(entidades.cantidad()):
		if entidades.dueño[i] != jugador or not entidades.construccion_terminada(i):
			continue
		if not datos_de_tipo(entidades.tipo[i]).get("deposito", false):
			continue
		var dx: int = entidades.x[i] - origen_x
		var dy: int = entidades.y[i] - origen_y
		var distancia2: int = dx * dx + dy * dy
		if mejor_distancia2 == -1 or distancia2 < mejor_distancia2:
			mejor_distancia2 = distancia2
	if mejor_distancia2 == -1:
		return 999999
	var distancia_cm: int = MathEntero.sqrt_entera(mejor_distancia2)
	return maxi((2 * distancia_cm * 15) / maxi(velocidad_cm_s, 1), 1)

func _perseguir_objetivos() -> void:
	for i in range(entidades.cantidad()):
		var id_unidad: int = entidades.id[i]
		var modo: int = _modo_unidad.get(id_unidad, MODO_NINGUNO)
		if modo == MODO_NINGUNO:
			continue
		var id_objetivo: int = entidades.objetivo_id[i]
		if id_objetivo == Entidades.SIN_OBJETIVO:
			continue
		if modo == MODO_RECOLECTANDO:
			if not _posicion_nodo.has(id_objetivo):
				continue
			var pos: Vector2i = _posicion_nodo[id_objetivo]
			entidades.destino_x[i] = pos.x
			entidades.destino_y[i] = pos.y
		else: # ATACANDO, CONSTRUYENDO, OFRENDANDO: el objetivo es una entidad.
			var j: int = entidades.indice_de(id_objetivo)
			if j == -1:
				continue
			entidades.destino_x[i] = entidades.x[j]
			entidades.destino_y[i] = entidades.y[j]

func _atacar_objetivos_en_rango() -> void:
	for i in range(entidades.cantidad()):
		if _modo_unidad.get(entidades.id[i], MODO_NINGUNO) != MODO_ATACANDO:
			continue
		var id_objetivo: int = entidades.objetivo_id[i]
		if id_objetivo == Entidades.SIN_OBJETIVO:
			continue
		var j: int = entidades.indice_de(id_objetivo)
		if j == -1:
			entidades.objetivo_id[i] = Entidades.SIN_OBJETIVO
			_modo_unidad.erase(entidades.id[i])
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
		_modo_unidad.erase(id_muerto)
		colas_produccion.erase(id_muerto)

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
	for jugador in range(2):
		h = HashFnv1a.con_entero(h, jugadores.comida_milli[jugador])
		h = HashFnv1a.con_entero(h, jugadores.madera_milli[jugador])
		h = HashFnv1a.con_entero(h, jugadores.oro_milli[jugador])
		h = HashFnv1a.con_entero(h, jugadores.edad[jugador])
		h = HashFnv1a.con_entero(h, jugadores.poblacion_usada[jugador])
		h = HashFnv1a.con_entero(h, jugadores.favor[jugador])
		h = HashFnv1a.con_entero(h, jugadores.ayni[jugador])
	for i in range(nodos.cantidad()):
		h = HashFnv1a.con_entero(h, nodos.id[i])
		h = HashFnv1a.con_entero(h, nodos.cantidad_restante_milli[i])
	h = HashFnv1a.con_entero(h, huaca_neutral_progreso)
	h = HashFnv1a.con_entero(h, _huaca_neutral_resto)
	h = HashFnv1a.con_entero(h, _huaca_neutral_contador_favor)
	h = HashFnv1a.con_entero(h, _huaca_neutral_contador_ayni)
	for jugador in range(2):
		h = HashFnv1a.con_entero(h, _codigo_de_nombre_dios(dios_elegido_por_jugador.get(jugador, "")))
		for codigo_poder in [201, 202, 203]: # game/data/poderes_mvp.json
			var clave: String = "%d:%d" % [jugador, codigo_poder]
			var estado: Dictionary = estado_poderes.get(clave, {})
			h = HashFnv1a.con_entero(h, int(estado.get("cooldown_restante", 0)))
			h = HashFnv1a.con_entero(h, int(estado.get("usado_antes", false)))
	return h
