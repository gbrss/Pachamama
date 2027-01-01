## IA simple (tarea 20 del M2). Juega como un jugador mas: solo lee el
## estado publico de GestorPartida y le devuelve comandos canonicos, igual
## que game/render/escena_partida.gd hace para el jugador humano. Nunca
## toca entidades/jugadores/nodos directamente. Sin nodos de Godot, sin
## Time, sin float: codigo puro y determinista, para que dos corridas con
## el mismo estado le den siempre los mismos comandos.
##
## Alcance deliberado de "simple": recolecta, construye un wasi y una
## huaca, entrena aldeanos y despues lanceros, ofrenda, avanza a la Edad
## Clasica y ataca con lanceros al Centro del Ayllu rival cuando junta una
## cantidad minima. Sin tacticas de combate, sin reaccionar a ataques, sin
## elegir entre varios objetivos: la aceptacion de la tarea es jugar una
## partida completa sin errores, no ganarle a un jugador experto.
class_name IaSimple
extends RefCounted

const CODIGO_ALDEANO: int = 1
const CODIGO_LANCERO: int = 3
const CODIGO_CENTRO_AYLLU: int = 101
const CODIGO_WASI: int = 102
const CODIGO_CUARTEL: int = 105
const CODIGO_HUACA: int = 106

const OBJETIVO_ALDEANOS: int = 10
const OBJETIVO_LANCEROS: int = 8
const LANCEROS_PARA_ATACAR: int = 5
const MAXIMO_ALDEANOS_POR_NODO: int = 3
const MAXIMO_OFRENDANTES: int = 2

## Desplazamientos fijos desde el Centro del Ayllu propio para los
## edificios que la IA construye, para no chocar entre si. Simplificacion
## deliberada: no revisa si el terreno esta bloqueado (ver docstring de
## GestorPartida._aplicar_build, que tampoco lo revisa todavia).
const DESPLAZAMIENTO_WASI: Vector2i = Vector2i(700, 0)
const DESPLAZAMIENTO_HUACA: Vector2i = Vector2i(0, 700)
const DESPLAZAMIENTO_CUARTEL: Vector2i = Vector2i(700, 700)

var jugador: int
var _siguiente_seq: int = 0

func _init(jugador_: int) -> void:
	jugador = jugador_

## Comandos de este tick para el jugador de la IA (puede ser un arreglo
## vacio). Se llama antes de gestor.avanzar_tick, igual que un jugador
## humano encolaria sus ordenes.
func decidir(gestor: GestorPartida) -> Array:
	var comandos: Array = []
	if gestor.ganador != SistemaVictoria.SIGUE:
		return comandos

	var id_centro: int = _buscar_propio(gestor, CODIGO_CENTRO_AYLLU)
	if id_centro == -1:
		return comandos # Sin Centro del Ayllu no hay nada que decidir.
	var i_centro: int = gestor.entidades.indice_de(id_centro)
	var pos_centro: Vector2i = Vector2i(gestor.entidades.x[i_centro], gestor.entidades.y[i_centro])

	var aldeanos_libres: Array = _unidades_libres(gestor, CODIGO_ALDEANO)
	# Construccion primero: si recolectar fuera antes, con nodos de sobra
	# (docs/DECISIONES.md D43) todo aldeano libre encuentra nodo y nunca
	# queda ninguno para construir. _construir() saca como mucho un
	# aldeano por tick (docs/BACKLOG_MVP.md, tarea 20: "con un aldeano
	# libre a la vez"); el resto sigue libre para recolectar.
	_construir(gestor, comandos, aldeanos_libres, pos_centro)
	_recolectar(gestor, comandos, aldeanos_libres)
	_ofrendar(gestor, comandos, aldeanos_libres)
	_entrenar(gestor, comandos, id_centro)
	_avanzar_edad(gestor, comandos)
	_atacar(gestor, comandos)
	return comandos

func _agregar(comandos: Array, comando: Dictionary) -> void:
	comando["player"] = jugador
	comando["seq"] = _siguiente_seq
	_siguiente_seq += 1
	comandos.append(comando)

## ids (ascendente, regla de oro 4) de las unidades propias de un tipo que
## no estan haciendo nada todavia.
func _unidades_libres(gestor: GestorPartida, tipo: int) -> Array:
	var libres: Array = []
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != jugador or gestor.entidades.tipo[i] != tipo:
			continue
		var id_unidad: int = gestor.entidades.id[i]
		if gestor.modo_de(id_unidad) == GestorPartida.MODO_NINGUNO:
			libres.append(id_unidad)
	return libres

func _buscar_propio(gestor: GestorPartida, tipo: int) -> int:
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == jugador and gestor.entidades.tipo[i] == tipo:
			return gestor.entidades.id[i]
	return -1

