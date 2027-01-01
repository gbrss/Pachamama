## Escena de comparacion visual (tarea 15 del M2, docs/PROMPTS_VISUALES_
## CLAUDE_CODE.md "preparacion" + "sesion V1"). Construye el entorno del
## Valle Andino en game/data/mapa_valle_andino.json segun docs/
## DIRECCION_ARTE.md: terreno por zonas, rio turquesa diagonal, isla
## central, dos puentes, andenes decorativos, bosque y rocas con
## MultiMesh, montañas de fondo, sol calido, sombras y niebla.
##
## Esto es render puro: no toca game/sim/ ni lee estado de una partida.
## Las tres camaras guardadas (CamaraBase, CamaraCombate, CamaraMovil)
## siguen el encuadre de las referencias de docs/referencias/.
extends Node3D

const TAMANO_MAPA_M: float = 192.0
const MITAD_MAPA_M: float = TAMANO_MAPA_M / 2.0

# Paleta de docs/DIRECCION_ARTE.md.
const VERDE_ANDEN := Color(0x6F / 255.0, 0xA8 / 255.0, 0x4F / 255.0)
const VERDE_OSCURO := Color(0x2F / 255.0, 0x6B / 255.0, 0x3A / 255.0)
const OCRE := Color(0xC9 / 255.0, 0x8B / 255.0, 0x4B / 255.0)
const PIEDRA := Color(0x8A / 255.0, 0x7F / 255.0, 0x72 / 255.0)
const TURQUESA := Color(0x19 / 255.0, 0xB8 / 255.0, 0xC4 / 255.0)
const AZUL_EQUIPO := Color(0x1E / 255.0, 0x6F / 255.0, 0xD9 / 255.0)
const ROJO_EQUIPO := Color(0xC9 / 255.0, 0x3A / 255.0, 0x32 / 255.0)

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 12345 # fijo: la escena de comparacion siempre se ve igual
	_crear_ambiente()
	_crear_sol()
	_crear_terreno()
	_crear_rio_y_puentes()
	_crear_andenes_decorativos()
	_crear_montañas_de_fondo()
	_crear_vegetacion_y_rocas()
	_crear_base_de_ejemplo()
	_ubicar_camaras()

## Convierte coordenadas del mapa (metros, origen suroeste, y hacia el
## norte) a espacio de mundo de Godot, centrado en el origen. Norte del
## mapa queda en -Z, para que la camara con norte fijo arriba de la
## pantalla no necesite rotar en yaw (docs/DIRECCION_ARTE.md "norte fijo
## arriba de la pantalla. Sin rotacion libre").
static func mapa_a_mundo(x_m: float, y_m: float, altura: float = 0.0) -> Vector3:
	return Vector3(x_m - MITAD_MAPA_M, altura, -(y_m - MITAD_MAPA_M))

func _crear_ambiente() -> void:
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_SKY
	var cielo := Sky.new()
	var material_cielo := ProceduralSkyMaterial.new()
	material_cielo.sky_top_color = Color(0.42, 0.62, 0.85)
	material_cielo.sky_horizon_color = Color(0.75, 0.82, 0.78)
	material_cielo.ground_bottom_color = Color(0.35, 0.4, 0.3)
	material_cielo.ground_horizon_color = Color(0.75, 0.82, 0.78)
	material_cielo.sun_angle_max = 30.0
	cielo.sky_material = material_cielo
	entorno.sky = cielo
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	entorno.ambient_light_color = Color(0.75, 0.85, 0.95)
	entorno.ambient_light_energy = 0.35

	# Niebla ligera azulada solo para el fondo (docs/DIRECCION_ARTE.md).
	entorno.fog_enabled = true
	entorno.fog_light_color = Color(0.72, 0.82, 0.88)
	entorno.fog_density = 0.0
	entorno.fog_depth_begin = 90.0
	entorno.fog_depth_end = 220.0
	entorno.fog_sky_affect = 0.35

	# Correccion de color: saturacion ~1.15, contraste ~1.05, tonemap suave.
	entorno.adjustment_enabled = true
	entorno.adjustment_saturation = 1.15
	entorno.adjustment_contrast = 1.05
	entorno.adjustment_brightness = 1.0
	entorno.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var mundo := WorldEnvironment.new()
	mundo.name = "Ambiente"
	mundo.environment = entorno
	add_child(mundo)

