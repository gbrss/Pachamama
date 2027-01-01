## Prueba headless de la tarea 28 del M4 (audio): "cada orden importante
## tiene respuesta sonora". Corre con --headless (el driver de audio
## "Dummy" igual crea streams y reporta playing=true, no hace falta
## dispositivo de sonido real).
extends SceneTree

var _fallas: int = 0

func _initialize() -> void:
	var escena: Node3D = preload("res://render/escena_partida.tscn").instantiate()
	get_root().add_child(escena)
	await process_frame

	_esperar("la musica arranca sola", escena._gestor_audio._reproductor_musica.playing)
	_esperar("el ambiente arranca solo", escena._gestor_audio._reproductor_ambiente.playing)

	for tipo in [Comandos.MOVE, Comandos.ATTACK_TARGET, Comandos.BUILD, Comandos.STOP, Comandos.CAST_POWER]:
		for reproductor in escena._gestor_audio._reproductores_sfx:
			reproductor.stop()
		escena._gestor_audio.reproducir_confirmacion(tipo)
		var suena: bool = false
		for reproductor in escena._gestor_audio._reproductores_sfx:
			if reproductor.playing:
				suena = true
		_esperar("el comando %d suena" % tipo, suena)

	# Una orden real de principio a fin: encolar un MOVE desde _encolar_comando
	# (el camino que usa el mouse/touch de verdad) tambien debe sonar.
	for reproductor in escena._gestor_audio._reproductores_sfx:
		reproductor.stop()
	escena._encolar_comando(0, {"type": Comandos.MOVE, "units": [], "x": 0, "y": 0})
	var suena_por_encolar_comando: bool = false
	for reproductor in escena._gestor_audio._reproductores_sfx:
		if reproductor.playing:
			suena_por_encolar_comando = true
	_esperar("encolar_comando del jugador 0 dispara el sonido", suena_por_encolar_comando)

	# El rival (jugador 1) no deberia disparar sonido: no es el jugador humano.
	for reproductor in escena._gestor_audio._reproductores_sfx:
		reproductor.stop()
	escena._encolar_comando(1, {"type": Comandos.MOVE, "units": [], "x": 0, "y": 0})
	var suena_por_rival: bool = false
	for reproductor in escena._gestor_audio._reproductores_sfx:
		if reproductor.playing:
			suena_por_rival = true
	_esperar("las ordenes del rival (jugador 1) no suenan", not suena_por_rival)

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