func _contar_propio(gestor: GestorPartida, tipo: int) -> int:
	return gestor.entidades.contar_tipo(jugador, tipo)

## Manda cada aldeano libre al nodo de recursos vivo mas cercano, con un
## tope de aldeanos por nodo para no amontonarlos todos en el mas cercano
## de todos.
func _recolectar(gestor: GestorPartida, comandos: Array, aldeanos_libres: Array) -> void:
	var asignados_por_nodo: Dictionary = {}
	var aun_libres: Array = []
	for id_aldeano in aldeanos_libres:
		var i: int = gestor.entidades.indice_de(id_aldeano)
		var mejor_nodo: int = -1
		var mejor_distancia2: int = -1
		for id_nodo in gestor.nodos.id:
			if gestor.nodos.agotado(id_nodo):
				continue
			if asignados_por_nodo.get(id_nodo, 0) >= MAXIMO_ALDEANOS_POR_NODO:
				continue
			var pos: Vector2i = gestor.posicion_de_nodo(id_nodo)
			var dx: int = gestor.entidades.x[i] - pos.x
			var dy: int = gestor.entidades.y[i] - pos.y
			var distancia2: int = dx * dx + dy * dy
			if mejor_nodo == -1 or distancia2 < mejor_distancia2:
				mejor_nodo = id_nodo
				mejor_distancia2 = distancia2
		if mejor_nodo == -1:
			aun_libres.append(id_aldeano)
			continue
		asignados_por_nodo[mejor_nodo] = asignados_por_nodo.get(mejor_nodo, 0) + 1
		_agregar(comandos, {"type": Comandos.GATHER, "units": [id_aldeano], "target": mejor_nodo})
	aldeanos_libres.clear()
	aldeanos_libres.append_array(aun_libres)

## Construye, con un aldeano libre a la vez, el wasi (poblacion), la huaca
## (avance de edad y ofrenda) y el cuartel (lanceros en Edad Clasica),
## cuando hay madera/oro para pagarlos y todavia no existen.
func _construir(gestor: GestorPartida, comandos: Array, aldeanos_libres: Array, pos_centro: Vector2i) -> void:
	if aldeanos_libres.is_empty():
		return

	if _contar_edificio_propio(gestor, CODIGO_WASI) == 0 and _costo_alcanza(gestor, CODIGO_WASI):
		_ordenar_construccion(comandos, aldeanos_libres, CODIGO_WASI, pos_centro + DESPLAZAMIENTO_WASI)
		return

	if _contar_edificio_propio(gestor, CODIGO_HUACA) == 0 and _costo_alcanza(gestor, CODIGO_HUACA):
		_ordenar_construccion(comandos, aldeanos_libres, CODIGO_HUACA, pos_centro + DESPLAZAMIENTO_HUACA)
		return

	if gestor.jugadores.edad[jugador] == Jugadores.EDAD_CLASICA and _contar_edificio_propio(gestor, CODIGO_CUARTEL) == 0 and _costo_alcanza(gestor, CODIGO_CUARTEL):
		_ordenar_construccion(comandos, aldeanos_libres, CODIGO_CUARTEL, pos_centro + DESPLAZAMIENTO_CUARTEL)

func _contar_edificio_propio(gestor: GestorPartida, tipo: int) -> int:
	var total: int = 0
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] == jugador and gestor.entidades.tipo[i] == tipo:
			total += 1
	return total

func _costo_alcanza(gestor: GestorPartida, tipo_edificio: int) -> bool:
	var datos_edificio: Dictionary = gestor.datos_edificios_por_codigo.get(tipo_edificio, {})
	for nombre in datos_edificio.get("costo", {}).keys():
		var tipo_recurso: int = _tipo_jugador_de_nombre(nombre)
		if tipo_recurso == -1:
			continue
		if gestor.jugadores.saldo(jugador, tipo_recurso) < int(datos_edificio["costo"][nombre]) * 1000:
			return false
	return true

func _tipo_jugador_de_nombre(nombre: String) -> int:
	match nombre:
		"comida":
			return Jugadores.COMIDA
		"madera":
			return Jugadores.MADERA
		"oro":
			return Jugadores.ORO
	return -1

func _ordenar_construccion(comandos: Array, aldeanos_libres: Array, tipo_edificio: int, posicion: Vector2i) -> void:
	var id_aldeano: int = aldeanos_libres[0]
	aldeanos_libres.remove_at(0)
	_agregar(comandos, {
		"type": Comandos.BUILD, "units": [id_aldeano], "building": tipo_edificio,
		"x": posicion.x, "y": posicion.y,
	})

