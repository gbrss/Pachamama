## Captura de pantalla de escena_partida.gd para revision visual rapida
## (no es parte de la aceptacion formal de la tarea 15/16, que ya cerraron
## con game/render/captura_comparacion.gd). Util para confirmar a ojo que
## la escena jugable arranca bien.
##   godot --path game --resolution 1920x1080 --script res://render/captura_partida.gd
extends SceneTree

func _initialize() -> void:
	get_root().size = Vector2i(1920, 1080)
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	get_root().add_child(escena)
	for _i in range(10):
		await process_frame

	var ruta_build: String = ProjectSettings.globalize_path("res://").path_join("../build/capturas").simplify_path()
	DirAccess.make_dir_recursive_absolute(ruta_build)
	var imagen: Image = get_root().get_texture().get_image()
	imagen.save_png(ruta_build.path_join("EscenaPartida.png"))
	print("Captura guardada: %s" % ruta_build.path_join("EscenaPartida.png"))
	quit(0)
