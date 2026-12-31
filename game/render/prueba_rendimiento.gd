## Prueba de rendimiento de la tarea 15 del M2: carga la escena de
## comparacion, agrega 200 unidades placeholder (capsulas de color de
## equipo, sin silueta final: eso llega con la tarea 16) repartidas por
## el mapa, deja correr varios segundos reales y reporta el promedio de
## FPS y de draw calls. Aceptacion de docs/BACKLOG_MVP.md: 30 fps con 200
## unidades. Necesita render real: ver tools/capturar_comparacion.sh.
extends SceneTree

const CANTIDAD_UNIDADES: int = 200
const SEGUNDOS_DE_MEDICION: float = 3.0

func _initialize() -> void:
	get_root().size = Vector2i(1920, 1080)
	var escena: PackedScene = load("res://render/escena_comparacion.tscn")
	var instancia: Node = escena.instantiate()
	get_root().add_child(instancia)
	await process_frame # deja que _ready() de la escena cree las camaras
	instancia.get_node("CamaraBase").current = true

	_agregar_unidades_placeholder(instancia)

	# Deja que la escena se estabilice antes de medir.
	for _i in range(20):
		await process_frame

	var suma_fps: float = 0.0
	var maximo_draw_calls: int = 0
	var muestras: int = 0
	var tiempo_transcurrido: float = 0.0
	while tiempo_transcurrido < SEGUNDOS_DE_MEDICION:
		await process_frame
		var delta: float = get_root().get_process_delta_time()
		tiempo_transcurrido += delta
		suma_fps += Engine.get_frames_per_second()
		maximo_draw_calls = max(maximo_draw_calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		muestras += 1

	var promedio_fps: float = suma_fps / max(1, muestras)
	print("muestras=%d fps_promedio=%.1f draw_calls_maximo=%d" % [muestras, promedio_fps, maximo_draw_calls])
	quit(0)

func _agregar_unidades_placeholder(raiz: Node) -> void:
	var malla := CapsuleMesh.new()
	malla.radius = 0.35
	malla.height = 1.9

	var material_azul := StandardMaterial3D.new()
	material_azul.albedo_color = Color(0x1E / 255.0, 0x6F / 255.0, 0xD9 / 255.0)
	var material_rojo := StandardMaterial3D.new()
	material_rojo.albedo_color = Color(0xC9 / 255.0, 0x3A / 255.0, 0x32 / 255.0)

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(CANTIDAD_UNIDADES):
		var instancia_unidad := MeshInstance3D.new()
		instancia_unidad.name = "UnidadPlaceholder%d" % i
		instancia_unidad.mesh = malla
		instancia_unidad.material_override = material_azul if i % 2 == 0 else material_rojo
		var centro_m: Vector2 = Vector2(36, 36) if i % 2 == 0 else Vector2(156, 156)
		var x: float = centro_m.x + rng.randf_range(-20.0, 20.0)
		var y: float = centro_m.y + rng.randf_range(-20.0, 20.0)
		instancia_unidad.position = raiz.mapa_a_mundo(x, y, 0.95)
		raiz.add_child(instancia_unidad)
