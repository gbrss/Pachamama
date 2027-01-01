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

## Si es true, _crear_hud() arma la interfaz movil (tarea 26 del M4) aunque
## no se este corriendo en Android: para que una prueba headless pueda
## ejercitarla sin un telefono de verdad. En un export real queda en false
## y _es_movil() decide por la plataforma.
var forzar_movil_para_prueba: bool = false

var gestor: GestorPartida
var camara: Camera3D
var _indice_zoom: int = 1
var _objetivo_camara_m: Vector2 = Vector2(39, 39)

var _tiempo_acumulado_s: float = 0.0
var _comandos_por_tick_futuro: Dictionary = {} # tick:int -> Array[Dictionary]
var _siguiente_seq: int = 0

var _nodos_por_id: Dictionary = {} # id de entidad -> Node3D (solo edificios: tarea 27, las unidades van por LoteUnidades)
var _seleccion: Array = [] # ids de entidad del jugador 0 seleccionadas

## --- Lote de unidades (tarea 27 del M4): ver game/render/lote_unidades.gd.
var _lote_unidades: LoteUnidades
var _tipo_id_por_codigo_unidad: Dictionary = {} # codigo:int -> id de texto, solo unidades
var _colores_por_jugador: Dictionary = {}

## --- Audio (tarea 28 del M4): ver game/render/gestor_audio.gd.
var _gestor_audio: GestorAudio

var _arrastrando: bool = false
var _inicio_arrastre_px: Vector2 = Vector2.ZERO

## --- Estado de tacto (tarea 26 del M4): ver el bloque de controles
## tactiles, mas abajo, para el porque de cada cosa.
var _toques: Dictionary = {} # indice de dedo -> posicion en pantalla
var _distancia_pellizco_anterior_px: float = 0.0
var _construccion_pendiente: int = -1 # codigo de edificio elegido en el menu radial, -1 si ninguno
var _grupos_control: Dictionary = {1: [], 2: [], 3: [], 4: []} # numero -> ids de entidad
var _grupo_con_el_dedo_encima: int = -1

var _datos_ayni: Dictionary = {}
var _etiqueta_recursos: Label
var _etiqueta_edad_ayni: Label
var _etiqueta_seleccion: Label
var _minimapa: Minimapa
var _boton_poder: Button
var _barra_ayni: ProgressBar
var _boton_construir: Button
var _menu_radial: MenuRadialConstruccion
var _menu_radial_modo: String = "construccion" # "construccion" o "edad": a donde manda el boton_elegido del radial.

## --- Tutorial minimo (tarea 29 del M4): ver _actualizar_tutorial().
var _boton_avanzar_edad: Button
var _panel_tutorial: Control
var _etiqueta_tutorial: Label
var _paso_tutorial: int = 0
const PASOS_TUTORIAL: Array[String] = [
	"Tutorial: selecciona un aldeano y hace clic derecho (o toca) un recurso para recolectar.",
	"Tutorial: construye la Huaca (boton Construir).",
	"Tutorial: selecciona un aldeano y ofrenda en la Huaca (clic derecho/toque sobre ella).",
	"Tutorial: junta comida y avanza de Edad Clasica con el boton \"Avanzar de Edad\".",
]

func _ready() -> void:
	_crear_entorno_base()
	_crear_partida()
	_crear_camara()
	_crear_base_inicial()
	_lote_unidades = LoteUnidades.new(self)
	_crear_hud()
	_crear_niebla_de_guerra()
	_gestor_audio = GestorAudio.new()
	add_child(_gestor_audio)
	_gestor_audio.iniciar_musica()
	_gestor_audio.iniciar_ambiente()

func _crear_entorno_base() -> void:
	var entorno_base := preload("res://render/escena_comparacion.tscn").instantiate()
	# Reusa el entorno del Valle Andino de la tarea 15 (terreno, rio,
	# montañas, vegetacion); sus camaras y su base de ejemplo no sirven
	# aca. OJO (tarea 27 del M4): esos nodos los crea _ready() de
	# escena_comparacion.gd, que no corre hasta que el nodo entra al
	# arbol con add_child(), asi que hay que sacarlos DESPUES, no antes.
	add_child(entorno_base)
	for nombre_a_sacar in ["CamaraBase", "CamaraCombate", "CamaraMovil", "BaseDeEjemplo"]:
		var nodo: Node = entorno_base.get_node_or_null(nombre_a_sacar)
		if nodo:
			entorno_base.remove_child(nodo)
			nodo.queue_free()

func _crear_partida() -> void:
	var datos_mapa: Dictionary = CargadorDatos.cargar_archivo("res://data/mapa_valle_andino.json")["datos"]
	var datos_unidades: Array = CargadorDatos.cargar_archivo("res://data/unidades_mvp.json")["datos"]["unidades"]
	var datos_edificios: Array = CargadorDatos.cargar_archivo("res://data/edificios_mvp.json")["datos"]["edificios"]
	var datos_economia: Dictionary = CargadorDatos.cargar_archivo("res://data/economia_mvp.json")["datos"]
	var datos_poderes: Array = CargadorDatos.cargar_archivo("res://data/poderes_mvp.json")["datos"]["poderes"]
	gestor = GestorPartida.new(SEMILLA_PARTIDA, datos_mapa, datos_unidades, datos_edificios, datos_economia, datos_poderes)
	gestor.poblar_recursos_del_mapa(datos_mapa)

	for datos_unidad in datos_unidades:
		_tipo_id_por_codigo_unidad[int(datos_unidad["codigo"])] = str(datos_unidad["id"])

	_datos_ayni = datos_economia["ayni"]
	var inicio: Dictionary = datos_economia["inicio"]
	gestor.fijar_recursos_iniciales(0, int(inicio["comida"]) * 1000, int(inicio["madera"]) * 1000, int(inicio["oro"]) * 1000, int(inicio["poblacion_maxima"]))
	gestor.fijar_recursos_iniciales(1, int(inicio["comida"]) * 1000, int(inicio["madera"]) * 1000, int(inicio["oro"]) * 1000, int(inicio["poblacion_maxima"]))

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
	_colores_por_jugador = {0: AZUL_JUGADOR_0, 1: ROJO_JUGADOR_1}
	_fundar_base(0, Vector2(36, 36), AZUL_JUGADOR_0)
	_fundar_base(1, Vector2(156, 156), ROJO_JUGADOR_1)

