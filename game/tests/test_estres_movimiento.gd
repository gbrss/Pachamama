## Escenario de estres de la tarea 4 del M0: 200 entidades moviendose con
## enteros y acumulador de movimiento. Verifica hash identico en dos corridas
## independientes y reporta el tiempo por tick. Correr con:
##   godot --headless --path game --script res://tests/test_estres_movimiento.gd
extends SceneTree

const N_ENTIDADES: int = 200
const N_TICKS: int = 900
const SEMILLA_ESCENARIO: int = 2024
const LADO_MAPA_CM: int = 19200 # docs/ARQUITECTURA.md: mapa de 19200x19200 cm

var fallos: int = 0

func _esperar(nombre: String, obtenido, esperado) -> void:
	if obtenido != esperado:
		fallos += 1
		print("FALLO %s: obtenido %s, esperado %s" % [nombre, str(obtenido), str(esperado)])
	else:
		print("ok %s" % nombre)

func _crear_entidades() -> Entidades:
	var rng := RngXorshift64.new(SEMILLA_ESCENARIO)
	var ent := Entidades.new()
	for i in range(N_ENTIDADES):
		var x0: int = rng.next_range(LADO_MAPA_CM)
		var y0: int = rng.next_range(LADO_MAPA_CM)
		var destino_x: int = rng.next_range(LADO_MAPA_CM)
		var destino_y: int = rng.next_range(LADO_MAPA_CM)
		var velocidad: int = 100 + rng.next_range(500) # 100 a 599 cm/s
		var id_nuevo: int = ent.crear(1, 0, x0, y0, 100, velocidad, 35)
		ent.fijar_destino(id_nuevo, destino_x, destino_y)
	return ent

func _hash_entidades(h: int, ent: Entidades) -> int:
	for i in range(ent.cantidad()):
		h = HashFnv1a.con_entero(h, ent.id[i])
		h = HashFnv1a.con_entero(h, ent.x[i])
		h = HashFnv1a.con_entero(h, ent.y[i])
		h = HashFnv1a.con_entero(h, ent.resto_movimiento[i])
	return h

## Corre el escenario completo y retorna el hash final, los hashes
## intermedios cada tick (para comparar divergencias apenas aparezcan) y los
## tiempos por tick en milisegundos.
func _correr_escenario() -> Dictionary:
	var ent := _crear_entidades()
	var h: int = HashFnv1a.inicio()
	var hashes_por_tick: PackedInt64Array = PackedInt64Array()
	var tiempos_ms: PackedFloat64Array = PackedFloat64Array()
	for t in range(N_TICKS):
		var inicio_us: int = Time.get_ticks_usec()
		ent.mover_todas()
		var fin_us: int = Time.get_ticks_usec()
		tiempos_ms.append((fin_us - inicio_us) / 1000.0)
		h = _hash_entidades(h, ent)
		hashes_por_tick.append(h)
	return {"hash_final": h, "hashes_por_tick": hashes_por_tick, "tiempos_ms": tiempos_ms}

func _test_determinismo_y_rendimiento() -> void:
	var corrida_a: Dictionary = _correr_escenario()
	var corrida_b: Dictionary = _correr_escenario()

	_esperar("hash final identico en dos corridas", corrida_a["hash_final"], corrida_b["hash_final"])

	var hashes_a: PackedInt64Array = corrida_a["hashes_por_tick"]
	var hashes_b: PackedInt64Array = corrida_b["hashes_por_tick"]
	var difieren: bool = false
	for t in range(hashes_a.size()):
		if hashes_a[t] != hashes_b[t]:
			difieren = true
			print("FALLO: diverge en el tick %d" % (t + 1))
			break
	_esperar("ningun tick diverge entre las dos corridas", difieren, false)

	var tiempos: PackedFloat64Array = corrida_a["tiempos_ms"]
	var suma_ms: float = 0.0
	var maximo_ms: float = 0.0
	for tms in tiempos:
		suma_ms += tms
		if tms > maximo_ms:
			maximo_ms = tms
	var promedio_ms: float = suma_ms / tiempos.size()
	print("Tiempo por tick con %d entidades: promedio %.4f ms, maximo %.4f ms, total %d ticks" % [N_ENTIDADES, promedio_ms, maximo_ms, N_TICKS])

func _initialize() -> void:
	_test_determinismo_y_rendimiento()
	if fallos == 0:
		print("TODOS LOS TESTS PASARON")
		quit(0)
	else:
		print("%d TEST(S) FALLARON" % fallos)
		quit(1)
