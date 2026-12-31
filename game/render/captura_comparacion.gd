## Renderiza cada camara guardada de escena_comparacion.tscn a 1920 por
## 1080 y guarda las capturas en build/capturas/ (docs/
## PROMPTS_VISUALES_CLAUDE_CODE.md). Necesita render real (GPU), asi que
## se corre sin --headless: ver tools/capturar_comparacion.sh.
extends SceneTree

const CAMARAS: Array[String] = ["CamaraBase", "CamaraCombate", "CamaraMovil"]

func _initialize() -> void:
	get_root().size = Vector2i(1920, 1080)
	var escena: PackedScene = load("res://render/escena_comparacion.tscn")
	var instancia: Node = escena.instantiate()
	get_root().add_child(instancia)

	# Deja correr unos frames para que la escena, la luz y las sombras
	# terminen de prepararse antes de capturar.
	for _i in range(10):
		await process_frame

	var carpeta_capturas: String = ProjectSettings.globalize_path("res://").path_join("../build/capturas").simplify_path()
	DirAccess.make_dir_recursive_absolute(carpeta_capturas)

	for nombre_camara in CAMARAS:
		var camara: Camera3D = instancia.get_node(nombre_camara)
		camara.current = true
		for _i in range(3):
			await process_frame
		var imagen: Image = get_root().get_texture().get_image()
		var ruta: String = carpeta_capturas.path_join("%s.png" % nombre_camara)
		imagen.save_png(ruta)
		print("Captura guardada: %s" % ruta)

	print("draw_calls=%d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit(0)
