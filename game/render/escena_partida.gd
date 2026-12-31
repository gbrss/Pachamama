## Escena jugable (tarea 17 del M2, segundo paso: camara, seleccion y
## ordenes con mouse sobre game/sim/gestor_partida.gd). El jugador humano es
## el 0; el jugador 1 es el "rival quieto" de la aceptacion de la tarea:
## nunca recibe comandos de nadie, ni de un mouse ni de una IA (la IA es la
## tarea 20, fuera de alcance aca).
##
## Reglas de docs/ARQUITECTURA.md respetadas: la interfaz solo arma
## comandos y lee estado del GestorPartida, nunca escribe en sus arreglos
## directamente. Los comandos del jugador se encolan con 3 ticks de
## retraso (docs/ESPECIFICACION_SIM.md "Input delay de 3 ticks").
extends Node3D

const TICKS_POR_SEGUNDO: int = 15
const RETRASO_DE_ENTRADA_TICKS: int = 3
const SEMILLA_PARTIDA: int = 20261231

const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_ALDEANO: int = 1
const CODIGO_LANCERO: int = 3

const INCLINACION_GRADOS: float = 50.0
const FOV_GRADOS: float = 32.0
const ALTURAS_ZOOM: Array[float] = [26.0, 42.0, 68.0] # cerca, normal, lejos
const VELOCIDAD_PAN_M_S: float = 20.0
const MITAD_MAPA_M: float = 96.0

const AZUL_JUGADOR_0 := Color(0x1E / 255.0, 0x6F / 255.0, 0xD9 / 255.0)
const ROJO_JUGADOR_1 := Color(0xC9 / 255.0, 0x3A / 255.0, 0x32 / 255.0)

var gestor: GestorPartida
var camara: Camera3D
var _indice_zoom: int = 1
var _objetivo_camara_m: Vector2 = Vector2(39, 39)

var _tiempo_acumulado_s: float = 0.0
var _comandos_por_tick_futuro: Dictionary = {} # tick:int -> Array[Dictionary]
var _siguiente_seq: int = 0

var _nodos_por_id: Dictionary = {} # id de entidad -> Node3D
var _seleccion: Array = [] # ids de entidad del jugador 0 seleccionadas

var _arrastrando: bool = false
var _inicio_arrastre_px: Vector2 = Vector2.ZERO

func _ready() -> void:
	_crear_entorno_base()
	_crear_partida()
	_crear_camara()
	_crear_base_inicial()

func _crear_entorno_base() -> void:
	var entorno_base := preload("res://render/escena_comparacion.tscn").instantiate()
	# Reusa el entorno del Valle Andino de la tarea 15 (terreno, rio,
	# montañas, vegetacion); sus camaras y su base de ejemplo no sirven
	# aca, asi que se sacan antes de agregarlo.
	for nombre_a_sacar in ["CamaraBase", "CamaraCombate", "CamaraMovil"]:
		var nodo: Node = entorno_base.get_node_or_null(nombre_a_sacar)
		if nodo:
			entorno_base.remove_child(nodo)
			nodo.queue_free()
	add_child(entorno_base)

func _crear_partida() -> void:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	gestor = GestorPartida.new(SEMILLA_PARTIDA, datos_mapa, datos_unidades, datos_edificios)

func _crear_camara() -> void:
	camara = Camera3D.new()
	camara.fov = FOV_GRADOS
	add_child(camara)
	camara.current = true
	_posicionar_camara()

func _posicionar_camara() -> void:
	var objetivo: Vector3 = mapa_a_mundo(_objetivo_camara_m.x, _objetivo_camara_m.y)
	var altura: float = ALTURAS_ZOOM[_indice_zoom]
	var distancia_horizontal: float = altura / tan(deg_to_rad(INCLINACION_GRADOS))
	camara.position = objetivo + Vector3(0, altura, distancia_horizontal)
	camara.look_at(objetivo, Vector3.UP)

static func mapa_a_mundo(x_m: float, y_m: float, altura: float = 0.0) -> Vector3:
	return Vector3(x_m - MITAD_MAPA_M, altura, -(y_m - MITAD_MAPA_M))

static func mundo_a_mapa(posicion: Vector3) -> Vector2:
	return Vector2(posicion.x + MITAD_MAPA_M, -posicion.z + MITAD_MAPA_M)

## Base inicial de cada jugador: un Centro del Ayllu, tres aldeanos y dos
## lanceros, en esquinas opuestas del mapa (docs/MAPA_VALLE_ANDINO.md). El
## jugador 1 jamas recibe ordenes: es el "rival quieto" de la aceptacion.
func _crear_base_inicial() -> void:
	_fundar_base(0, Vector2(36, 36), AZUL_JUGADOR_0)
	_fundar_base(1, Vector2(156, 156), ROJO_JUGADOR_1)

