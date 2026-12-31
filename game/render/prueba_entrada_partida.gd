## Prueba de humo headless de escena_partida.gd (tarea 17 del M2, segundo
## paso): sin mouse real, llama directo a _encolar_comando (lo mismo que
## hace un click derecho) y confirma que el comando se aplica recien 3
## ticks despues (docs/ESPECIFICACION_SIM.md "Input delay de 3 ticks") y
## que la unidad efectivamente se mueve. No es parte de tools/run_tests.sh
## (ese corre solo game/tests/, la simulacion pura): esto ejercita la capa
## de render/entrada, que si usa nodos y tiempo real de Godot.
##   godot --headless --path game --script res://render/prueba_entrada_partida.gd
extends SceneTree

func _initialize() -> void:
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	get_root().add_child(escena)
	await process_frame
	await process_frame
	# De aca en mas, los ticks los maneja esta prueba a mano: nada de
	# process_frame, para que el _process() de la escena no avance ticks
	# por su cuenta al mismo tiempo.
	escena.set_process(false)

	var id_aldeano: int = -1
	for i in range(escena.gestor.entidades.cantidad()):
		if escena.gestor.entidades.dueño[i] == 0 and escena.gestor.entidades.tipo[i] == escena.CODIGO_ALDEANO:
			id_aldeano = escena.gestor.entidades.id[i]
			break
	if id_aldeano == -1:
		print("FALLO: no se encontro un aldeano del jugador 0")
		quit(1)
		return

	var i_aldeano: int = escena.gestor.entidades.indice_de(id_aldeano)
	var x_inicial: int = escena.gestor.entidades.x[i_aldeano]
	var y_inicial: int = escena.gestor.entidades.y[i_aldeano]
	var tick_de_la_orden: int = escena.gestor.tick

	escena._encolar_comando(0, {"type": Comandos.MOVE, "units": [id_aldeano], "x": x_inicial + 5000, "y": y_inicial})

	var fallos: int = 0

	# A menos de 3 ticks, el comando todavia no se aplico.
	for _t in range(2):
		escena.gestor.avanzar_tick(escena._comandos_por_tick_futuro.get(escena.gestor.tick + 1, []))
	if escena.gestor.tick != tick_de_la_orden + 2:
		print("FALLO: tick inesperado antes del retraso: %d" % escena.gestor.tick)
		fallos += 1
	if escena.gestor.entidades.destino_x[i_aldeano] != x_inicial:
		print("FALLO: el aldeano no deberia tener destino nuevo todavia (retraso de entrada)")
		fallos += 1
	else:
		print("ok: el comando no se aplico antes del retraso de entrada")

	# Al tercer tick, se aplica y el aldeano empieza a moverse.
	escena.gestor.avanzar_tick(escena._comandos_por_tick_futuro.get(escena.gestor.tick + 1, []))
	if escena.gestor.entidades.destino_x[i_aldeano] != x_inicial + 5000:
		print("FALLO: el comando debia aplicarse en tick+3")
		fallos += 1
	else:
		print("ok: el comando se aplico en tick+3")

	for _t in range(5):
		escena.gestor.avanzar_tick([])
	if escena.gestor.entidades.x[i_aldeano] <= x_inicial:
		print("FALLO: el aldeano deberia haber avanzado hacia el destino")
		fallos += 1
	else:
		print("ok: el aldeano avanzo hacia el destino")

	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
