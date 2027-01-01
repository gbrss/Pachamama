## Musica, ambiente y confirmaciones sonoras de orden (tarea 28 del M4).
## Aceptacion de docs/BACKLOG_MVP.md: "cada orden importante tiene
## respuesta sonora".
##
## No hay ningun archivo de audio en el proyecto (ni licencia para bajar
## uno de internet): todo el sonido es sintetizado por codigo en
## _generar_tono(), el mismo espiritu que los modelos placeholder
## procedurales de docs/DIRECCION_ARTE.md pero para audio. Son tonos
## simples (seno con ataque/caida), no musica real, pero cada orden
## importante (mover, atacar, construir, detener, poder) suena distinto y
## se puede escuchar o verificar con un test headless (AudioStreamPlayer
## sigue "sonando" unos milisegundos sin necesitar un dispositivo de
## audio real: Godot headless igual crea el stream).
##
## Render puro: no toca game/sim/ ni decide nada de la partida, solo
## reacciona a que comando se encolo.
class_name GestorAudio
extends Node

const FRECUENCIA_MUESTREO: int = 22050

var _cache_tonos: Dictionary = {} # clave:String -> AudioStreamWAV
var _reproductor_musica: AudioStreamPlayer
var _reproductor_ambiente: AudioStreamPlayer
var _reproductores_sfx: Array = []
const CANTIDAD_REPRODUCTORES_SFX: int = 4

func _init() -> void:
	for _i in range(CANTIDAD_REPRODUCTORES_SFX):
		var reproductor := AudioStreamPlayer.new()
		reproductor.bus = "Master"
		add_child(reproductor)
		_reproductores_sfx.append(reproductor)
	_reproductor_musica = AudioStreamPlayer.new()
	_reproductor_musica.volume_db = -14.0
	add_child(_reproductor_musica)
	_reproductor_ambiente = AudioStreamPlayer.new()
	_reproductor_ambiente.volume_db = -20.0
	add_child(_reproductor_ambiente)

## Una nota por tipo de orden: mover y atacar (clics breves y graves/agudos
## al estilo de ordenes de RTS clasicos), construir (un golpe de piedra,
## dos tonos cortos), detener (tono descendente), poder (el mas largo y
## "magico": tres notas ascendentes, es la unica accion sin cooldown real
## todavia, asi que conviene que se note bien cuando se dispara).
func reproducir_confirmacion(tipo_comando: int) -> void:
	var notas: Array = _notas_por_comando(tipo_comando)
	if notas.is_empty():
		return
	var reproductor: AudioStreamPlayer = _siguiente_reproductor_libre()
	reproductor.stream = _generar_secuencia(notas)
	reproductor.play()

func _notas_por_comando(tipo_comando: int) -> Array:
	match tipo_comando:
		Comandos.MOVE:
			return [[440.0, 0.05]]
		Comandos.ATTACK_MOVE, Comandos.ATTACK_TARGET:
			return [[220.0, 0.04], [180.0, 0.07]]
		Comandos.BUILD:
			return [[330.0, 0.05], [330.0, 0.05]]
		Comandos.STOP:
			return [[392.0, 0.06], [294.0, 0.08]]
		Comandos.CAST_POWER:
			return [[523.25, 0.08], [659.25, 0.08], [783.99, 0.14]]
		_:
			return []

func _siguiente_reproductor_libre() -> AudioStreamPlayer:
	for reproductor in _reproductores_sfx:
		if not reproductor.playing:
			return reproductor
	return _reproductores_sfx[0] # todos ocupados: corta el mas viejo, mejor que perder la confirmacion.

## Musica ambiental minima (tarea 28): un pad de dos notas graves en loop,
## de fondo, bien por debajo del volumen de las confirmaciones. Sin
## variacion por edad/evento todavia (fuera de alcance: eso es mezcla
## dinamica, no esta pedido por la aceptacion de esta tarea).
func iniciar_musica() -> void:
	if _reproductor_musica.playing:
		return
	_reproductor_musica.stream = _generar_pad([130.81, 196.0], 4.0)
	_reproductor_musica.play()