## Solo funda el edificio con un nodo propio (hay pocos: no hace falta
## lote). Las unidades NO se registran aca: LoteUnidades las toma
## directo de gestor.entidades cada cuadro, sin necesitar que nadie las
## "cree" del lado del render (tarea 27 del M4).
func _fundar_base(jugador: int, centro_m: Vector2, color_equipo: Color) -> void:
	var x_cm: int = int(centro_m.x * 100)
	var y_cm: int = int(centro_m.y * 100)
	_registrar_entidad(gestor.crear_edificio_terminado(CODIGO_CENTRO_AYLLU, jugador, x_cm, y_cm), "centro_ayllu", color_equipo, centro_m)
	for offset in [Vector2(-6, 4), Vector2(-4, 6), Vector2(-6, 7)]:
		var punto: Vector2 = centro_m + offset
		gestor.crear_unidad(CODIGO_ALDEANO, jugador, int(punto.x * 100), int(punto.y * 100))
	for offset in [Vector2(5, -4), Vector2(6, -6)]:
		var punto: Vector2 = centro_m + offset
		gestor.crear_unidad(CODIGO_LANCERO, jugador, int(punto.x * 100), int(punto.y * 100))

func _registrar_entidad(id_entidad: int, tipo_id: String, color_equipo: Color, punto_m: Vector2) -> void:
	var nodo: Node3D = ModelosPlaceholder.crear_edificio(tipo_id, color_equipo)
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
	_actualizar_hud()
	_actualizar_niebla_de_guerra()
	_lote_unidades.actualizar(gestor, _tipo_id_por_codigo_unidad, _colores_por_jugador, _unidad_es_visible, mapa_a_mundo, _seleccion)

## Propias: siempre visibles. Rivales: solo si estan dentro de algun
## circulo de vision del jugador 0 ahora mismo (misma regla que la niebla
## de guerra de la tarea 19, solo que aca decide si la unidad entra al
## lote en vez de ocultar un nodo).
func _unidad_es_visible(id_entidad: int, jugador: int) -> bool:
	if jugador == 0:
		return true
	var i: int = gestor.entidades.indice_de(id_entidad)
	if i == -1:
		return false
	for circulo in _circulos_de_vision_jugador_0():
		var dx: float = gestor.entidades.x[i] - circulo.x
		var dy: float = gestor.entidades.y[i] - circulo.y
		if dx * dx + dy * dy <= circulo.z * circulo.z:
			return true
	return false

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
	elif evento is InputEventScreenTouch:
		_manejar_toque(evento)
	elif evento is InputEventScreenDrag:
		_manejar_arrastre_de_toque(evento)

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
## cualquier unidad propia cuya posicion en pantalla caiga adentro. La
## posicion de pantalla sale directo de gestor.entidades (tarea 27: las
## unidades ya no tienen un Node3D propio, ver LoteUnidades), asi que esto
## funciona igual para una unidad recien creada que para una de la base
## inicial.
func _seleccionar_en_rectangulo(inicio_px: Vector2, fin_px: Vector2) -> void:
	var rectangulo := Rect2(inicio_px, Vector2.ZERO).expand(fin_px).grow(4.0)
	_seleccion.clear()
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != 0:
			continue
		if gestor.entidades.tipo[i] == CODIGO_CENTRO_AYLLU:
			continue # los edificios no se seleccionan para dar ordenes de movimiento.
		var punto_pantalla: Vector2 = camara.unproject_position(mapa_a_mundo(gestor.entidades.x[i] / 100.0, gestor.entidades.y[i] / 100.0))
		if rectangulo.has_point(punto_pantalla):
			_seleccion.append(gestor.entidades.id[i])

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
		if not _unidad_es_visible(gestor.entidades.id[i], gestor.entidades.dueño[i]):
			continue # oculto por la niebla de guerra: no se puede targetear lo que no se ve.
		var punto_pantalla: Vector2 = camara.unproject_position(mapa_a_mundo(gestor.entidades.x[i] / 100.0, gestor.entidades.y[i] / 100.0))
		var distancia: float = punto_pantalla.distance_to(posicion_px)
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

## --- Controles tactiles (tarea 26 del M4, docs/DIRECCION_ARTE.md "Celular,
## horizontal"). La pantalla tactil no tiene clic derecho: un solo dedo
## selecciona con un toque corto o con un arrastre (igual que el mouse, pero
## con un umbral para distinguir "toque" de "arrastre": un click de mouse es
## siempre un rectangulo de radio chico, no hace falta distinguirlo ahi). Un
## toque corto con algo ya seleccionado es la orden (mover o atacar), porque
## no hay un segundo boton para eso. Dos dedos: arrastrar panea la camara,
## pellizcar hace zoom (los mismos 3 niveles discretos que la rueda del
## mouse, para no duplicar logica de camara).
const RADIO_TOQUE_PROPIO_PX: float = 32.0 # mas grande que el clic de mouse: dedo gordo.
const UMBRAL_TOQUE_VS_ARRASTRE_PX: float = 14.0
const UMBRAL_PELLIZCO_PX: float = 24.0
const METROS_POR_PIXEL_ARRASTRE: float = 0.08
const DURACION_MANTENER_GRUPO_S: float = 0.45

func _es_movil() -> bool:
	return forzar_movil_para_prueba or OS.has_feature("mobile")

func _manejar_toque(evento: InputEventScreenTouch) -> void:
	if evento.pressed:
		_toques[evento.index] = evento.position
		if _toques.size() == 1:
			_arrastrando = true
			_inicio_arrastre_px = evento.position
		else:
			_arrastrando = false # dos dedos o mas: pasa a paneo/zoom.
			_distancia_pellizco_anterior_px = _distancia_entre_toques()
	else:
		var posicion_final: Vector2 = evento.position
		_toques.erase(evento.index)
		if _toques.is_empty() and _arrastrando:
			_arrastrando = false
			_resolver_toque(_inicio_arrastre_px, posicion_final)