func _fundar_base(jugador: int, centro_m: Vector2, color_equipo: Color) -> void:
	var x_cm: int = int(centro_m.x * 100)
	var y_cm: int = int(centro_m.y * 100)
	_registrar_entidad(gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, jugador, x_cm, y_cm), "centro_ayllu", color_equipo, centro_m)
	for offset in [Vector2(-6, 4), Vector2(-4, 6), Vector2(-6, 7)]:
		var punto: Vector2 = centro_m + offset
		_registrar_entidad(gestor.crear_unidad(CODIGO_ALDEANO, jugador, int(punto.x * 100), int(punto.y * 100)), "aldeano", color_equipo, punto)
	for offset in [Vector2(5, -4), Vector2(6, -6)]:
		var punto: Vector2 = centro_m + offset
		_registrar_entidad(gestor.crear_unidad(CODIGO_LANCERO, jugador, int(punto.x * 100), int(punto.y * 100)), "lancero", color_equipo, punto)

func _registrar_entidad(id_entidad: int, tipo_id: String, color_equipo: Color, punto_m: Vector2) -> void:
	var nodo: Node3D = ModelosPlaceholder.crear_unidad(tipo_id, color_equipo) if tipo_id != "centro_ayllu" else ModelosPlaceholder.crear_edificio(tipo_id, color_equipo)
	nodo.position = mapa_a_mundo(punto_m.x, punto_m.y)
	var anillo: Node = nodo.get_node_or_null("AnilloDeSeleccion")
	if anillo:
		anillo.visible = false
	add_child(nodo)
	_nodos_por_id[id_entidad] = nodo

func _process(delta: float) -> void:
	_panear_camara(delta)
	_avanzar_simulacion(delta)
	_sincronizar_nodos()

func _panear_camara(delta: float) -> void:
	var direccion := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direccion.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direccion.y += 1
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direccion.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direccion.x += 1
	if direccion == Vector2.ZERO:
		return
	direccion = direccion.normalized() * VELOCIDAD_PAN_M_S * delta
	# Norte fijo arriba de pantalla: "arriba" en pantalla es +y de mapa.
	_objetivo_camara_m += Vector2(direccion.x, direccion.y)
	_objetivo_camara_m.x = clampf(_objetivo_camara_m.x, 0.0, 192.0)
	_objetivo_camara_m.y = clampf(_objetivo_camara_m.y, 0.0, 192.0)
	_posicionar_camara()

func _avanzar_simulacion(delta: float) -> void:
	_tiempo_acumulado_s += delta
	var segundos_por_tick: float = 1.0 / float(TICKS_POR_SEGUNDO)
	while _tiempo_acumulado_s >= segundos_por_tick:
		_tiempo_acumulado_s -= segundos_por_tick
		var comandos_de_este_tick: Array = _comandos_por_tick_futuro.get(gestor.tick + 1, [])
		_comandos_por_tick_futuro.erase(gestor.tick + 1)
		gestor.avanzar_tick(comandos_de_este_tick)

func _sincronizar_nodos() -> void:
	# Crea nodos para entidades nuevas (por ahora no hay produccion, pero
	# deja el enganche listo) y borra los de las entidades muertas; el
	# resto solo actualiza posicion. La interfaz solo lee el estado del
	# gestor, nunca lo escribe (docs/ARQUITECTURA.md).
	var ids_vivos: Dictionary = {}
	for i in range(gestor.entidades.cantidad()):
		var id_entidad: int = gestor.entidades.id[i]
		ids_vivos[id_entidad] = true
		var nodo: Node3D = _nodos_por_id.get(id_entidad)
		if nodo == null:
			continue
		var punto_m: Vector2 = Vector2(gestor.entidades.x[i], gestor.entidades.y[i]) / 100.0
		nodo.position = mapa_a_mundo(punto_m.x, punto_m.y)

	for id_entidad in _nodos_por_id.keys().duplicate():
		if not ids_vivos.has(id_entidad):
			var nodo: Node3D = _nodos_por_id[id_entidad]
			_nodos_por_id.erase(id_entidad)
			_seleccion.erase(id_entidad)
			nodo.queue_free()

func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton:
		_manejar_click(evento)
	elif evento is InputEventMouseMotion and _arrastrando:
		pass # el rectangulo de arrastre se evalua al soltar el boton.

