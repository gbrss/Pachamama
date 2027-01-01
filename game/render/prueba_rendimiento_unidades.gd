## Prueba de rendimiento de la tarea 27 del M4 (MultiMesh y presupuesto de
## draw calls): a diferencia de prueba_rendimiento.gd (tarea 15, capsulas
## de un solo color), esta agrega 200 unidades REALES via
## gestor.crear_unidad(), con los modelos placeholder completos de la
## tarea 16 (varias partes por unidad), para medir el costo real que
## LoteUnidades tiene que absorber con MultiMesh. Aceptacion de docs/
## BACKLOG_MVP.md: 30 fps con 200 unidades. Necesita render real: ver
## tools/capturar_comparacion.sh.
extends SceneTree

const CANTIDAD_UNIDADES: int = 200
const SEGUNDOS_DE_MEDICION: float = 3.0
const TIPOS_DE_UNIDAD: Array[int] = [1, 2, 3, 4, 5, 6, 7] # aldeano, chasqui, lancero, hondero, boleador, champi, paqo

func _initialize() -> void:
	get_root().size = Vector2i(1920, 1080)
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	get_root().add_child(escena)
	await process_frame
	escena.camara.current = true

	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in range(CANTIDAD_UNIDADES):
		var jugador: int = i % 2
		var centro_m: Vector2 = Vector2(36, 36) if jugador == 0 else Vector2(156, 156)
		var x_m: float = centro_m.x + rng.randf_range(-20.0, 20.0)
		var y_m: float = centro_m.y + rng.randf_range(-20.0, 20.0)
		var tipo: int = TIPOS_DE_UNIDAD[i % TIPOS_DE_UNIDAD.size()]
		escena.gestor.crear_unidad(tipo, jugador, int(clampf(x_m, 0.0, 192.0) * 100), int(clampf(y_m, 0.0, 192.0) * 100))

	for _i in range(20):
		await process_frame

	var suma_fps: float = 0.0
	var maximo_draw_calls: int = 0
	var muestras: int = 0
	var tiempo_transcurrido: float = 0.0
	while tiempo_transcurrido < SEGUNDOS_DE_MEDICION:
		await process_frame
		tiempo_transcurrido += get_root().get_process_delta_time()
		suma_fps += Engine.get_frames_per_second()
		maximo_draw_calls = max(maximo_draw_calls, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		muestras += 1

	print("muestras=%d fps_promedio=%.1f draw_calls_maximo=%d" % [muestras, suma_fps / max(1, muestras), maximo_draw_calls])

	var ruta_build: String = ProjectSettings.globalize_path("res://").path_join("../build/capturas").simplify_path()
	DirAccess.make_dir_recursive_absolute(ruta_build)
	var imagen: Image = get_root().get_texture().get_image()
	imagen.save_png(ruta_build.path_join("EscenaPartida200Unidades.png"))
	print("Captura guardada: %s" % ruta_build.path_join("EscenaPartida200Unidades.png"))
	quit(0)