func _manejar_arrastre_de_toque(evento: InputEventScreenDrag) -> void:
	_toques[evento.index] = evento.position
	if _toques.size() >= 2:
		_panear_con_arrastre_de_dos_dedos(evento.relative)
		_actualizar_pellizco()

func _distancia_entre_toques() -> float:
	var posiciones: Array = _toques.values()
	if posiciones.size() < 2:
		return 0.0
	return posiciones[0].distance_to(posiciones[1])

func _actualizar_pellizco() -> void:
	var distancia: float = _distancia_entre_toques()
	if distancia - _distancia_pellizco_anterior_px > UMBRAL_PELLIZCO_PX:
		_indice_zoom = max(0, _indice_zoom - 1)
		_posicionar_camara()
		_distancia_pellizco_anterior_px = distancia
	elif _distancia_pellizco_anterior_px - distancia > UMBRAL_PELLIZCO_PX:
		_indice_zoom = min(ALTURAS_ZOOM.size() - 1, _indice_zoom + 1)
		_posicionar_camara()
		_distancia_pellizco_anterior_px = distancia

func _panear_con_arrastre_de_dos_dedos(relativo_px: Vector2) -> void:
	# El terreno "sigue" a los dedos, como en cualquier mapa tactil.
	# Pantalla-y crece hacia abajo en Godot, pero "arriba de pantalla" es
	# +y de mapa (norte fijo), asi que se invierte ese eje.
	_objetivo_camara_m -= Vector2(relativo_px.x, -relativo_px.y) * METROS_POR_PIXEL_ARRASTRE
	_objetivo_camara_m.x = clampf(_objetivo_camara_m.x, 0.0, 192.0)
	_objetivo_camara_m.y = clampf(_objetivo_camara_m.y, 0.0, 192.0)
	_posicionar_camara()

func _resolver_toque(inicio_px: Vector2, fin_px: Vector2) -> void:
	if inicio_px.distance_to(fin_px) > UMBRAL_TOQUE_VS_ARRASTRE_PX:
		_seleccionar_en_rectangulo(inicio_px, fin_px)
		return
	var id_propio: int = _buscar_entidad_propia_en_pantalla(fin_px)
	if id_propio != -1:
		_seleccion = [id_propio]
		return
	if _construccion_pendiente != -1:
		_construir_en_toque(fin_px)
		return
	if not _seleccion.is_empty():
		_ordenar_a_la_seleccion(fin_px)

## Igual que _buscar_entidad_enemiga_en_pantalla pero para las propias, con
## un radio mas grande (dedo, no puntero fino) y sin contar edificios: igual
## que en _seleccionar_en_rectangulo, los edificios no se seleccionan para
## ordenes de movimiento.
func _buscar_entidad_propia_en_pantalla(posicion_px: Vector2) -> int:
	var mejor_id: int = -1
	var mejor_distancia: float = RADIO_TOQUE_PROPIO_PX
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != 0 or gestor.entidades.tipo[i] == CODIGO_CENTRO_AYLLU:
			continue
		var punto_pantalla: Vector2 = camara.unproject_position(mapa_a_mundo(gestor.entidades.x[i] / 100.0, gestor.entidades.y[i] / 100.0))
		var distancia: float = punto_pantalla.distance_to(posicion_px)
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor_id = gestor.entidades.id[i]
	return mejor_id

func _hay_aldeano_en_seleccion() -> bool:
	for id_entidad in _seleccion:
		var i: int = gestor.entidades.indice_de(id_entidad)
		if i != -1 and gestor.entidades.tipo[i] == CODIGO_ALDEANO:
			return true
	return false

func _construir_en_toque(posicion_px: Vector2) -> void:
	var punto_m: Vector2 = _click_a_mapa(posicion_px)
	var comando: Dictionary = {"type": Comandos.BUILD, "building": _construccion_pendiente, "x": int(punto_m.x * 100), "y": int(punto_m.y * 100), "units": _seleccion.duplicate()}
	_encolar_comando(0, comando)
	_construccion_pendiente = -1

## Mantener presionado el boton de grupo asigna la seleccion actual;
## soltarlo sin haber llegado a DURACION_MANTENER_GRUPO_S recuerda el grupo
## (selecciona sus sobrevivientes y centra la camara), como en cualquier RTS.
func _al_apretar_boton_de_grupo(numero: int) -> void:
	_grupo_con_el_dedo_encima = numero
	get_tree().create_timer(DURACION_MANTENER_GRUPO_S).timeout.connect(_al_cumplirse_mantener_grupo.bind(numero))

func _al_cumplirse_mantener_grupo(numero: int) -> void:
	if _grupo_con_el_dedo_encima == numero:
		_grupos_control[numero] = _seleccion.duplicate()
		_grupo_con_el_dedo_encima = -1

func _al_soltar_boton_de_grupo(numero: int) -> void:
	if _grupo_con_el_dedo_encima == numero:
		_recordar_grupo(numero)
	_grupo_con_el_dedo_encima = -1

func _recordar_grupo(numero: int) -> void:
	var vivos: Array = []
	for id_entidad in _grupos_control.get(numero, []):
		if gestor.entidades.indice_de(id_entidad) != -1:
			vivos.append(id_entidad)
	_grupos_control[numero] = vivos
	_seleccion = vivos.duplicate()
	if not vivos.is_empty():
		_centrar_camara_en_seleccion()

func _centrar_camara_en_seleccion() -> void:
	var suma_m := Vector2.ZERO
	var cantidad: int = 0
	for id_entidad in _seleccion:
		var i: int = gestor.entidades.indice_de(id_entidad)
		if i == -1:
			continue
		suma_m += Vector2(gestor.entidades.x[i], gestor.entidades.y[i]) / 100.0
		cantidad += 1
	if cantidad == 0:
		return
	_objetivo_camara_m = suma_m / cantidad
	_objetivo_camara_m.x = clampf(_objetivo_camara_m.x, 0.0, 192.0)
	_objetivo_camara_m.y = clampf(_objetivo_camara_m.y, 0.0, 192.0)
	_posicionar_camara()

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
	# Confirmacion sonora (tarea 28 del M4): solo para las ordenes del
	# jugador humano, no para el rival quieto (que ademas no emite ordenes).
	if jugador == 0 and _gestor_audio != null:
		_gestor_audio.reproducir_confirmacion(comando["type"])