func _manejar_click(evento: InputEventMouseButton) -> void:
	if evento.button_index == MOUSE_BUTTON_WHEEL_UP and evento.pressed:
		_indice_zoom = max(0, _indice_zoom - 1)
		_posicionar_camara()
	elif evento.button_index == MOUSE_BUTTON_WHEEL_DOWN and evento.pressed:
		_indice_zoom = min(ALTURAS_ZOOM.size() - 1, _indice_zoom + 1)
		_posicionar_camara()
	elif evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			_arrastrando = true
			_inicio_arrastre_px = evento.position
		else:
			_arrastrando = false
			_seleccionar_en_rectangulo(_inicio_arrastre_px, evento.position)
	elif evento.button_index == MOUSE_BUTTON_RIGHT and evento.pressed:
		_ordenar_a_la_seleccion(evento.position)

## Seleccion por click (rectangulo de un solo punto) o por arrastre:
## cualquier unidad propia cuya posicion en pantalla caiga adentro.
func _seleccionar_en_rectangulo(inicio_px: Vector2, fin_px: Vector2) -> void:
	var rectangulo := Rect2(inicio_px, Vector2.ZERO).expand(fin_px).grow(4.0)
	_seleccion.clear()
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != 0:
			continue
		if gestor.entidades.tipo[i] == CODIGO_CENTRO_AYLLU:
			continue # los edificios no se seleccionan para dar ordenes de movimiento.
		var id_entidad: int = gestor.entidades.id[i]
		var nodo: Node3D = _nodos_por_id.get(id_entidad)
		if nodo == null:
			continue
		var punto_pantalla: Vector2 = camara.unproject_position(nodo.position)
		if rectangulo.has_point(punto_pantalla):
			_seleccion.append(id_entidad)
	_actualizar_anillos_de_seleccion()

func _actualizar_anillos_de_seleccion() -> void:
	for id_entidad in _nodos_por_id.keys():
		var anillo: Node = _nodos_por_id[id_entidad].get_node_or_null("AnilloDeSeleccion")
		if anillo:
			anillo.visible = _seleccion.has(id_entidad)

## Click derecho: si cae sobre una unidad o edificio rival, ataca; si no,
## mueve. El clic contra el suelo se resuelve contra el plano y=0 (el
## terreno de la tarea 15 es casi plano), suficiente para esta primera
## version jugable.
func _ordenar_a_la_seleccion(posicion_px: Vector2) -> void:
	if _seleccion.is_empty():
		return
	var id_objetivo_enemigo: int = _buscar_entidad_enemiga_en_pantalla(posicion_px)
	var comando: Dictionary
	if id_objetivo_enemigo != -1:
		comando = {"type": Comandos.ATTACK_TARGET, "units": _seleccion.duplicate(), "target": id_objetivo_enemigo}
	else:
		var punto_m: Vector2 = _click_a_mapa(posicion_px)
		comando = {"type": Comandos.MOVE, "units": _seleccion.duplicate(), "x": int(punto_m.x * 100), "y": int(punto_m.y * 100)}
	comando["units"].sort()
	_encolar_comando(0, comando)

func _buscar_entidad_enemiga_en_pantalla(posicion_px: Vector2) -> int:
	const RADIO_CLIC_PX: float = 24.0
	var mejor_id: int = -1
	var mejor_distancia: float = RADIO_CLIC_PX
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == 0:
			continue
		var nodo: Node3D = _nodos_por_id.get(gestor.entidades.id[i])
		if nodo == null:
			continue
		var distancia: float = camara.unproject_position(nodo.position).distance_to(posicion_px)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor_id = gestor.entidades.id[i]
	return mejor_id

func _click_a_mapa(posicion_px: Vector2) -> Vector2:
	var origen: Vector3 = camara.project_ray_origin(posicion_px)
	var direccion: Vector3 = camara.project_ray_normal(posicion_px)
	var t: float = -origen.y / direccion.y
	var punto: Vector3 = origen + direccion * t
	var punto_m: Vector2 = mundo_a_mapa(punto)
	punto_m.x = clampf(punto_m.x, 0.0, 192.0)
	punto_m.y = clampf(punto_m.y, 0.0, 192.0)
	return punto_m

## Encola un comando con el retraso de entrada de docs/ESPECIFICACION_SIM.md
## ("Input delay de 3 ticks"): una orden emitida en el tick T se ejecuta en
## T+3. Publico para que un test headless pueda ejercitar la cola sin un
## mouse real.
func _encolar_comando(jugador: int, comando: Dictionary) -> void:
	var tick_de_ejecucion: int = gestor.tick + RETRASO_DE_ENTRADA_TICKS
	comando["player"] = jugador
	comando["seq"] = _siguiente_seq
	_siguiente_seq += 1
	if not _comandos_por_tick_futuro.has(tick_de_ejecucion):
		_comandos_por_tick_futuro[tick_de_ejecucion] = []
	_comandos_por_tick_futuro[tick_de_ejecucion].append(comando)
