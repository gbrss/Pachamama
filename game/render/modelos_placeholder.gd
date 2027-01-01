## Modelos placeholder procedurales (tarea 16 del M2, docs/DIRECCION_ARTE.md
## "Mientras no existan los modelos finales, Claude construye versiones
## procedurales con primitivas y materiales de la paleta que respeten
## silueta, escala y color de equipo"). Cada modelo final reemplaza a su
## placeholder sin tocar la simulacion: estas funciones no leen ni escriben
## game/sim/, solo arman Node3D a partir del color de equipo.
class_name ModelosPlaceholder
extends RefCounted

const VERDE_OSCURO := Color(0x2F / 255.0, 0x6B / 255.0, 0x3A / 255.0)
const OCRE := Color(0xC9 / 255.0, 0x8B / 255.0, 0x4B / 255.0)
const TERRACOTA := Color(0xB8 / 255.0, 0x5C / 255.0, 0x38 / 255.0)
const PIEDRA := Color(0x8A / 255.0, 0x7F / 255.0, 0x72 / 255.0)
const PAJA := Color(0xD9 / 255.0, 0xA8 / 255.0, 0x5C / 255.0)
const MADERA_OSCURA := Color(0.3, 0.2, 0.12)
const TURQUESA := Color(0x19 / 255.0, 0xB8 / 255.0, 0xC4 / 255.0)
const DORADO_INTI := Color(0xF2 / 255.0, 0xB3 / 255.0, 0x3D / 255.0)

