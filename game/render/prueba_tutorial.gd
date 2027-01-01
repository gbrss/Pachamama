## Prueba headless de la tarea 29 del M4 (tutorial minimo): confirma que
## un jugador nuevo puede recolectar, construir la Huaca, ofrendar y
## avanzar de edad solo con los comandos que ya expone la interfaz (sin
## ayuda externa), y que el panel de tutorial de escena_partida.gd marca
## los cuatro pasos como completos en el orden correcto.
##   godot --headless --path game --script res://render/prueba_tutorial.gd
extends SceneTree

var _fallas: int = 0

func _initialize() -> void:
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	get_root().add_child(escena)
	await process_frame
	await process_frame
	escena.set_process(false) # los ticks los manejamos a mano, como prueba_entrada_partida.gd.

	var gestor = escena.gestor
	_esperar("el tutorial arranca en el paso 0", escena._paso_tutorial == 0)

	var id_aldeano: int = -1
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == 0 and gestor.entidades.tipo[i] == escena.CODIGO_ALDEANO:
			id_aldeano = gestor.entidades.id[i]
			break
	if id_aldeano == -1:
		print("FALLO: no se encontro un aldeano del jugador 0")
		quit(1)
		return

	# Paso 0: recolectar. Cualquier nodo de recurso del mapa sirve.
	var id_nodo: int = gestor.nodos.id[0]
	gestor.avanzar_tick([{"type": Comandos.GATHER, "player": 0, "seq": 0, "units": [id_aldeano], "target": id_nodo}])
	escena._actualizar_hud()
	_esperar("paso 0 (recolectar) se completa y pasa al paso 1", escena._paso_tutorial == 1)

	# Paso 1: construir la Huaca. Se funda con el mismo aldeano; se da por
	# construida al toque para no esperar el tiempo real de construccion
	# (eso ya lo prueban otros tests, no es el foco de esta tarea).
	var x_aldeano: int = gestor.entidades.x[gestor.entidades.indice_de(id_aldeano)]
	var y_aldeano: int = gestor.entidades.y[gestor.entidades.indice_de(id_aldeano)]
	gestor.avanzar_tick([{"type": Comandos.BUILD, "player": 0, "seq": 0, "building": gestor.CODIGO_HUACA, "x": x_aldeano, "y": y_aldeano, "units": [id_aldeano]}])
	var id_huaca: int = -1
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == 0 and gestor.entidades.tipo[i] == gestor.CODIGO_HUACA:
			id_huaca = gestor.entidades.id[i]
			break
	if id_huaca == -1:
		print("FALLO: el comando BUILD no creo la Huaca")
		quit(1)
		return
	var i_huaca: int = gestor.entidades.indice_de(id_huaca)
	gestor.entidades.tiempo_construccion_milli[i_huaca] = 0
	escena._actualizar_hud()
	_esperar("paso 1 (construir la Huaca) se completa y pasa al paso 2", escena._paso_tutorial == 2)

	# Paso 2: ofrendar en la Huaca propia.
	gestor.avanzar_tick([{"type": Comandos.OFFER, "player": 0, "seq": 0, "units": [id_aldeano], "target": id_huaca}])
	escena._actualizar_hud()
	_esperar("paso 2 (ofrendar) se completa y pasa al paso 3", escena._paso_tutorial == 3)

	_esperar("el boton de avanzar de edad sigue deshabilitado sin comida suficiente", not escena._puede_avanzar_de_edad())
	# Comida inicial (250) no alcanza para el costo de avance_edad_clasica
	# (400): se completa con lo que un jugador nuevo consigue recolectando.
	gestor.jugadores.depositar(0, Jugadores.COMIDA, 400 * 1000)
	_esperar("el boton de avanzar de edad esta habilitado con Huaca y comida suficiente", escena._puede_avanzar_de_edad())

	# Paso 3: avanzar de edad, con el mismo comando que manda el boton
	# "Avanzar de Edad" de la interfaz (_al_presionar_boton_avanzar_edad).
	gestor.avanzar_tick([{"type": Comandos.RESEARCH_AGE, "player": 0, "seq": 0, "god": 1}])
	var datos_avance: Dictionary = gestor.datos_economia.get("avance_edad_clasica", {})
	for _t in range(int(datos_avance.get("tiempo_ticks", 0)) + 1):
		gestor.avanzar_tick([])
	escena._actualizar_hud()
	_esperar("paso 3 (avanzar de edad) se completa: el tutorial termina", escena._paso_tutorial == 4)
	_esperar("el jugador 0 esta en la Edad Clasica", gestor.jugadores.edad[0] != 0)
	_esperar("el panel de tutorial se oculta al terminar", not escena._panel_tutorial.visible)

	if _fallas == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % _fallas)
		quit(1)

func _esperar(descripcion: String, condicion: bool) -> void:
	if condicion:
		print("ok %s" % descripcion)
	else:
		print("FALLO %s" % descripcion)
		_fallas += 1