## --- HUD de PC (tarea 18 del M2, docs/DIRECCION_ARTE.md "PC, a 1920 por
## 1080"): barra superior de recursos/poblacion/edad/ayni, minimapa con rio
## diagonal, panel de seleccion y boton de poder. Pendiente, documentado
## igual que en GestorPartida: colas de produccion (no hay produccion
## conectada todavia) y el cooldown real del boton de poder (CAST_POWER se
## valida pero no hace nada aun). La interfaz solo lee el estado del
## gestor y arma/encola comandos: nunca lo escribe (docs/ARQUITECTURA.md).

const AZUL_NOCHE := Color(0.07, 0.09, 0.16, 0.85)
const DORADO_BORDE := Color(0xF2 / 255.0, 0xB3 / 255.0, 0x3D / 255.0)
const CREMA_TEXTO := Color(0.95, 0.93, 0.85)
const NOMBRES_AYNI := {"dormida": "Dormida", "atenta": "Atenta", "generosa": "Generosa"}
const NOMBRES_EDAD := {1: "Arcaica", 2: "Clasica"}

func _panel_con_borde(color_fondo: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color_fondo
	estilo.border_color = DORADO_BORDE
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", estilo)
	return panel

## Panel azul noche con borde dorado redondeado, para cualquier boton de la
## interfaz (docs/DIRECCION_ARTE.md "Interfaz": "bordes dorados y de
## bronce"). Antes solo lo tenia el boton de poder; la tarea 26 lo reusa
## para todos los botones moviles.
func _estilizar_boton(boton: Button, radio_px: int = 12) -> void:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = AZUL_NOCHE
	estilo.border_color = DORADO_BORDE
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(radio_px)
	boton.add_theme_stylebox_override("normal", estilo)
	boton.add_theme_stylebox_override("hover", estilo)
	boton.add_theme_stylebox_override("pressed", estilo)
	boton.add_theme_color_override("font_color", CREMA_TEXTO)

func _etiqueta(texto: String, tamaño: int = 16) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_color_override("font_color", CREMA_TEXTO)
	etiqueta.add_theme_font_size_override("font_size", tamaño)
	return etiqueta

func _crear_hud() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	if _es_movil():
		_crear_hud_movil(capa)
	else:
		_crear_hud_pc(capa)

func _crear_hud_pc(capa: CanvasLayer) -> void:
	# Barra superior de 56 px: comida, madera, oro, favor, poblacion, edad y
	# ayni con nombre de estado.
	var barra_superior := _panel_con_borde(AZUL_NOCHE)
	barra_superior.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	barra_superior.custom_minimum_size = Vector2(0, 56)
	barra_superior.offset_bottom = 56
	capa.add_child(barra_superior)
	var fila_superior := HBoxContainer.new()
	fila_superior.add_theme_constant_override("separation", 24)
	barra_superior.add_child(fila_superior)
	_etiqueta_recursos = _etiqueta("")
	fila_superior.add_child(_etiqueta_recursos)
	_etiqueta_edad_ayni = _etiqueta("")
	fila_superior.add_child(_etiqueta_edad_ayni)

	# Panel inferior de seleccion de 180 px de alto.
	var panel_seleccion := _panel_con_borde(AZUL_NOCHE)
	panel_seleccion.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel_seleccion.custom_minimum_size = Vector2(0, 180)
	panel_seleccion.offset_top = -180
	panel_seleccion.offset_bottom = 0
	capa.add_child(panel_seleccion)
	_etiqueta_seleccion = _etiqueta("Sin seleccion", 18)
	panel_seleccion.add_child(_etiqueta_seleccion)

	# Minimapa de 280 por 280 px abajo a la izquierda.
	_minimapa = Minimapa.new()
	_minimapa.escena = self
	_minimapa.custom_minimum_size = Vector2(280, 280)
	_minimapa.position = Vector2(16, get_viewport().get_visible_rect().size.y - 180 - 280 - 16)
	capa.add_child(_minimapa)

	# Boton de poder divino, grande y redondo, a la derecha.
	_boton_poder = Button.new()
	_boton_poder.text = "Poder"
	_boton_poder.custom_minimum_size = Vector2(96, 96)
	var estilo_boton := StyleBoxFlat.new()
	estilo_boton.bg_color = AZUL_NOCHE
	estilo_boton.border_color = DORADO_BORDE
	estilo_boton.set_border_width_all(3)
	estilo_boton.set_corner_radius_all(48)
	_boton_poder.add_theme_stylebox_override("normal", estilo_boton)
	_boton_poder.add_theme_stylebox_override("hover", estilo_boton)
	_boton_poder.add_theme_stylebox_override("pressed", estilo_boton)
	_boton_poder.add_theme_color_override("font_color", CREMA_TEXTO)
	_boton_poder.position = Vector2(get_viewport().get_visible_rect().size.x - 96 - 24, get_viewport().get_visible_rect().size.y - 180 - 96 - 16)
	_boton_poder.pressed.connect(_al_presionar_boton_de_poder)
	capa.add_child(_boton_poder)

	# Boton de avanzar de edad (tarea 29 del M4, tutorial): sin esto no
	# habia ninguna forma de disparar RESEARCH_AGE desde la interfaz.
	_boton_avanzar_edad = Button.new()
	_boton_avanzar_edad.text = "Avanzar de Edad"
	_boton_avanzar_edad.custom_minimum_size = Vector2(140, 48)
	_estilizar_boton(_boton_avanzar_edad, 10)
	_boton_avanzar_edad.position = Vector2(get_viewport().get_visible_rect().size.x - 140 - 24, get_viewport().get_visible_rect().size.y - 180 - 96 - 16 - 48 - 12)
	_boton_avanzar_edad.pressed.connect(_al_presionar_boton_avanzar_edad)
	capa.add_child(_boton_avanzar_edad)

	_menu_radial = MenuRadialConstruccion.new()
	_menu_radial.position = get_viewport().get_visible_rect().size / 2.0
	_menu_radial.boton_elegido.connect(_al_elegir_opcion_radial)
	_menu_radial.visible = false
	capa.add_child(_menu_radial)

	_panel_tutorial = _panel_con_borde(AZUL_NOCHE)
	_panel_tutorial.position = Vector2(16, 64)
	_panel_tutorial.custom_minimum_size = Vector2(420, 60)
	capa.add_child(_panel_tutorial)
	_etiqueta_tutorial = _etiqueta("", 16)
	_etiqueta_tutorial.position = Vector2(12, 8)
	_panel_tutorial.add_child(_etiqueta_tutorial)

## --- HUD movil (tarea 26 del M4, docs/DIRECCION_ARTE.md "Celular,
## horizontal"): minimapa arriba a la izquierda, recursos arriba al centro,
## ayni arriba a la derecha con barra de progreso, grupos 1 a 4 a la
## izquierda, botones de accion grandes a la derecha, menu radial de
## construccion al centro inferior y panel de seleccion compacto abajo a la
## izquierda. Los botones de grupo y de accion usan la misma fuente de
## entrada que los toques de mapa (Control ya entiende toques sin nada
## especial de este lado).
func _crear_hud_movil(capa: CanvasLayer) -> void:
	var tam: Vector2 = get_viewport().get_visible_rect().size

	_minimapa = Minimapa.new()
	_minimapa.escena = self
	_minimapa.custom_minimum_size = Vector2(180, 180)
	_minimapa.position = Vector2(12, 12)
	capa.add_child(_minimapa)

	_etiqueta_recursos = _etiqueta("", 15)
	_etiqueta_recursos.position = Vector2(tam.x / 2.0 - 220, 16)
	capa.add_child(_etiqueta_recursos)

	var columna_ayni := VBoxContainer.new()
	columna_ayni.position = Vector2(tam.x - 220, 12)
	columna_ayni.custom_minimum_size = Vector2(200, 0)
	capa.add_child(columna_ayni)
	_etiqueta_edad_ayni = _etiqueta("", 14)
	columna_ayni.add_child(_etiqueta_edad_ayni)
	_barra_ayni = ProgressBar.new()
	_barra_ayni.min_value = float(_datos_ayni.get("minimo", 0))
	_barra_ayni.max_value = float(_datos_ayni.get("maximo", 100))
	_barra_ayni.show_percentage = false
	_barra_ayni.custom_minimum_size = Vector2(200, 14)
	var estilo_fondo_barra := StyleBoxFlat.new()
	estilo_fondo_barra.bg_color = AZUL_NOCHE
	estilo_fondo_barra.border_color = DORADO_BORDE
	estilo_fondo_barra.set_border_width_all(2)
	var estilo_relleno_barra := StyleBoxFlat.new()
	estilo_relleno_barra.bg_color = DORADO_BORDE
	_barra_ayni.add_theme_stylebox_override("background", estilo_fondo_barra)
	_barra_ayni.add_theme_stylebox_override("fill", estilo_relleno_barra)
	columna_ayni.add_child(_barra_ayni)

	var columna_grupos := VBoxContainer.new()
	columna_grupos.add_theme_constant_override("separation", 8)
	columna_grupos.position = Vector2(12, tam.y / 2.0 - 160)
	capa.add_child(columna_grupos)
	for numero in range(1, 5):
		var boton_grupo := Button.new()
		boton_grupo.text = str(numero)
		boton_grupo.custom_minimum_size = Vector2(64, 64)
		_estilizar_boton(boton_grupo)
		boton_grupo.button_down.connect(_al_apretar_boton_de_grupo.bind(numero))
		boton_grupo.button_up.connect(_al_soltar_boton_de_grupo.bind(numero))
		columna_grupos.add_child(boton_grupo)

	var columna_acciones := VBoxContainer.new()
	columna_acciones.add_theme_constant_override("separation", 12)
	columna_acciones.position = Vector2(tam.x - 72 - 16, tam.y / 2.0 - 160)
	capa.add_child(columna_acciones)
	_boton_poder = Button.new()
	_boton_poder.text = "Poder"
	_boton_poder.custom_minimum_size = Vector2(72, 72)
	_estilizar_boton(_boton_poder, 36)
	_boton_poder.pressed.connect(_al_presionar_boton_de_poder)
	columna_acciones.add_child(_boton_poder)
	_boton_construir = Button.new()
	_boton_construir.text = "Construir"
	_boton_construir.custom_minimum_size = Vector2(72, 72)
	_estilizar_boton(_boton_construir, 36)
	_boton_construir.pressed.connect(_al_presionar_boton_construir)
	columna_acciones.add_child(_boton_construir)
	var boton_detener := Button.new()
	boton_detener.text = "Detener"
	boton_detener.custom_minimum_size = Vector2(72, 72)
	_estilizar_boton(boton_detener, 36)
	boton_detener.pressed.connect(_al_presionar_boton_detener)
	columna_acciones.add_child(boton_detener)
	# Cuarto boton de accion (tarea 29 del M4): amplia la lista minima de
	# D28, pero sin esto no hay forma de avanzar de edad desde el celular
	# y la aceptacion de esta tarea lo exige.
	_boton_avanzar_edad = Button.new()
	_boton_avanzar_edad.text = "Edad"
	_boton_avanzar_edad.custom_minimum_size = Vector2(72, 72)
	_estilizar_boton(_boton_avanzar_edad, 36)
	_boton_avanzar_edad.pressed.connect(_al_presionar_boton_avanzar_edad)
	columna_acciones.add_child(_boton_avanzar_edad)

	_menu_radial = MenuRadialConstruccion.new()
	_menu_radial.position = Vector2(tam.x / 2.0, tam.y - 150)
	_menu_radial.boton_elegido.connect(_al_elegir_opcion_radial)
	_menu_radial.visible = false
	capa.add_child(_menu_radial)

	var panel_seleccion := _panel_con_borde(AZUL_NOCHE)
	panel_seleccion.position = Vector2(12, tam.y - 96)
	panel_seleccion.custom_minimum_size = Vector2(260, 80)
	capa.add_child(panel_seleccion)
	_etiqueta_seleccion = _etiqueta("Sin seleccion", 14)
	panel_seleccion.add_child(_etiqueta_seleccion)

	_panel_tutorial = _panel_con_borde(AZUL_NOCHE)
	_panel_tutorial.position = Vector2(12, 56)
	_panel_tutorial.custom_minimum_size = Vector2(tam.x - 24, 44)
	capa.add_child(_panel_tutorial)
	_etiqueta_tutorial = _etiqueta("", 13)
	_etiqueta_tutorial.position = Vector2(10, 6)
	_panel_tutorial.add_child(_etiqueta_tutorial)

func _al_presionar_boton_construir() -> void:
	if not _hay_aldeano_en_seleccion():
		return
	var nombres_por_codigo: Dictionary = {}
	for codigo in gestor.datos_edificios_por_codigo:
		var datos: Dictionary = gestor.datos_edificios_por_codigo[codigo]
		if datos.get("construible", false):
			nombres_por_codigo[codigo] = str(datos.get("nombre", "?"))
	_menu_radial_modo = "construccion"
	_menu_radial.abrir(nombres_por_codigo)

## Habilitado solo si el jugador ya tiene una Huaca terminada y comida
## suficiente (tarea 29 del M4): antes de esto no habia ninguna forma de
## avanzar de edad desde la interfaz, asi que un jugador nuevo nunca podia
## cumplir la aceptacion de este tutorial por si solo.
func _al_presionar_boton_avanzar_edad() -> void:
	if not _puede_avanzar_de_edad():
		return
	_menu_radial_modo = "edad"
	_menu_radial.abrir({1: "Apu", 2: "Chaska"})

func _puede_avanzar_de_edad() -> bool:
	if gestor.jugadores.edad[0] != Jugadores.EDAD_ARCAICA:
		return false # ya esta en la Edad Clasica: nada mas que avanzar en el MVP.
	if not _tiene_huaca_propia():
		return false
	var costo_milli: int = int(gestor.datos_economia.get("avance_edad_clasica", {}).get("costo", {}).get("comida", 0)) * 1000
	return gestor.jugadores.comida_milli[0] >= costo_milli

func _tiene_huaca_propia() -> bool:
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == 0 and gestor.entidades.tipo[i] == gestor.CODIGO_HUACA and gestor.entidades.construccion_terminada(i):
			return true
	return false

## Tutorial minimo (tarea 29 del M4): cuatro pasos de texto que avanzan
## solos leyendo el estado del gestor (nunca lo escriben, docs/
## ARQUITECTURA.md), sin paso manual de "siguiente". Se oculta solo
## cuando el jugador completa el ultimo paso (avanzar de edad), que es la
## aceptacion completa de la tarea.
func _actualizar_tutorial() -> void:
	if _paso_tutorial >= PASOS_TUTORIAL.size():
		_panel_tutorial.visible = false
		return
	var completo: bool = false
	match _paso_tutorial:
		0:
			for i in range(gestor.entidades.cantidad()):
				if gestor.entidades.dueño[i] == 0 and gestor.entidades.tipo_carga[i] != 0:
					completo = true
					break
		1:
			completo = _tiene_huaca_propia()
		2:
			var id_huaca: int = -1
			for i in range(gestor.entidades.cantidad()):
				if gestor.entidades.dueño[i] == 0 and gestor.entidades.tipo[i] == gestor.CODIGO_HUACA:
					id_huaca = gestor.entidades.id[i]
					break
			if id_huaca != -1:
				for i in range(gestor.entidades.cantidad()):
					if gestor.entidades.dueño[i] == 0 and gestor.entidades.objetivo_id[i] == id_huaca:
						completo = true
						break
		3:
			completo = gestor.jugadores.edad[0] != Jugadores.EDAD_ARCAICA
	if completo:
		_paso_tutorial += 1
	if _paso_tutorial >= PASOS_TUTORIAL.size():
		_panel_tutorial.visible = false
		return
	_panel_tutorial.visible = true
	_etiqueta_tutorial.text = PASOS_TUTORIAL[_paso_tutorial]

func _al_elegir_opcion_radial(codigo: int) -> void:
	if _menu_radial_modo == "edad":
		_encolar_comando(0, {"type": Comandos.RESEARCH_AGE, "god": codigo})
		_menu_radial.cerrar()
		return
	_al_elegir_construccion(codigo)

func _al_elegir_construccion(codigo: int) -> void:
	_construccion_pendiente = codigo
	_menu_radial.cerrar()

func _al_presionar_boton_detener() -> void:
	if _seleccion.is_empty():
		return
	_encolar_comando(0, {"type": Comandos.STOP, "units": _seleccion.duplicate()})

## Cuenta por tipo de la referencia movil ("panel de seleccion compacto...
## con cantidad por tipo"): por ejemplo "Aldeano x3, Lancero x2".
func _texto_seleccion_compacta() -> String:
	if _seleccion.is_empty():
		return "Sin seleccion"
	var cuenta_por_nombre: Dictionary = {}
	var orden_de_aparicion: Array = []
	for id_entidad in _seleccion:
		var i: int = gestor.entidades.indice_de(id_entidad)
		if i == -1:
			continue
		var nombre: String = str(gestor.datos_de_tipo(gestor.entidades.tipo[i]).get("nombre", "?"))
		if not cuenta_por_nombre.has(nombre):
			cuenta_por_nombre[nombre] = 0
			orden_de_aparicion.append(nombre)
		cuenta_por_nombre[nombre] += 1
	var partes: Array = []
	for nombre in orden_de_aparicion:
		partes.append("%s x%d" % [nombre, cuenta_por_nombre[nombre]])
	return ", ".join(partes) if not partes.is_empty() else "Sin seleccion"

func _al_presionar_boton_de_poder() -> void:
	# CAST_POWER se valida pero todavia no hace nada en GestorPartida (ver
	# su docstring): esto deja el cableado de la interfaz listo para
	# cuando exista.
	_encolar_comando(0, {"type": Comandos.CAST_POWER})

func _actualizar_hud() -> void:
	if gestor == null:
		return
	var comida: int = gestor.jugadores.comida_milli[0] / 1000
	var madera: int = gestor.jugadores.madera_milli[0] / 1000
	var oro: int = gestor.jugadores.oro_milli[0] / 1000
	var favor: int = gestor.jugadores.favor[0]
	var poblacion_usada: int = gestor.poblacion_usada_de(0)
	var poblacion_maxima: int = gestor.jugadores.poblacion_maxima[0]
	_etiqueta_recursos.text = "Comida %d   Madera %d   Oro %d   Favor %d   Poblacion %d/%d" % [comida, madera, oro, favor, poblacion_usada, poblacion_maxima]

	var edad: int = gestor.jugadores.edad[0]
	var ayni: int = gestor.jugadores.ayni[0]
	var nivel_ayni: Dictionary = SistemaAyni.nivel_de(ayni, _datos_ayni["niveles"])
	var nombre_ayni: String = NOMBRES_AYNI.get(nivel_ayni.get("id", "dormida"), "Dormida")
	_etiqueta_edad_ayni.text = "Edad %s   Ayni: %s (%d)" % [NOMBRES_EDAD.get(edad, "?"), nombre_ayni, ayni]

	if _barra_ayni != null:
		# HUD movil: panel de seleccion compacto con cantidad por tipo, y
		# barra de progreso de ayni (docs/DIRECCION_ARTE.md "Celular").
		_etiqueta_seleccion.text = _texto_seleccion_compacta()
		_barra_ayni.value = float(ayni)
	elif _seleccion.is_empty():
		_etiqueta_seleccion.text = "Sin seleccion"
	elif _seleccion.size() == 1:
		var i: int = gestor.entidades.indice_de(_seleccion[0])
		if i == -1:
			_etiqueta_seleccion.text = "Sin seleccion"
		else:
			var datos: Dictionary = gestor.datos_de_tipo(gestor.entidades.tipo[i])
			_etiqueta_seleccion.text = "%s   PV %d/%d" % [datos.get("nombre", "?"), gestor.entidades.vida[i], gestor.entidades.vida_maxima[i]]
	else:
		_etiqueta_seleccion.text = "%d unidades seleccionadas" % _seleccion.size()

	_minimapa.queue_redraw()
	if _boton_avanzar_edad != null:
		_boton_avanzar_edad.disabled = not _puede_avanzar_de_edad()
	_actualizar_tutorial()

## Minimapa circular... no, cuadrado de docs/DIRECCION_ARTE.md ("Minimapa
## de 280 por 280 px"), con el rio diagonal del Valle Andino, las dos bases,
## la huaca neutral y el rectangulo de la camara.
class Minimapa extends Control:
	const _AZUL_NOCHE := Color(0.07, 0.09, 0.16, 0.85)
	const _DORADO_BORDE := Color(0xF2 / 255.0, 0xB3 / 255.0, 0x3D / 255.0)
	const _CREMA_TEXTO := Color(0.95, 0.93, 0.85)
	const _TURQUESA := Color(0x19 / 255.0, 0xB8 / 255.0, 0xC4 / 255.0)

	var escena: Node3D

	func _mapa_a_px(punto_m: Vector2, lado: float, escala: float) -> Vector2:
		return Vector2(punto_m.x * escala, lado - punto_m.y * escala)

	func _draw() -> void:
		var lado: float = size.x
		draw_rect(Rect2(Vector2.ZERO, size), _AZUL_NOCHE)
		draw_rect(Rect2(Vector2.ZERO, size), _DORADO_BORDE, false, 2.0)

		var escala: float = lado / 192.0
		draw_line(_mapa_a_px(Vector2(0, 192), lado, escala), _mapa_a_px(Vector2(192, 0), lado, escala), _TURQUESA, 3.0)
		draw_circle(_mapa_a_px(Vector2(96, 96), lado, escala), 5.0, Color(0.8, 0.8, 0.8))
		draw_circle(_mapa_a_px(Vector2(36, 36), lado, escala), 6.0, escena.AZUL_JUGADOR_0)
		draw_circle(_mapa_a_px(Vector2(156, 156), lado, escala), 6.0, escena.ROJO_JUGADOR_1)

		if escena.camara:
			var objetivo_m: Vector2 = escena._objetivo_camara_m
			var altura: float = escena.ALTURAS_ZOOM[escena._indice_zoom]
			var medio_lado_m: float = altura * 0.9
			var esquina: Vector2 = _mapa_a_px(objetivo_m - Vector2(medio_lado_m, medio_lado_m), lado, escala)
			var lado_px: float = medio_lado_m * 2.0 * escala
			draw_rect(Rect2(esquina - Vector2(0, lado_px), Vector2(lado_px, lado_px)), _CREMA_TEXTO, false, 1.5)

## --- Niebla de guerra (tarea 19 del M2, docs/ARQUITECTURA.md "Niebla de
## guerra": "la simulacion conoce todo, la interfaz oculta lo no explorado
## y atenua lo explorado sin vision actual"). Puramente de interfaz: solo
## lee posiciones y vision_cm del GestorPartida, nunca escribe en el.
## Las unidades y edificios rivales se ocultan fuera de la vision actual
## del jugador 0; el terreno se cubre con una textura de niebla que es
## opaca en lo no explorado y semitransparente en lo explorado sin vision.
const NIEBLA_CELDAS_LADO: int = 48 # 4 m por celda: 192 m / 48.
const NIEBLA_METROS_POR_CELDA: float = 192.0 / float(NIEBLA_CELDAS_LADO)
const NIEBLA_ALPHA_NO_EXPLORADO: float = 1.0
const NIEBLA_ALPHA_EXPLORADO: float = 0.55

var _visto_alguna_vez: PackedByteArray = PackedByteArray()
var _imagen_niebla: Image
var _textura_niebla: ImageTexture
var _malla_niebla: MeshInstance3D

func _crear_niebla_de_guerra() -> void:
	_visto_alguna_vez.resize(NIEBLA_CELDAS_LADO * NIEBLA_CELDAS_LADO)
	_imagen_niebla = Image.create(NIEBLA_CELDAS_LADO, NIEBLA_CELDAS_LADO, false, Image.FORMAT_RGBA8)
	_imagen_niebla.fill(Color(0, 0, 0, NIEBLA_ALPHA_NO_EXPLORADO))
	_textura_niebla = ImageTexture.create_from_image(_imagen_niebla)

	var material := StandardMaterial3D.new()
	material.albedo_texture = _textura_niebla
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.no_depth_test = true

	var malla := PlaneMesh.new()
	malla.size = Vector2(192.0, 192.0)
	_malla_niebla = MeshInstance3D.new()
	_malla_niebla.mesh = malla
	_malla_niebla.material_override = material
	_malla_niebla.position = mapa_a_mundo(96.0, 96.0, 0.5)
	add_child(_malla_niebla)

## Circulos de vision del jugador 0: sus unidades y edificios vivos, con el
## vision_cm de sus datos de balance.
func _circulos_de_vision_jugador_0() -> Array:
	var circulos: Array = []
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != 0:
			continue
		var datos: Dictionary = gestor.datos_de_tipo(gestor.entidades.tipo[i])
		var vision_cm: int = int(datos.get("vision_cm", 0))
		if vision_cm > 0:
			circulos.append(Vector3(gestor.entidades.x[i], gestor.entidades.y[i], vision_cm))
	return circulos

func _actualizar_niebla_de_guerra() -> void:
	var circulos: Array = _circulos_de_vision_jugador_0()

	for gy in range(NIEBLA_CELDAS_LADO):
		for gx in range(NIEBLA_CELDAS_LADO):
			var centro_x_cm: float = (gx + 0.5) * NIEBLA_METROS_POR_CELDA * 100.0
			var centro_y_cm: float = (gy + 0.5) * NIEBLA_METROS_POR_CELDA * 100.0
			var visible_ahora: bool = false
			for circulo in circulos:
				var dx: float = centro_x_cm - circulo.x
				var dy: float = centro_y_cm - circulo.y
				if dx * dx + dy * dy <= circulo.z * circulo.z:
					visible_ahora = true
					break
			var indice: int = gy * NIEBLA_CELDAS_LADO + gx
			if visible_ahora:
				_visto_alguna_vez[indice] = 1
				_imagen_niebla.set_pixel(gx, NIEBLA_CELDAS_LADO - 1 - gy, Color(0, 0, 0, 0.0))
			elif _visto_alguna_vez[indice] == 1:
				_imagen_niebla.set_pixel(gx, NIEBLA_CELDAS_LADO - 1 - gy, Color(0, 0, 0, NIEBLA_ALPHA_EXPLORADO))
			else:
				_imagen_niebla.set_pixel(gx, NIEBLA_CELDAS_LADO - 1 - gy, Color(0, 0, 0, NIEBLA_ALPHA_NO_EXPLORADO))
	_textura_niebla.update(_imagen_niebla)

	# Oculta unidades y edificios rivales fuera de la vision actual: la
	# niebla no solo atenua el terreno, tambien esconde la informacion que
	# la simulacion ve pero el jugador 0 todavia no.
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == 0:
			continue
		var nodo: Node3D = _nodos_por_id.get(gestor.entidades.id[i])
		if nodo == null:
			continue
		var visible_ahora: bool = false
		for circulo in circulos:
			var dx: float = gestor.entidades.x[i] - circulo.x
			var dy: float = gestor.entidades.y[i] - circulo.y
			if dx * dx + dy * dy <= circulo.z * circulo.z:
				visible_ahora = true
				break
		nodo.visible = visible_ahora

## Menu radial de construccion (tarea 26 del M4, docs/DIRECCION_ARTE.md
## "Menu radial de construccion al centro inferior, con nombres correctos:
## Wasi, Colca, Anden, Huaca, Cuartel, Atalaya"). Arranca cerrado; abrir()
## arma un boton redondo por edificio construible, repartidos en un arco de
## 180 grados hacia arriba desde su centro, para no taparse con el dedo.
## Los nombres y el orden salen de los datos (gestor.datos_edificios_por_
## codigo), nunca escritos a mano aca.
class MenuRadialConstruccion extends Control:
	signal boton_elegido(codigo: int)

	const RADIO_PX: float = 110.0
	const LADO_BOTON_PX: float = 72.0
	const _AZUL_NOCHE := Color(0.07, 0.09, 0.16, 0.85)
	const _DORADO_BORDE := Color(0xF2 / 255.0, 0xB3 / 255.0, 0x3D / 255.0)
	const _CREMA_TEXTO := Color(0.95, 0.93, 0.85)

	func _estilizar(boton: Button) -> void:
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = _AZUL_NOCHE
		estilo.border_color = _DORADO_BORDE
		estilo.set_border_width_all(3)
		estilo.set_corner_radius_all(int(LADO_BOTON_PX / 2.0))
		boton.add_theme_stylebox_override("normal", estilo)
		boton.add_theme_stylebox_override("hover", estilo)
		boton.add_theme_stylebox_override("pressed", estilo)
		boton.add_theme_color_override("font_color", _CREMA_TEXTO)

	func abrir(nombres_por_codigo: Dictionary) -> void:
		for hijo in get_children():
			hijo.queue_free()
		var codigos: Array = nombres_por_codigo.keys()
		var cantidad: int = codigos.size()
		for indice in range(cantidad):
			var fraccion: float = float(indice) / float(max(cantidad - 1, 1))
			var angulo: float = PI + fraccion * PI
			var codigo: int = codigos[indice]
			var boton := Button.new()
			boton.text = str(nombres_por_codigo[codigo])
			boton.custom_minimum_size = Vector2(LADO_BOTON_PX, LADO_BOTON_PX)
			boton.position = Vector2(cos(angulo), sin(angulo)) * RADIO_PX - Vector2(LADO_BOTON_PX, LADO_BOTON_PX) / 2.0
			_estilizar(boton)
			boton.pressed.connect(_al_elegir.bind(codigo))
			add_child(boton)

		var boton_cancelar := Button.new()
		boton_cancelar.text = "Cancelar"
		boton_cancelar.custom_minimum_size = Vector2(LADO_BOTON_PX, LADO_BOTON_PX)
		boton_cancelar.position = Vector2(-LADO_BOTON_PX / 2.0, RADIO_PX * 0.4)
		_estilizar(boton_cancelar)
		boton_cancelar.pressed.connect(cerrar)
		add_child(boton_cancelar)

		visible = true

	func cerrar() -> void:
		visible = false

	func _al_elegir(codigo: int) -> void:
		boton_elegido.emit(codigo)