## Viento de fondo: ruido suave en loop, bien bajo. Sustituye a una pista
## de ambiente de campo real (no hay archivos de audio en el proyecto).
func iniciar_ambiente() -> void:
	if _reproductor_ambiente.playing:
		return
	_reproductor_ambiente.stream = _generar_ruido(3.0)
	_reproductor_ambiente.play()

func _generar_secuencia(notas: Array) -> AudioStreamWAV:
	var clave: String = "sfx:%s" % [notas]
	if _cache_tonos.has(clave):
		return _cache_tonos[clave]
	var muestras_totales: PackedByteArray = PackedByteArray()
	for nota in notas:
		var frecuencia: float = nota[0]
		var duracion_s: float = nota[1]
		muestras_totales.append_array(_muestras_tono(frecuencia, duracion_s))
	var stream := _empaquetar_wav(muestras_totales, false)
	_cache_tonos[clave] = stream
	return stream

func _generar_pad(frecuencias: Array, duracion_s: float) -> AudioStreamWAV:
	var cantidad: int = int(FRECUENCIA_MUESTREO * duracion_s)
	var muestras := PackedFloat32Array()
	muestras.resize(cantidad)
	for i in range(cantidad):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		var valor: float = 0.0
		for frecuencia in frecuencias:
			valor += sin(TAU * frecuencia * t)
		valor /= float(frecuencias.size())
		# Desvanece el principio y el final para que el loop no chasquee.
		var envolvente: float = minf(1.0, minf(t / 0.3, (duracion_s - t) / 0.3))
		muestras[i] = valor * envolvente * 0.5
	return _empaquetar_wav(_float_a_pcm16(muestras), true)

func _generar_ruido(duracion_s: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242 # fijo: el ambiente siempre suena igual, como el resto de la escena de comparacion.
	var cantidad: int = int(FRECUENCIA_MUESTREO * duracion_s)
	var muestras := PackedFloat32Array()
	muestras.resize(cantidad)
	var filtro: float = 0.0
	for i in range(cantidad):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		# Ruido blanco pasado por un filtro paso-bajo simple (promedio movil
		# exponencial): se parece mas a viento que a estatica de radio.
		filtro = lerp(filtro, rng.randf_range(-1.0, 1.0), 0.02)
		var envolvente: float = minf(1.0, minf(t / 0.3, (duracion_s - t) / 0.3))
		muestras[i] = filtro * envolvente * 0.35
	return _empaquetar_wav(_float_a_pcm16(muestras), true)

func _muestras_tono(frecuencia: float, duracion_s: float) -> PackedByteArray:
	var cantidad: int = int(FRECUENCIA_MUESTREO * duracion_s)
	var muestras := PackedFloat32Array()
	muestras.resize(cantidad)
	for i in range(cantidad):
		var t: float = float(i) / float(FRECUENCIA_MUESTREO)
		# Ataque instantaneo, caida exponencial: un "clic" corto, como las
		# confirmaciones de orden de los RTS clasicos.
		var envolvente: float = exp(-t * 14.0)
		muestras[i] = sin(TAU * frecuencia * t) * envolvente * 0.6
	return _float_a_pcm16(muestras)

func _float_a_pcm16(muestras: PackedFloat32Array) -> PackedByteArray:
	var datos := PackedByteArray()
	datos.resize(muestras.size() * 2)
	for i in range(muestras.size()):
		var valor_16: int = clampi(int(muestras[i] * 32767.0), -32768, 32767)
		datos.encode_s16(i * 2, valor_16)
	return datos

func _empaquetar_wav(datos: PackedByteArray, con_loop: bool) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = FRECUENCIA_MUESTREO
	stream.stereo = false
	stream.data = datos
	if con_loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = datos.size() / 2
	return stream
