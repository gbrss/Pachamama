## Lobby de la tarea 23 del M3: chequeo de version y hash de datos antes de
## arrancar el lockstep. Ver docs/PROTOCOLO_RED.md, seccion "Lobby y
## versiones": "Cada cliente envia version del juego, version de
## simulacion y hash de datos: si alguno difiere, no se puede partir."
##
## No sabe nada de ENet ni de TCP: usa el mismo "transporte" duck-typed que
## CoordinadorLockstep (poll/hay_paquete/leer_paquete/enviar), asi que sirve
## igual para la red local de la tarea 21 y para el relay de la tarea 22.
## Corre antes de crear el CoordinadorLockstep: si rechaza, la partida no
## arranca.
class_name Lobby
extends RefCounted

## Los datos propios de este cliente: version del juego (config/version del
## proyecto), version de la simulacion (GestorPartida.VERSION_SIM) y hash de
## los datos de balance (game/data/). Expuesto como metodo estatico para que
## los tests puedan armar valores a mano sin tocar el proyecto real.
static func datos_locales() -> Dictionary:
	var hash_resultado: Dictionary = HashDatos.de_carpeta("res://data")
	return {
		"version_juego": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"version_sim": GestorPartida.VERSION_SIM,
		"hash_datos": int(hash_resultado["hash"]),
	}

## Compara los datos propios contra los de otro jugador. ok:bool, motivo:
## String (vacio si ok). Separado de verificar() para poder probarlo sin
## red ni archivos.
static func comparar(propios: Dictionary, otro: Dictionary) -> Dictionary:
	if str(otro.get("version_juego", "")) != str(propios.get("version_juego", "")):
		return {"ok": false, "motivo": "version del juego distinta"}
	if int(otro.get("version_sim", -1)) != int(propios.get("version_sim", -2)):
		return {"ok": false, "motivo": "version de simulacion distinta"}
	if int(otro.get("hash_datos", -1)) != int(propios.get("hash_datos", -2)):
		return {"ok": false, "motivo": "hash de datos distinto"}
	return {"ok": true, "motivo": ""}

## Manda los datos propios por el transporte, espera los de los demas
## jugadores de la sala (cantidad_jugadores - 1) y los compara uno por uno.
## ok:bool, motivo:String. datos_locales_ solo esta para los tests: en el
## juego real se arma con datos_locales().
func verificar(transporte: Variant, cantidad_jugadores: int, limite_ms: int = 10000, datos_locales_: Dictionary = {}) -> Dictionary:
	var propios: Dictionary = datos_locales_ if not datos_locales_.is_empty() else Lobby.datos_locales()
	var mensaje: Dictionary = propios.duplicate()
	mensaje["tipo"] = "lobby_info"
	transporte.enviar(var_to_bytes(mensaje))

	var recibidos: int = 0
	var limite: int = Time.get_ticks_msec() + limite_ms
	while recibidos < cantidad_jugadores - 1:
		if Time.get_ticks_msec() >= limite:
			return {"ok": false, "motivo": "no llegaron a tiempo los datos de todos los jugadores"}
		transporte.poll()
		while transporte.hay_paquete():
			var otro: Variant = bytes_to_var(transporte.leer_paquete())
			if not (otro is Dictionary) or str(otro.get("tipo", "")) != "lobby_info":
				continue
			recibidos += 1
			var resultado: Dictionary = comparar(propios, otro)
			if not resultado["ok"]:
				return resultado
		OS.delay_msec(10)
	return {"ok": true, "motivo": ""}