static func _material(color: Color, rugosidad: float = 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rugosidad
	material.metallic = 0.0
	return material

static func _malla(nodo: Node3D, nombre: String, mesh: Mesh, color: Color, posicion: Vector3, rotacion_y_grados: float = 0.0) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.name = nombre
	instancia.mesh = mesh
	instancia.material_override = _material(color)
	instancia.position = posicion
	instancia.rotation_degrees.y = rotacion_y_grados
	nodo.add_child(instancia)
	return instancia

## Anillo de seleccion luminoso del color del jugador (docs/
## DIRECCION_ARTE.md "Efectos").
static func _anillo_de_seleccion(nodo: Node3D, radio_cm: int, color_equipo: Color) -> void:
	var malla := TorusMesh.new()
	malla.inner_radius = radio_cm / 100.0
	malla.outer_radius = radio_cm / 100.0 + 0.08
	var anillo := _malla(nodo, "AnilloDeSeleccion", malla, color_equipo, Vector3(0, 0.05, 0))
	var material: StandardMaterial3D = anillo.material_override
	material.emission_enabled = true
	material.emission = color_equipo
	material.emission_energy_multiplier = 1.5

## --- Unidades -------------------------------------------------------

## Humanoide generico: cuerpo con poncho de color de equipo (cerca del 40%
## de superficie visible, docs/DIRECCION_ARTE.md), cabeza grande (proporcion
## 1:5 cabezas).
static func crear_unidad(tipo_id: String, color_equipo: Color, radio_cm: int = 35, con_seleccion: bool = true) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Unidad" + tipo_id.capitalize()
	match tipo_id:
		"aldeano", "chasqui":
			_cuerpo_humanoide(raiz, 1.9, color_equipo, tipo_id == "chasqui")
		"lancero":
			_cuerpo_humanoide(raiz, 2.0, color_equipo, false)
			_agregar_lanza_y_escudo(raiz, color_equipo)
		"hondero":
			_cuerpo_humanoide(raiz, 2.0, color_equipo, false)
			_agregar_huaraca(raiz, color_equipo)
		"boleador":
			_cuerpo_humanoide(raiz, 2.0, color_equipo, true)
			_agregar_boleadoras(raiz, color_equipo)
		"champi":
			_cuerpo_humanoide(raiz, 2.3, color_equipo, false, 1.35)
			_agregar_maza_y_escudo(raiz, color_equipo)
		"paqo":
			_cuerpo_humanoide(raiz, 2.1, color_equipo, false)
			_agregar_manto_y_tocado(raiz, color_equipo)
		"amaru":
			_crear_amaru(raiz, color_equipo)
		_:
			_cuerpo_humanoide(raiz, 1.9, color_equipo, false)
	if con_seleccion:
		_anillo_de_seleccion(raiz, radio_cm, color_equipo)
	return raiz

## Funde las partes de crear_unidad() en una sola malla con el color de
## cada parte horneado por vertice (tarea 27 del M4: "MultiMesh... y
## presupuesto de draw calls"). 200 unidades con 2 a 5 MeshInstance3D cada
## una pasan de largo el presupuesto de 100 draw calls; una unidad
## fusionada es un solo surface, y units_batch.gd (game/render/) agrupa
## muchas unidades iguales (mismo tipo y equipo) en un solo
## MultiMeshInstance3D. El resultado se ve identico a crear_unidad(): es
## literalmente la misma geometria, solo horneada a un Mesh en vez de
## quedar como nodos.
static func crear_malla_fusionada(tipo_id: String, color_equipo: Color) -> ArrayMesh:
	var temporal: Node3D = crear_unidad(tipo_id, color_equipo, 35, false)
	var hoja := SurfaceTool.new()
	hoja.begin(Mesh.PRIMITIVE_TRIANGLES)
	_fusionar_nodo(temporal, Transform3D.IDENTITY, hoja)
	temporal.free()
	return hoja.commit()

static func _fusionar_nodo(nodo: Node3D, transform_acumulado: Transform3D, hoja: SurfaceTool) -> void:
	var transform_local: Transform3D = transform_acumulado * nodo.transform
	if nodo is MeshInstance3D and nodo.mesh != null:
		var color: Color = Color.WHITE
		if nodo.material_override is StandardMaterial3D:
			color = nodo.material_override.albedo_color
		var malla: Mesh = nodo.mesh
		for superficie in range(malla.get_surface_count()):
			var datos: Array = malla.surface_get_arrays(superficie)
			var vertices: PackedVector3Array = datos[Mesh.ARRAY_VERTEX]
			var normales: PackedVector3Array = datos[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = datos[Mesh.ARRAY_INDEX]
			for indice in indices:
				hoja.set_color(color)
				hoja.set_normal(transform_local.basis * normales[indice])
				hoja.add_vertex(transform_local * vertices[indice])
	for hijo in nodo.get_children():
		if hijo is Node3D:
			_fusionar_nodo(hijo, transform_local, hoja)

static func _cuerpo_humanoide(raiz: Node3D, alto_m: float, color_equipo: Color, delgado: bool, ancho_extra: float = 1.0) -> void:
	var alto_cabeza: float = alto_m / 5.0
	var alto_cuerpo: float = alto_m - alto_cabeza
	var radio_cuerpo: float = (0.22 if delgado else 0.3) * ancho_extra

	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = radio_cuerpo
	cuerpo.height = alto_cuerpo
	_malla(raiz, "Cuerpo", cuerpo, color_equipo, Vector3(0, alto_cuerpo / 2.0, 0))

	var cabeza := SphereMesh.new()
	cabeza.radius = alto_cabeza / 2.0
	cabeza.height = alto_cabeza
	_malla(raiz, "Cabeza", cabeza, Color(0.75, 0.6, 0.48), Vector3(0, alto_cuerpo + alto_cabeza / 2.0, 0))

static func _agregar_lanza_y_escudo(raiz: Node3D, color_equipo: Color) -> void:
	var lanza := CylinderMesh.new()
	lanza.top_radius = 0.02
	lanza.bottom_radius = 0.03
	lanza.height = 2.2
	var nodo_lanza := _malla(raiz, "Lanza", lanza, MADERA_OSCURA, Vector3(0.35, 1.3, 0.1))
	nodo_lanza.rotation_degrees.z = 15
	var escudo := CylinderMesh.new()
	escudo.top_radius = 0.32
	escudo.bottom_radius = 0.32
	escudo.height = 0.06
	var nodo_escudo := _malla(raiz, "Escudo", escudo, color_equipo, Vector3(-0.3, 1.1, 0.2))
	nodo_escudo.rotation_degrees.x = 90

static func _agregar_huaraca(raiz: Node3D, _color_equipo: Color) -> void:
	var bolsa := BoxMesh.new()
	bolsa.size = Vector3(0.25, 0.3, 0.15)
	_malla(raiz, "BolsaDePiedras", bolsa, OCRE, Vector3(-0.3, 0.9, 0))
	var honda := CylinderMesh.new()
	honda.top_radius = 0.015
	honda.bottom_radius = 0.015
	honda.height = 0.9
	var nodo_honda := _malla(raiz, "Huaraca", honda, MADERA_OSCURA, Vector3(0.35, 1.4, 0))
	nodo_honda.rotation_degrees.x = 90

static func _agregar_boleadoras(raiz: Node3D, color_equipo: Color) -> void:
	for i in range(2):
		var bola := SphereMesh.new()
		bola.radius = 0.08
		bola.height = 0.16
		_malla(raiz, "Boleadora%d" % i, bola, color_equipo.darkened(0.2), Vector3(0.3, 1.0 + i * 0.25, 0.15))

static func _agregar_maza_y_escudo(raiz: Node3D, color_equipo: Color) -> void:
	var mango := CylinderMesh.new()
	mango.top_radius = 0.04
	mango.bottom_radius = 0.04
	mango.height = 1.1
	var nodo_mango := _malla(raiz, "MangoDeMaza", mango, MADERA_OSCURA, Vector3(0.4, 1.3, 0.1))
	nodo_mango.rotation_degrees.z = 20
	var cabeza_maza := SphereMesh.new()
	cabeza_maza.radius = 0.22
	cabeza_maza.height = 0.44
	cabeza_maza.radial_segments = 6
	_malla(raiz, "CabezaDeMaza", cabeza_maza, PIEDRA, Vector3(0.55, 1.85, 0.2))
	var escudo := CylinderMesh.new()
	escudo.top_radius = 0.4
	escudo.bottom_radius = 0.4
	escudo.height = 0.08
	var nodo_escudo := _malla(raiz, "Escudo", escudo, color_equipo, Vector3(-0.35, 1.1, 0.2))
	nodo_escudo.rotation_degrees.x = 90

static func _agregar_manto_y_tocado(raiz: Node3D, color_equipo: Color) -> void:
	var manto := CylinderMesh.new()
	manto.top_radius = 0.1
	manto.bottom_radius = 0.42
	manto.height = 1.5
	_malla(raiz, "Manto", manto, Color(0.95, 0.93, 0.85), Vector3(0, 0.75, 0))
	var franja := TorusMesh.new()
	franja.inner_radius = 0.3
	franja.outer_radius = 0.34
	_malla(raiz, "FranjaDelManto", franja, color_equipo, Vector3(0, 1.0, 0))
	var tocado := CylinderMesh.new()
	tocado.top_radius = 0.02
	tocado.bottom_radius = 0.12
	tocado.height = 0.5
	_malla(raiz, "Tocado", tocado, DORADO_INTI, Vector3(0, 2.0, 0))

static func _crear_amaru(raiz: Node3D, color_equipo: Color) -> void:
	# Serpiente andina del agua, sin patas: segmentos de cuerpo que se
	# afinan hacia la cola, cresta y aletas (docs/DIRECCION_ARTE.md:
	# "mas serpiente que dragon").
	var segmentos: int = 6
	var largo_total: float = 9.0
	for i in range(segmentos):
		var t: float = float(i) / float(segmentos - 1)
		var segmento := CapsuleMesh.new()
		segmento.radius = lerp(0.6, 0.15, t)
		segmento.height = largo_total / segmentos + segmento.radius
		var nodo := _malla(raiz, "Segmento%d" % i, segmento, TURQUESA.lerp(color_equipo, 0.25), Vector3(0, 1.0, -largo_total / 2.0 + t * largo_total))
		nodo.rotation_degrees.x = 90
	var cresta := BoxMesh.new()
	cresta.size = Vector3(0.05, 0.3, 2.0)
	_malla(raiz, "Cresta", cresta, DORADO_INTI, Vector3(0, 1.5, -1.5))
	for lado in [-1, 1]:
		var aleta := BoxMesh.new()
		aleta.size = Vector3(0.6, 0.35, 0.05)
		_malla(raiz, "Aleta%d" % lado, aleta, TURQUESA, Vector3(lado * 0.6, 1.0, 2.0))

## --- Edificios -------------------------------------------------------

## Lenguaje comun: base de piedra, muros de adobe, techo de paja con
## estandartes de color de equipo (docs/DIRECCION_ARTE.md). Las medidas
## salen de la tabla de escala visual del mismo documento.
static func crear_edificio(tipo_id: String, color_equipo: Color) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Edificio" + tipo_id.capitalize()
	match tipo_id:
		"centro_ayllu":
			_crear_centro_ayllu(raiz, color_equipo)
		"wasi":
			_crear_wasi(raiz, color_equipo)
		"colca":
			_crear_colca(raiz, color_equipo)
		"anden":
			_crear_anden(raiz)
		"huaca":
			_crear_huaca(raiz, color_equipo, false)
		"huaca_neutral":
			_crear_huaca(raiz, Color(0.6, 0.6, 0.6), true)
		"cuartel":
			_crear_cuartel(raiz, color_equipo)
		"atalaya":
			_crear_atalaya(raiz, color_equipo)
	return raiz

static func _base_de_piedra(raiz: Node3D, ancho: float, profundidad: float, alto: float = 0.4) -> void:
	var base := BoxMesh.new()
	base.size = Vector3(ancho, alto, profundidad)
	_malla(raiz, "BaseDePiedra", base, PIEDRA, Vector3(0, alto / 2.0, 0))

static func _techo_de_paja(raiz: Node3D, ancho: float, profundidad: float, alto: float, posicion_y: float) -> void:
	var techo := BoxMesh.new()
	techo.size = Vector3(ancho * 1.1, alto, profundidad * 1.1)
	_malla(raiz, "TechoDePaja", techo, PAJA, Vector3(0, posicion_y, 0))

static func _estandarte(raiz: Node3D, nombre: String, posicion: Vector3, color_equipo: Color, alto: float = 1.8) -> void:
	var mastil := CylinderMesh.new()
	mastil.top_radius = 0.03
	mastil.bottom_radius = 0.04
	mastil.height = alto
	_malla(raiz, nombre + "Mastil", mastil, MADERA_OSCURA, posicion + Vector3(0, alto / 2.0, 0))
	var tela := BoxMesh.new()
	tela.size = Vector3(0.5, 0.8, 0.03)
	_malla(raiz, nombre + "Tela", tela, color_equipo, posicion + Vector3(0.28, alto * 0.75, 0))

static func _crear_centro_ayllu(raiz: Node3D, color_equipo: Color) -> void:
	_base_de_piedra(raiz, 12.0, 10.0, 0.6)
	var muros := BoxMesh.new()
	muros.size = Vector3(10.0, 4.0, 8.0)
	_malla(raiz, "Muros", muros, TERRACOTA, Vector3(0, 0.6 + 2.0, 0))
	_techo_de_paja(raiz, 10.0, 8.0, 1.6, 0.6 + 4.0 + 0.8)
	# Escalinata frontal.
	var escalinata := BoxMesh.new()
	escalinata.size = Vector3(4.0, 0.3, 2.0)
	_malla(raiz, "Escalinata", escalinata, PIEDRA, Vector3(0, 0.15, 5.5))
	_estandarte(raiz, "EstandarteIzquierdo", Vector3(-4.0, 0.6, 3.5), color_equipo, 3.2)
	_estandarte(raiz, "EstandarteDerecho", Vector3(4.0, 0.6, 3.5), color_equipo, 3.2)

static func _crear_wasi(raiz: Node3D, color_equipo: Color) -> void:
	_base_de_piedra(raiz, 6.0, 5.0, 0.3)
	var muros := BoxMesh.new()
	muros.size = Vector3(5.2, 2.2, 4.2)
	_malla(raiz, "Muros", muros, TERRACOTA, Vector3(0, 0.3 + 1.1, 0))
	_techo_de_paja(raiz, 5.2, 4.2, 1.2, 0.3 + 2.2 + 0.6)
	_estandarte(raiz, "Estandarte", Vector3(2.4, 0.3, 1.8), color_equipo, 2.2)

static func _crear_colca(raiz: Node3D, color_equipo: Color) -> void:
	var pilares_y: float = 1.2
	for x in [-2.0, 2.0]:
		for z in [-1.5, 1.5]:
			var pilar := CylinderMesh.new()
			pilar.top_radius = 0.2
			pilar.bottom_radius = 0.25
			pilar.height = pilares_y
			_malla(raiz, "Pilar", pilar, PIEDRA, Vector3(x, pilares_y / 2.0, z))
	var plataforma := BoxMesh.new()
	plataforma.size = Vector3(6.0, 0.4, 5.0)
	_malla(raiz, "Plataforma", plataforma, MADERA_OSCURA, Vector3(0, pilares_y + 0.2, 0))
	_techo_de_paja(raiz, 5.6, 4.6, 1.3, pilares_y + 0.4 + 0.65 + 1.2)
	var sacos := CylinderMesh.new()
	sacos.top_radius = 0.35
	sacos.bottom_radius = 0.4
	sacos.height = 0.9
	_malla(raiz, "Sacos", sacos, OCRE, Vector3(-1.5, pilares_y + 0.4 + 0.45, 1.2))
	_estandarte(raiz, "Estandarte", Vector3(2.8, 0.0, 0.0), color_equipo, 2.2)

static func _crear_anden(raiz: Node3D) -> void:
	for anillo in range(3):
		var terraza := CylinderMesh.new()
		var radio: float = 1.5 + anillo * 1.4
		terraza.top_radius = radio
		terraza.bottom_radius = radio + 0.3
		terraza.height = 0.35 + anillo * 0.3
		_malla(raiz, "Terraza%d" % anillo, terraza, PIEDRA, Vector3(0, (0.35 + anillo * 0.3) / 2.0, 0))
		var cultivo := CylinderMesh.new()
		cultivo.top_radius = radio - 0.3
		cultivo.bottom_radius = radio - 0.3
		cultivo.height = 0.05
		_malla(raiz, "Cultivo%d" % anillo, cultivo, VERDE_OSCURO, Vector3(0, 0.35 + anillo * 0.3 + 0.03, 0))

static func _crear_huaca(raiz: Node3D, color_equipo: Color, neutral: bool) -> void:
	var radio: float = 5.0 if neutral else 4.0
	var plataforma := CylinderMesh.new()
	plataforma.top_radius = radio
	plataforma.bottom_radius = radio + 0.5
	plataforma.height = 0.5
	_malla(raiz, "Plataforma", plataforma, PIEDRA, Vector3(0, 0.25, 0))

	var cantidad_piedras: int = 8
	for i in range(cantidad_piedras):
		var angulo: float = (float(i) / float(cantidad_piedras)) * TAU
		var piedra := BoxMesh.new()
		piedra.size = Vector3(0.6, 1.4, 0.6)
		var nodo := _malla(raiz, "PiedraTallada%d" % i, piedra, PIEDRA, Vector3(cos(angulo) * (radio - 0.8), 0.7, sin(angulo) * (radio - 0.8)))
		nodo.rotation_degrees.y = rad_to_deg(angulo)

	var altar := CylinderMesh.new()
	altar.top_radius = 0.8
	altar.bottom_radius = 0.9
	altar.height = 0.6
	_malla(raiz, "Altar", altar, PIEDRA, Vector3(0, 0.8, 0))
	var ofrendas := BoxMesh.new()
	ofrendas.size = Vector3(0.9, 0.2, 0.9)
	_malla(raiz, "Ofrendas", ofrendas, color_equipo if not neutral else DORADO_INTI, Vector3(0, 1.2, 0))

	if not neutral:
		_estandarte(raiz, "Estandarte", Vector3(radio - 1.0, 0.5, radio - 1.0), color_equipo, 2.6)

static func _crear_cuartel(raiz: Node3D, color_equipo: Color) -> void:
	_base_de_piedra(raiz, 9.0, 7.0, 0.4)
	var muros := BoxMesh.new()
	muros.size = Vector3(7.5, 2.6, 6.0)
	_malla(raiz, "Muros", muros, TERRACOTA, Vector3(0, 0.4 + 1.3, 0))
	_techo_de_paja(raiz, 7.5, 6.0, 1.4, 0.4 + 2.6 + 0.7)
	# Lanzas y escudos apoyados en el patio.
	for i in range(3):
		var lanza := CylinderMesh.new()
		lanza.top_radius = 0.02
		lanza.bottom_radius = 0.03
		lanza.height = 2.0
		var nodo := _malla(raiz, "Lanza%d" % i, lanza, MADERA_OSCURA, Vector3(2.0 + i * 0.4, 1.0, -3.0))
		nodo.rotation_degrees.z = 12
	_estandarte(raiz, "EstandarteMilitar", Vector3(-3.2, 0.4, 2.8), color_equipo, 2.8)

static func _crear_atalaya(raiz: Node3D, color_equipo: Color) -> void:
	_base_de_piedra(raiz, 4.0, 4.0, 0.3)
	var torre := CylinderMesh.new()
	torre.top_radius = 1.4
	torre.bottom_radius = 1.7
	torre.height = 7.0
	_malla(raiz, "Torre", torre, PIEDRA, Vector3(0, 0.3 + 3.5, 0))
	_techo_de_paja(raiz, 3.2, 3.2, 1.0, 0.3 + 7.0 + 0.5)
	_estandarte(raiz, "Estandarte", Vector3(1.6, 7.0, 0), color_equipo, 2.0)

## --- Props decorativos -----------------------------------------------

static func crear_cerca(largo_m: float = 2.0) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Cerca"
	for i in range(2):
		var poste := CylinderMesh.new()
		poste.top_radius = 0.04
		poste.bottom_radius = 0.05
		poste.height = 0.8
		_malla(raiz, "Poste%d" % i, poste, MADERA_OSCURA, Vector3(-largo_m / 2.0 + i * largo_m, 0.4, 0))
	var travesaño := BoxMesh.new()
	travesaño.size = Vector3(largo_m, 0.08, 0.06)
	_malla(raiz, "Travesaño", travesaño, MADERA_OSCURA, Vector3(0, 0.55, 0))
	return raiz

static func crear_canasto() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Canasto"
	var canasto := CylinderMesh.new()
	canasto.top_radius = 0.3
	canasto.bottom_radius = 0.22
	canasto.height = 0.4
	_malla(raiz, "Cuerpo", canasto, OCRE, Vector3(0, 0.2, 0))
	return raiz

static func crear_llama() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Llama"
	var cuerpo := CapsuleMesh.new()
	cuerpo.radius = 0.28
	cuerpo.height = 1.1
	var nodo_cuerpo := _malla(raiz, "Cuerpo", cuerpo, Color(0.88, 0.82, 0.68), Vector3(0, 0.9, 0))
	nodo_cuerpo.rotation_degrees.x = 90
	var cuello := CapsuleMesh.new()
	cuello.radius = 0.14
	cuello.height = 0.9
	_malla(raiz, "Cuello", cuello, Color(0.88, 0.82, 0.68), Vector3(0, 1.3, 0.3))
	var cabeza := SphereMesh.new()
	cabeza.radius = 0.16
	cabeza.height = 0.32
	_malla(raiz, "Cabeza", cabeza, Color(0.88, 0.82, 0.68), Vector3(0, 1.75, 0.45))
	return raiz
