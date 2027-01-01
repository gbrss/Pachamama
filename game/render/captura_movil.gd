## Captura de comparacion de la tarea 26 del M4 (docs/DIRECCION_ARTE.md
## "Celular, horizontal"): arranca escena_partida.gd en modo movil forzado
## y guarda una captura a resolucion de telefono horizontal, con FPS y
## draw calls como pide CLAUDE.md para toda tarea de render o interfaz.
## Necesita render real (GPU), asi que no corre con --headless.
##   godot --path game --resolution 1600x720 --script res://render/captura_movil.gd
extends SceneTree

const SEGUNDOS_DE_MEDICION: float = 3.0

func _initialize() -> void:
	get_root().size = Vector2i(1600, 720)
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	escena.forzar_movil_para_prueba = true
	get_root().add_child(escena)
	for _i in range(20):
		await process_frame

	# Abre el menu radial con un aldeano seleccionado para que la captura
	# de comparacion lo muestre (docs/DIRECCION_ARTE.md "Menu radial de
	# construccion al centro inferior").
	for i in range(escena.gestor.entidades.cantidad()):
		if escena.gestor.entidades.dueño[i] == 0 and escena.gestor.entidades.tipo[i] == escena.CODIGO_ALDEANO:
			escena._seleccion = [escena.gestor.entidades.id[i]]
			break
	escena._al_presionar_boton_construir()
	for _i in range(5):
		await process_frame

	var carpeta_capturas: String = ProjectSettings.globalize_path("res://").path_join("../build/capturas").simplify_path()
	DirAccess.make_dir_recursive_absolute(carpeta_capturas)
	var imagen: Image = get_root().get_texture().get_image()
	var ruta: String = carpeta_capturas.path_join("EscenaMovil.png")
	imagen.save_png(ruta)
	print("Captura guardada: %s" % ruta)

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
	quit(0)
