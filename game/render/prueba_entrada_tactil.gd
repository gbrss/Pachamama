## Prueba de humo headless de los controles tactiles (tarea 26 del M4,
## docs/DIRECCION_ARTE.md "Celular, horizontal"). Sin dedo real: arma los
## mismos InputEventScreenTouch/Drag que manda el motor e inyecta eventos
## de boton para los grupos y el menu radial. Igual que
## prueba_entrada_partida.gd, no es parte de tools/run_tests.sh (esto
## ejercita la capa de render/entrada, no la simulacion pura).
##   godot --headless --path game --script res://render/prueba_entrada_tactil.gd
extends SceneTree

var fallos: int = 0

func _esperar(nombre: String, condicion: bool) -> void:
	if condicion:
		print("ok %s" % nombre)
	else:
		fallos += 1
		print("FALLO %s" % nombre)

func _tocar(escena: Node3D, indice: int, posicion: Vector2, presionado: bool) -> void:
	var evento := InputEventScreenTouch.new()
	evento.index = indice
	evento.position = posicion
	evento.pressed = presionado
	escena._unhandled_input(evento)

func _arrastrar(escena: Node3D, indice: int, posicion: Vector2, relativo: Vector2) -> void:
	var evento := InputEventScreenDrag.new()
	evento.index = indice
	evento.position = posicion
	evento.relative = relativo
	escena._unhandled_input(evento)