func _crear_sol() -> void:
	var sol := DirectionalLight3D.new()
	sol.name = "SolMañana"
	sol.light_color = Color(1.0, 0.92, 0.78) # calido de mañana
	sol.light_energy = 1.2
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 120.0
	# Angulo bajo de mañana, viniendo del noreste, sombras suaves.
	sol.rotation_degrees = Vector3(-35.0, -55.0, 0.0)
	add_child(sol)

## Terreno pintado por zonas: hierba base, caminos de tierra cerca de las
## bases, arena y piedra en las orillas del rio, roca en los cerros de
## oro. La altura decorativa se deja para una iteracion futura: no afecta
## el gameplay (docs/MAPA_VALLE_ANDINO.md) y agregarla ahora costaria
## generar un mesh subdividido completo por poco beneficio visual en esta
## primera entrega.
func _crear_terreno() -> void:
	var base := MeshInstance3D.new()
	base.name = "TerrenoBase"
	var malla_base := PlaneMesh.new()
	malla_base.size = Vector2(TAMANO_MAPA_M, TAMANO_MAPA_M)
	malla_base.subdivide_width = 32
	malla_base.subdivide_depth = 32
	base.mesh = malla_base
	base.material_override = _material_sin_brillo(VERDE_ANDEN)
	add_child(base)

	# Caminos, orillas y cerros de oro son el mismo disco chato repetido
	# muchas veces con distinto radio y color: un solo MultiMesh por color
	# (tarea 27 del M4, presupuesto de draw calls), en vez de un
	# MeshInstance3D por parche como antes.
	var parches_ocre: Array = []
	for base_m in [Vector2(36, 36), Vector2(156, 156)]:
		parches_ocre.append([base_m, 8.0])

	var parches_piedra: Array = []
	var n: int = 24
	for i in range(n + 1):
		var t: float = float(i) / float(n)
		var x: float = lerp(0.0, TAMANO_MAPA_M, t)
		var y: float = TAMANO_MAPA_M - x
		parches_piedra.append([Vector2(x, y), 10.0])
	for centro_m in [Vector2(54, 46), Vector2(138, 146), Vector2(44, 116), Vector2(148, 76), Vector2(88, 104), Vector2(104, 88)]:
		parches_piedra.append([centro_m, 7.0])

	_crear_multimesh_parches(parches_ocre, OCRE, "CaminosDeBase")
	_crear_multimesh_parches(parches_piedra, PIEDRA, "OrillasYCerros")

## Disco unitario (radio 1) escalado por instancia al radio real de cada
## parche: un CylinderMesh compartido + MultiMesh, un solo draw call para
## todos los parches de un mismo color.
func _crear_multimesh_parches(parches: Array, color: Color, nombre: String) -> void:
	if parches.is_empty():
		return
	var malla := CylinderMesh.new()
	malla.top_radius = 1.0
	malla.bottom_radius = 1.0
	malla.height = 0.05
	malla.radial_segments = 16

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malla
	multimesh.instance_count = parches.size()
	for i in range(parches.size()):
		var centro_m: Vector2 = parches[i][0]
		var radio_m: float = parches[i][1]
		var t := Transform3D(Basis().scaled(Vector3(radio_m, 1.0, radio_m)), mapa_a_mundo(centro_m.x, centro_m.y, 0.03))
		multimesh.set_instance_transform(i, t)

	var instancia := MultiMeshInstance3D.new()
	instancia.name = nombre
	instancia.multimesh = multimesh
	instancia.material_override = _material_sin_brillo(color)
	add_child(instancia)

