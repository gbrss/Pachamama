## Agrupa las unidades (no los edificios, que siguen con su propio nodo:
## hay pocos) en MultiMeshInstance3D por tipo y equipo (tarea 27 del M4:
## "MultiMesh, atlas de texturas y presupuesto de draw calls. Aceptacion:
## 30 fps estables con 200 unidades en gama media"). Antes cada unidad era
## 2 a 5 MeshInstance3D con material propio: 200 unidades pasaban largo el
## presupuesto de 100 draw calls de docs/DIRECCION_ARTE.md. Ahora cada
## combinacion (tipo, equipo) es UN MultiMeshInstance3D con la malla
## fusionada de ModelosPlaceholder.crear_malla_fusionada(): con 7 tipos de
## unidad y 2 equipos, a lo sumo 14 draw calls para todas las unidades,
## mas uno para el anillo de seleccion de cada equipo.
##
## No escribe en game/sim/: solo lee posiciones y las vuelca en el
## MultiMesh. Solo la interfaz (escena_partida.gd) sabe que unidad esta
## seleccionada o visible; este lote solo recibe listas ya filtradas.
class_name LoteUnidades
extends RefCounted

const RADIO_ANILLO_CM: int = 35

var _padre: Node3D
var _pools: Dictionary = {} # clave:String -> MultiMeshInstance3D
var _mallas_cache: Dictionary = {} # clave:String -> ArrayMesh
var _material: StandardMaterial3D
var _malla_anillo: TorusMesh
var _material_anillo: Dictionary = {} # jugador:int -> StandardMaterial3D

func _init(padre: Node3D) -> void:
	_padre = padre
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.9

	_malla_anillo = TorusMesh.new()
	_malla_anillo.inner_radius = RADIO_ANILLO_CM / 100.0
	_malla_anillo.outer_radius = RADIO_ANILLO_CM / 100.0 + 0.08

func _clave(tipo_id: String, jugador: int) -> String:
	return "%s|%d" % [tipo_id, jugador]

func _obtener_pool(clave: String, malla: Mesh, material: Material) -> MultiMeshInstance3D:
	if _pools.has(clave):
		return _pools[clave]
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = malla
	multimesh.instance_count = 0
	var instancia := MultiMeshInstance3D.new()
	instancia.multimesh = multimesh
	instancia.material_override = material
	_padre.add_child(instancia)
	_pools[clave] = instancia
	return instancia

func _malla_de_unidad(tipo_id: String, jugador: int, color_equipo: Color) -> Mesh:
	var clave: String = _clave(tipo_id, jugador)
	if not _mallas_cache.has(clave):
		_mallas_cache[clave] = ModelosPlaceholder.crear_malla_fusionada(tipo_id, color_equipo)
	return _mallas_cache[clave]

func _material_de_anillo(jugador: int, color_equipo: Color) -> StandardMaterial3D:
	if not _material_anillo.has(jugador):
		var material := StandardMaterial3D.new()
		material.albedo_color = color_equipo
		material.emission_enabled = true
		material.emission = color_equipo
		material.emission_energy_multiplier = 1.5
		_material_anillo[jugador] = material
	return _material_anillo[jugador]

## gestor: la partida. tipo_id_por_codigo: codigo de unidad -> id de texto
## (solo unidades; un codigo de edificio no esta ahi y esas entidades se
## ignoran, porque siguen con nodo propio). colores_por_jugador: jugador ->
## Color. es_visible(id_entidad, jugador) -> bool decide la niebla de
## guerra. mapa_a_mundo(x_m, y_m) -> Vector3 convierte metros de mapa a
## posicion de mundo (la misma funcion que usa escena_partida.gd).
## seleccion: ids de entidad con el anillo encendido.
func actualizar(gestor: GestorPartida, tipo_id_por_codigo: Dictionary, colores_por_jugador: Dictionary, es_visible: Callable, mapa_a_mundo: Callable, seleccion: Array) -> void:
	var transforms_por_clave: Dictionary = {} # clave -> Array[Transform3D]
	var seleccion_set: Dictionary = {}
	for id_seleccionado in seleccion:
		seleccion_set[id_seleccionado] = true

	for i in range(gestor.entidades.cantidad()):
		var tipo_id: String = tipo_id_por_codigo.get(gestor.entidades.tipo[i], "")
		if tipo_id.is_empty():
			continue # edificio: lo maneja escena_partida.gd con su propio nodo.
		var jugador: int = gestor.entidades.dueño[i]
		var id_entidad: int = gestor.entidades.id[i]
		if not es_visible.call(id_entidad, jugador):
			continue
		var punto_m: Vector2 = Vector2(gestor.entidades.x[i], gestor.entidades.y[i]) / 100.0
		var transform_mundo := Transform3D(Basis(), mapa_a_mundo.call(punto_m.x, punto_m.y))

		var clave: String = _clave(tipo_id, jugador)
		if not transforms_por_clave.has(clave):
			transforms_por_clave[clave] = []
		transforms_por_clave[clave].append(transform_mundo)

		if seleccion_set.has(id_entidad):
			var clave_anillo: String = _clave("__anillo__", jugador)
			if not transforms_por_clave.has(clave_anillo):
				transforms_por_clave[clave_anillo] = []
			transforms_por_clave[clave_anillo].append(transform_mundo.translated(Vector3(0, 0.05, 0)))

	for clave in transforms_por_clave:
		var partes: PackedStringArray = clave.split("|")
		var tipo_id: String = partes[0]
		var jugador: int = int(partes[1])
		var color_equipo: Color = colores_por_jugador.get(jugador, Color.WHITE)
		var instancia: MultiMeshInstance3D
		if tipo_id == "__anillo__":
			instancia = _obtener_pool(clave, _malla_anillo, _material_de_anillo(jugador, color_equipo))
		else:
			instancia = _obtener_pool(clave, _malla_de_unidad(tipo_id, jugador, color_equipo), _material)
		var transforms: Array = transforms_por_clave[clave]
		instancia.multimesh.instance_count = transforms.size()
		for indice in range(transforms.size()):
			instancia.multimesh.set_instance_transform(indice, transforms[indice])

	for clave in _pools:
		if not transforms_por_clave.has(clave):
			_pools[clave].multimesh.instance_count = 0