func _initialize() -> void:
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	escena.forzar_movil_para_prueba = true
	get_root().add_child(escena)
	await process_frame
	await process_frame
	escena.set_process(false)

	_esperar("arranca en modo movil", escena._es_movil())
	_esperar("el menu radial existe y arranca cerrado", escena._menu_radial != null and not escena._menu_radial.visible)
	_esperar("la barra de ayni existe", escena._barra_ayni != null)

	# Un aldeano propio, para seleccionar con un toque y despues mover con
	# otro (no hay clic derecho en una pantalla tactil: el segundo toque,
	# con algo ya seleccionado, es la orden).
	var id_aldeano: int = -1
	var i_aldeano: int = -1
	for i in range(escena.gestor.entidades.cantidad()):
		if escena.gestor.entidades.dueño[i] == 0 and escena.gestor.entidades.tipo[i] == escena.CODIGO_ALDEANO:
			id_aldeano = escena.gestor.entidades.id[i]
			i_aldeano = i
			break
	if id_aldeano == -1:
		print("FALLO: no se encontro un aldeano del jugador 0")
		quit(1)
		return
	var punto_aldeano_m: Vector2 = Vector2(escena.gestor.entidades.x[i_aldeano], escena.gestor.entidades.y[i_aldeano]) / 100.0
	var posicion_px: Vector2 = escena.camara.unproject_position(escena.mapa_a_mundo(punto_aldeano_m.x, punto_aldeano_m.y))

	# Toque corto sobre el aldeano: lo selecciona.
	_tocar(escena, 0, posicion_px, true)
	_tocar(escena, 0, posicion_px, false)
	_esperar("un toque corto sobre el aldeano lo selecciona", escena._seleccion == [id_aldeano])

	# Toque corto en otro punto del mapa, con el aldeano ya seleccionado:
	# es la orden de mover (no hay clic derecho en tactil).
	var x_inicial: int = escena.gestor.entidades.x[i_aldeano]
	var y_inicial: int = escena.gestor.entidades.y[i_aldeano]
	var destino_mundo: Vector3 = escena.mapa_a_mundo((x_inicial + 5000) / 100.0, y_inicial / 100.0)
	var destino_px: Vector2 = escena.camara.unproject_position(destino_mundo)
	var tick_de_la_orden: int = escena.gestor.tick
	_tocar(escena, 0, destino_px, true)
	_tocar(escena, 0, destino_px, false)
	var comandos_encolados: Array = escena._comandos_por_tick_futuro.get(tick_de_la_orden + escena.RETRASO_DE_ENTRADA_TICKS, [])
	var hay_orden_de_mover: bool = false
	for comando in comandos_encolados:
		if comando.get("type") == Comandos.MOVE and comando.get("units", []) == [id_aldeano]:
			hay_orden_de_mover = true
	_esperar("el segundo toque con seleccion encola una orden de mover", hay_orden_de_mover)

	# Grupos de control: asignar (mantener) y recordar (toque corto).
	escena._seleccion = [id_aldeano]
	escena._al_apretar_boton_de_grupo(1)
	escena._al_cumplirse_mantener_grupo(1) # simula que se cumplio el tiempo de mantener presionado.
	escena._grupo_con_el_dedo_encima = -1
	escena._seleccion = []
	_esperar("mantener el boton de grupo asigna la seleccion", escena._grupos_control[1] == [id_aldeano])
	escena._al_apretar_boton_de_grupo(1)
	escena._al_soltar_boton_de_grupo(1) # soltar antes de cumplirse el tiempo: recuerda el grupo.
	_esperar("soltar antes de tiempo recuerda el grupo y selecciona sus unidades", escena._seleccion == [id_aldeano])

	# Menu radial de construccion: abrir, elegir un edificio y construirlo
	# con un toque sobre el mapa.
	escena._al_presionar_boton_construir()
	_esperar("el boton construir abre el menu radial con un aldeano seleccionado", escena._menu_radial.visible)
	var codigo_wasi: int = -1
	for codigo in escena.gestor.datos_edificios_por_codigo:
		if escena.gestor.datos_edificios_por_codigo[codigo].get("id") == "wasi":
			codigo_wasi = codigo
	escena._al_elegir_construccion(codigo_wasi)
	_esperar("elegir un edificio cierra el menu y deja la construccion pendiente", not escena._menu_radial.visible and escena._construccion_pendiente == codigo_wasi)

	var punto_construccion_m: Vector2 = Vector2(x_inicial, y_inicial) / 100.0 + Vector2(20, 20)
	var punto_construccion_px: Vector2 = escena.camara.unproject_position(escena.mapa_a_mundo(punto_construccion_m.x, punto_construccion_m.y))
	var cantidad_edificios_antes: int = 0
	for i in range(escena.gestor.entidades.cantidad()):
		if escena.gestor.entidades.tipo[i] == codigo_wasi:
			cantidad_edificios_antes += 1
	_tocar(escena, 0, punto_construccion_px, true)
	_tocar(escena, 0, punto_construccion_px, false)
	for _t in range(escena.RETRASO_DE_ENTRADA_TICKS + 1):
		escena.gestor.avanzar_tick(escena._comandos_por_tick_futuro.get(escena.gestor.tick + 1, []))
	var cantidad_edificios_despues: int = 0
	for i in range(escena.gestor.entidades.cantidad()):
		if escena.gestor.entidades.tipo[i] == codigo_wasi:
			cantidad_edificios_despues += 1
	_esperar("tocar el mapa con una construccion pendiente funda el edificio", cantidad_edificios_despues == cantidad_edificios_antes + 1)
	_esperar("construir limpia la construccion pendiente", escena._construccion_pendiente == -1)

	# Paneo y zoom con dos dedos.
	var objetivo_antes: Vector2 = escena._objetivo_camara_m
	_tocar(escena, 0, Vector2(400, 400), true)
	_tocar(escena, 1, Vector2(500, 400), true)
	_arrastrar(escena, 0, Vector2(380, 400), Vector2(-20, 0))
	_esperar("arrastrar con dos dedos panea la camara", escena._objetivo_camara_m != objetivo_antes)

	var indice_zoom_antes: int = escena._indice_zoom
	_arrastrar(escena, 1, Vector2(560, 400), Vector2(60, 0)) # separa los dedos: acerca.
	_esperar("separar los dos dedos hace zoom", escena._indice_zoom != indice_zoom_antes or indice_zoom_antes == 0)
	_tocar(escena, 0, Vector2(380, 400), false)
	_tocar(escena, 1, Vector2(620, 400), false)

	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