## Rio turquesa diagonal (x + y = 192, 8 m de ancho) con la isla central y
## los dos puentes de piedra, segun docs/MAPA_VALLE_ANDINO.md.
func _crear_rio_y_puentes() -> void:
	var rio := MeshInstance3D.new()
	rio.name = "Rio"
	var malla := BoxMesh.new()
	# La diagonal del mapa mide TAMANO_MAPA_M * sqrt(2); un poco mas larga
	# para que no se vean cortes en los bordes del mapa.
	malla.size = Vector3(TAMANO_MAPA_M * 1.45, 0.3, 8.0)
	rio.mesh = malla
	var material_rio := StandardMaterial3D.new()
	material_rio.albedo_color = TURQUESA
	material_rio.metallic = 0.1
	material_rio.roughness = 0.15
	material_rio.emission_enabled = true
	material_rio.emission = TURQUESA
	material_rio.emission_energy_multiplier = 0.08
	rio.material_override = material_rio
	rio.position = mapa_a_mundo(MITAD_MAPA_M, MITAD_MAPA_M, 0.05)
	# x_m + y_m = 192 equivale, en mundo, a mundo.z = mundo.x (se puede
	# verificar con los dos puentes): la caja, con su eje largo en X local,
	# necesita -45 grados, no +45, para quedar sobre esa diagonal.
	rio.rotation_degrees = Vector3(0, -45, 0)
	add_child(rio)

	# Isla central: plataforma de piedra que tapa el rio en el circulo de
	# 14 m de docs/MAPA_VALLE_ANDINO.md. Sin huaca ni unidades todavia
	# (docs/PROMPTS_VISUALES_CLAUDE_CODE.md, sesion V1).
	_agregar_puente_o_isla(Vector2(96, 96), 14.0, "IslaCentral")
	_agregar_puente_o_isla(Vector2(64, 128), 9.0, "PuenteNoroeste")
	_agregar_puente_o_isla(Vector2(128, 64), 9.0, "PuenteSureste")

func _agregar_puente_o_isla(centro_m: Vector2, radio_m: float, nombre: String) -> void:
	var plataforma := MeshInstance3D.new()
	plataforma.name = nombre
	var malla := CylinderMesh.new()
	malla.top_radius = radio_m
	malla.bottom_radius = radio_m + 1.0
	malla.height = 0.6
	malla.radial_segments = 24
	plataforma.mesh = malla
	plataforma.material_override = _material_sin_brillo(PIEDRA)
	plataforma.position = mapa_a_mundo(centro_m.x, centro_m.y, 0.15)
	add_child(plataforma)

