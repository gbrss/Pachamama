## El juego exportado arranca por run/main_scene: si queda vacia o apunta a
## algo que no es una partida, abre en negro o no abre.
extends SceneTree

func _initialize() -> void:
	var ruta: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if ruta == "" or not ResourceLoader.exists(ruta):
		printerr("FALLO: run/main_scene vacia o inexistente: '%s'" % ruta)
		quit(1)
		return
	var escena: Node = (load(ruta) as PackedScene).instantiate()
	root.add_child(escena)
	await process_frame
	var gestor: GestorPartida = escena.get("gestor")
	if gestor == null or gestor.entidades.cantidad() == 0:
		printerr("FALLO: la escena principal no crea una partida")
		quit(1)
		return
	print("OK: la escena principal abre una partida con %d entidades" % gestor.entidades.cantidad())
	quit(0)