## Una vez que hay Huaca propia, manda unos pocos aldeanos libres a
## ofrendar (no todos: siguen haciendo falta para recolectar).
func _ofrendar(gestor: GestorPartida, comandos: Array, aldeanos_libres: Array) -> void:
	if _contar_propio(gestor, CODIGO_ALDEANO) < OBJETIVO_ALDEANOS:
		return
	if not _listo_para_ofrendar(gestor):
		return
	var id_huaca: int = _buscar_propio(gestor, CODIGO_HUACA)
	if id_huaca == -1 or not gestor.entidades.construccion_terminada(gestor.entidades.indice_de(id_huaca)):
		return
	var cantidad: int = min(MAXIMO_OFRENDANTES, aldeanos_libres.size())
	for _i in range(cantidad):
		var id_aldeano: int = aldeanos_libres[0]
		aldeanos_libres.remove_at(0)
		_agregar(comandos, {"type": Comandos.OFFER, "units": [id_aldeano], "target": id_huaca})

## Entrena aldeanos hasta el objetivo de poblacion y, ya en Edad Clasica
## con Cuartel, lanceros hasta su propio objetivo.
func _entrenar(gestor: GestorPartida, comandos: Array, id_centro: int) -> void:
	if _contar_propio(gestor, CODIGO_ALDEANO) < OBJETIVO_ALDEANOS:
		_agregar(comandos, {"type": Comandos.TRAIN, "building": id_centro, "unit": CODIGO_ALDEANO})

	if gestor.jugadores.edad[jugador] != Jugadores.EDAD_CLASICA:
		return
	if _contar_propio(gestor, CODIGO_LANCERO) >= OBJETIVO_LANCEROS:
		return
	var id_cuartel: int = _buscar_propio(gestor, CODIGO_CUARTEL)
	if id_cuartel == -1 or not gestor.entidades.construccion_terminada(gestor.entidades.indice_de(id_cuartel)):
		return
	_agregar(comandos, {"type": Comandos.TRAIN, "building": id_cuartel, "unit": CODIGO_LANCERO})

## Mientras todavia no llega a la Edad Clasica, prioriza ahorrar la
## comida del avance (docs/DECISIONES.md D40/D43: ofrendar sin limite la
## gastaba para siempre y la IA nunca juntaba los 400). Una vez en Edad
## Clasica, o mientras esta ahorrado lo suficiente, ofrendar no compite
## por nada mas y puede seguir.
func _listo_para_ofrendar(gestor: GestorPartida) -> bool:
	if gestor.jugadores.edad[jugador] == Jugadores.EDAD_CLASICA:
		return true
	var datos_avance: Dictionary = gestor.datos_economia.get("avance_edad_clasica", {})
	if datos_avance.is_empty():
		return true
	return gestor.jugadores.saldo(jugador, Jugadores.COMIDA) >= int(datos_avance["costo"]["comida"]) * 1000

## Investiga la Edad Clasica una sola vez que hay Huaca propia terminada y
## alcanza la comida (GestorPartida ignora el comando si ya hay un avance
## en curso o si el jugador ya esta en Edad Clasica).
func _avanzar_edad(gestor: GestorPartida, comandos: Array) -> void:
	if gestor.jugadores.edad[jugador] != Jugadores.EDAD_ARCAICA:
		return
	var id_huaca: int = _buscar_propio(gestor, CODIGO_HUACA)
	if id_huaca == -1 or not gestor.entidades.construccion_terminada(gestor.entidades.indice_de(id_huaca)):
		return
	var datos_avance: Dictionary = gestor.datos_economia.get("avance_edad_clasica", {})
	if datos_avance.is_empty():
		return
	if gestor.jugadores.saldo(jugador, Jugadores.COMIDA) < int(datos_avance["costo"]["comida"]) * 1000:
		return
	_agregar(comandos, {"type": Comandos.RESEARCH_AGE, "god": 1})

## Cuando hay suficientes lanceros libres, los manda todos juntos contra
## el Centro del Ayllu rival. Sin reaccionar a amenazas ni elegir otro
## objetivo: ver el docstring de arriba.
func _atacar(gestor: GestorPartida, comandos: Array) -> void:
	var lanceros_libres: Array = _unidades_libres(gestor, CODIGO_LANCERO)
	if lanceros_libres.size() < LANCEROS_PARA_ATACAR:
		return
	var id_objetivo: int = -1
	for i in range(gestor.entidades.cantidad()):
		if gestor.entidades.dueño[i] != jugador and gestor.entidades.tipo[i] == CODIGO_CENTRO_AYLLU:
			id_objetivo = gestor.entidades.id[i]
			break
	if id_objetivo == -1:
		return
	_agregar(comandos, {"type": Comandos.ATTACK_TARGET, "units": lanceros_libres, "target": id_objetivo})