## Andenes decorativos en las esquinas del mapa (terrazas de piedra, no
## bloquean): docs/DIRECCION_ARTE.md.
## Las 12 terrazas (4 esquinas x 3 anillos) son el mismo tronco de cono,
## solo con otro radio/alto/color: un MultiMesh con color por instancia
## (tarea 27 del M4) en vez de 12 MeshInstance3D.
func _crear_andenes_decorativos() -> void:
	var esquinas: Array = [Vector2(10, 10), Vector2(182, 182), Vector2(10, 182), Vector2(182, 10)]
	var malla := CylinderMesh.new()
	malla.top_radius = 1.0
	malla.bottom_radius = 1.0 + 0.6 / 6.0 # proporcion del anillo base (radio 6, borde +0.6)
	malla.height = 1.0
	malla.radial_segments = 12

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = malla
	multimesh.instance_count = esquinas.size() * 3
	var indice: int = 0
	for esquina in esquinas:
		for anillo in range(3):
			var radio: float = 6.0 + anillo * 2.5
			var altura: float = 0.4 + anillo * 0.35
			var t := Transform3D(Basis().scaled(Vector3(radio, altura, radio)), mapa_a_mundo(esquina.x, esquina.y, altura / 2.0))
			multimesh.set_instance_transform(indice, t)
			multimesh.set_instance_color(indice, PIEDRA.lerp(VERDE_OSCURO, 0.15 * anillo))
			indice += 1

	var instancia := MultiMeshInstance3D.new()
	instancia.name = "AndenesDecorativos"
	instancia.multimesh = multimesh
	var material := _material_sin_brillo(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	instancia.material_override = material
	add_child(instancia)

## Cordillera nevada de fondo, fuera del area jugable: no bloquea ni se
## puede construir ahi (docs/DIRECCION_ARTE.md).
## 28 conos de nieve, cada uno con su propio radio/alto/rotacion: un solo
## MultiMesh (tarea 27 del M4) en vez de 28 MeshInstance3D.
func _crear_montañas_de_fondo() -> void:
	var malla := CylinderMesh.new()
	malla.top_radius = 0.0
	malla.bottom_radius = 1.0
	malla.height = 1.0
	malla.radial_segments = 6

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malla
	var cantidad: int = 28
	multimesh.instance_count = cantidad
	for i in range(cantidad):
		var angulo: float = (float(i) / float(cantidad)) * TAU
		# Bien lejos de cualquier posicion de camara (el mapa llega hasta
		# ~96 m del centro y la camara queda otros ~35 m mas atras).
		var distancia: float = 230.0 + _rng.randf_range(-10.0, 30.0)
		var x: float = cos(angulo) * distancia
		var z: float = sin(angulo) * distancia
		var radio: float = _rng.randf_range(18.0, 32.0)
		var altura: float = _rng.randf_range(40.0, 75.0)
		var basis := Basis().rotated(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(radio, altura, radio))
		multimesh.set_instance_transform(i, Transform3D(basis, Vector3(x, altura / 2.0, z)))

	var instancia := MultiMeshInstance3D.new()
	instancia.name = "MontañasDeFondo"
	instancia.multimesh = multimesh
	instancia.material_override = _material_sin_brillo(Color(0.92, 0.94, 0.97))
	add_child(instancia)

## Bosque de queuñas y rocas con MultiMesh (docs/DIRECCION_ARTE.md regla
## de rendimiento: "vegetacion, rocas y props repetidos van con
## MultiMesh"), dispersos en los clusters de game/data/mapa_valle_andino.json.
func _crear_vegetacion_y_rocas() -> void:
	var clusters_arbol: Array = [
		{"centro": Vector2(22, 58), "radio": 8.0, "nodos": 18},
		{"centro": Vector2(170, 134), "radio": 8.0, "nodos": 18},
		{"centro": Vector2(28, 132), "radio": 10.0, "nodos": 24},
		{"centro": Vector2(164, 60), "radio": 10.0, "nodos": 24},
	]
	var puntos_arboles: Array[Vector3] = []
	for cluster in clusters_arbol:
		puntos_arboles.append_array(_puntos_en_disco(cluster["centro"], cluster["radio"], int(cluster["nodos"]) * 3))
	_crear_multimesh_arboles(puntos_arboles)

	var clusters_oro: Array = [
		{"centro": Vector2(54, 46), "radio": 4.0}, {"centro": Vector2(138, 146), "radio": 4.0},
		{"centro": Vector2(44, 116), "radio": 5.0}, {"centro": Vector2(148, 76), "radio": 5.0},
		{"centro": Vector2(88, 104), "radio": 4.0}, {"centro": Vector2(104, 88), "radio": 4.0},
	]
	var puntos_rocas: Array[Vector3] = []
	for cluster in clusters_oro:
		puntos_rocas.append_array(_puntos_en_disco(cluster["centro"], cluster["radio"] + 2.0, 10))
	# Rocas tambien salpicadas por el mapa, no solo en los cerros de oro.
	puntos_rocas.append_array(_puntos_en_disco(Vector2(96, 96), 85.0, 40))
	_crear_multimesh_rocas(puntos_rocas)

func _puntos_en_disco(centro_m: Vector2, radio_m: float, cantidad: int) -> Array[Vector3]:
	var puntos: Array[Vector3] = []
	for _i in range(cantidad):
		var angulo: float = _rng.randf_range(0.0, TAU)
		var distancia: float = sqrt(_rng.randf()) * radio_m
		var x: float = centro_m.x + cos(angulo) * distancia
		var y: float = centro_m.y + sin(angulo) * distancia
		puntos.append(mapa_a_mundo(x, y))
	return puntos

func _crear_multimesh_arboles(puntos: Array[Vector3]) -> void:
	var tronco := CylinderMesh.new()
	tronco.top_radius = 0.18
	tronco.bottom_radius = 0.25
	tronco.height = 2.2
	var copa := CylinderMesh.new()
	copa.top_radius = 0.0
	copa.bottom_radius = 1.4
	copa.height = 3.2

	var malla_arbol := ArrayMesh.new()
	var transformacion_copa := Transform3D(Basis(), Vector3(0, 2.2, 0))
	malla_arbol.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tronco.get_mesh_arrays())
	var arrays_copa: Array = copa.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays_copa[Mesh.ARRAY_VERTEX]
	for i in range(vertices.size()):
		vertices[i] = transformacion_copa * vertices[i]
	arrays_copa[Mesh.ARRAY_VERTEX] = vertices
	malla_arbol.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_copa)
	malla_arbol.surface_set_material(0, _material_sin_brillo(Color(0.42, 0.3, 0.2)))
	malla_arbol.surface_set_material(1, _material_sin_brillo(VERDE_OSCURO))

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malla_arbol
	multimesh.instance_count = puntos.size()
	for i in range(puntos.size()):
		var t := Transform3D(Basis().rotated(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.2)), puntos[i])
		multimesh.set_instance_transform(i, t)

	var instancia := MultiMeshInstance3D.new()
	instancia.name = "BosqueDeQueuñas"
	instancia.multimesh = multimesh
	add_child(instancia)

func _crear_multimesh_rocas(puntos: Array[Vector3]) -> void:
	var malla := BoxMesh.new()
	malla.size = Vector3(0.9, 0.7, 0.9)
	malla.material = _material_sin_brillo(PIEDRA)

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malla
	multimesh.instance_count = puntos.size()
	for i in range(puntos.size()):
		var escala: float = _rng.randf_range(0.6, 1.5)
		var t := Transform3D(Basis().rotated(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(escala, escala * 0.8, escala)), puntos[i] + Vector3(0, 0.3, 0))
		multimesh.set_instance_transform(i, t)

	var instancia := MultiMeshInstance3D.new()
	instancia.name = "Rocas"
	instancia.multimesh = multimesh
	add_child(instancia)

func _material_sin_brillo(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.metallic = 0.0
	return material

## Tres camaras guardadas con el mismo angulo fijo (FOV 32, inclinacion 50
## grados, zoom normal de 42 m, norte arriba): base del jugador, combate
## en la huaca y vista movil (docs/DIRECCION_ARTE.md).
func _ubicar_camaras() -> void:
	# El objetivo queda bien dentro del mapa (no cerca del borde sur), para
	# que la camara, que queda detras (al sur) del objetivo, no se meta
	# entre las montañas de fondo.
	_agregar_camara("CamaraBase", Vector2(39, 39), 42.0)
	_agregar_camara("CamaraCombate", Vector2(96, 96), 42.0)
	_agregar_camara("CamaraMovil", Vector2(39, 39), 42.0)

## La base del jugador 0, con edificios y aldeanos placeholder (tarea 16
## del M2, docs/PROMPTS_VISUALES_CLAUDE_CODE.md "sesion V2"): Centro del
## Ayllu, dos Wasi, Colca elevada, andenes con cultivos, Huaca con
## ofrendas, estandartes azules, cercas, canastos, dos llamas, tres
## aldeanos recolectando papas y un chasqui corriendo.
## Todo colgado de un solo nodo "BaseDeEjemplo" (tarea 27 del M4): asi
## escena_partida.gd puede sacarla igual que saca las camaras cuando reusa
## este entorno para jugar de verdad, sin que esta base de attrezzo quede
## flotando encima de la partida real.
func _crear_base_de_ejemplo() -> void:
	const AZUL_JUGADOR_0 := Color(0x1E / 255.0, 0x6F / 255.0, 0xD9 / 255.0)
	var contenedor := Node3D.new()
	contenedor.name = "BaseDeEjemplo"
	add_child(contenedor)

	_agregar_edificio(contenedor, "centro_ayllu", Vector2(36, 36), AZUL_JUGADOR_0)
	_agregar_edificio(contenedor, "wasi", Vector2(28, 32), AZUL_JUGADOR_0, 20.0)
	_agregar_edificio(contenedor, "wasi", Vector2(30, 44), AZUL_JUGADOR_0, -35.0)
	_agregar_edificio(contenedor, "colca", Vector2(50, 30), AZUL_JUGADOR_0)
	_agregar_edificio(contenedor, "anden", Vector2(24, 40), AZUL_JUGADOR_0)
	_agregar_edificio(contenedor, "huaca", Vector2(50, 46), AZUL_JUGADOR_0)

	for punto in [Vector2(32, 28), Vector2(40, 28), Vector2(34, 46)]:
		var cerca: Node3D = ModelosPlaceholder.crear_cerca(2.0)
		cerca.position = mapa_a_mundo(punto.x, punto.y)
		cerca.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		contenedor.add_child(cerca)

	for punto in [Vector2(37, 33), Vector2(39, 34)]:
		var canasto: Node3D = ModelosPlaceholder.crear_canasto()
		canasto.position = mapa_a_mundo(punto.x, punto.y)
		contenedor.add_child(canasto)

	for punto in [Vector2(41, 38), Vector2(33, 39)]:
		var llama: Node3D = ModelosPlaceholder.crear_llama()
		llama.position = mapa_a_mundo(punto.x, punto.y)
		llama.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		contenedor.add_child(llama)

	# Tres aldeanos "recolectando" cerca de un cultivo, con su anillo de
	# seleccion, y un chasqui en postura de corredor cerca de la base.
	for punto in [Vector2(24, 38), Vector2(24, 41), Vector2(26, 43)]:
		var aldeano: Node3D = ModelosPlaceholder.crear_unidad("aldeano", AZUL_JUGADOR_0)
		aldeano.position = mapa_a_mundo(punto.x, punto.y)
		contenedor.add_child(aldeano)

	var chasqui: Node3D = ModelosPlaceholder.crear_unidad("chasqui", AZUL_JUGADOR_0)
	chasqui.position = mapa_a_mundo(50, 40)
	chasqui.rotation_degrees.y = -60.0
	contenedor.add_child(chasqui)

func _agregar_edificio(contenedor: Node3D, tipo_id: String, centro_m: Vector2, color_equipo: Color, rotacion_y_grados: float = 0.0) -> void:
	var edificio: Node3D = ModelosPlaceholder.crear_edificio(tipo_id, color_equipo)
	edificio.position = mapa_a_mundo(centro_m.x, centro_m.y)
	edificio.rotation_degrees.y = rotacion_y_grados
	contenedor.add_child(edificio)

func _agregar_camara(nombre: String, objetivo_m: Vector2, altura_m: float) -> void:
	const INCLINACION_GRADOS: float = 50.0
	var camara := Camera3D.new()
	camara.name = nombre
	camara.fov = 32.0
	var objetivo: Vector3 = mapa_a_mundo(objetivo_m.x, objetivo_m.y, 0.0)
	var distancia_horizontal: float = altura_m / tan(deg_to_rad(INCLINACION_GRADOS))
	camara.position = objetivo + Vector3(0, altura_m, distancia_horizontal)
	add_child(camara)
	camara.look_at(objetivo, Vector3.UP)
