## Separacion local con hash espacial, recorrido en orden de id (docs/
## ARQUITECTURA.md, seccion Pathfinding). Empuja cada par de entidades que se
## superponen en direccion contraria, en enteros, garantizando un avance
## minimo de 1 cm por tick mientras siga habiendo superposicion, para que
## nunca queden apiladas exactamente en el mismo punto.
class_name SistemaSeparacion
extends RefCounted

const TAMANO_CUBETA_CM: int = 200 # mayor que cualquier suma tipica de radios

## Ocho direcciones para romper el empate cuando dos entidades estan
## exactamente en el mismo punto. Cual se usa depende de los ids del par
## (no del orden de recorrido), para que un grupo entero apilado en un
## punto se abra en varias direcciones en vez de moverse todo junto.
const DIRECCIONES_EMPATE: Array = [
	[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1],
]

## mapa es opcional: si se da, un empuje que dejaria a una entidad en una
## celda bloqueada (rio, edificio) se cancela para esa entidad.
static func separar_todas(ent: Entidades, mapa: Mapa = null) -> void:
	var cubetas: Dictionary = {}
	var n: int = ent.cantidad()
	for i in range(n):
		var clave: String = _clave_cubeta(ent.x[i], ent.y[i])
		if not cubetas.has(clave):
			cubetas[clave] = []
		cubetas[clave].append(i)

	for i in range(n):
		var bx: int = ent.x[i] / TAMANO_CUBETA_CM
		var by: int = ent.y[i] / TAMANO_CUBETA_CM
		for dbx in range(-1, 2):
			for dby in range(-1, 2):
				var clave: String = "%d,%d" % [bx + dbx, by + dby]
				if not cubetas.has(clave):
					continue
				for j in cubetas[clave]:
					if ent.id[j] <= ent.id[i]:
						continue
					_resolver_par(ent, i, j, mapa)

static func _clave_cubeta(x_cm: int, y_cm: int) -> String:
	return "%d,%d" % [x_cm / TAMANO_CUBETA_CM, y_cm / TAMANO_CUBETA_CM]

static func _resolver_par(ent: Entidades, i: int, j: int, mapa: Mapa) -> void:
	var radio_suma: int = ent.radio_cm[i] + ent.radio_cm[j]
	if radio_suma <= 0:
		return
	var dx: int = ent.x[i] - ent.x[j]
	var dy: int = ent.y[i] - ent.y[j]
	var dist2: int = dx * dx + dy * dy
	if dist2 >= radio_suma * radio_suma:
		return

	var distancia: int = MathEntero.sqrt_entera(dist2)
	var superposicion: int = radio_suma - distancia
	if superposicion <= 0:
		return
	var paso: int = max(1, superposicion / 2)

	var dxi: int
	var dyi: int
	if distancia == 0:
		var direccion: Array = DIRECCIONES_EMPATE[(ent.id[i] * 7 + ent.id[j] * 13) % 8]
		dxi = paso * direccion[0]
		dyi = paso * direccion[1]
	else:
		dxi = MathEntero.div_trunc(dx * paso, distancia)
		dyi = MathEntero.div_trunc(dy * paso, distancia)
		if dxi == 0 and dyi == 0:
			# El truncado entero puede anular ambas componentes aunque la
			# distancia no sea cero; forzar avance minimo en el eje mayor
			# para garantizar que la superposicion siempre disminuye.
			if absi(dx) >= absi(dy):
				dxi = paso if dx >= 0 else -paso
			else:
				dyi = paso if dy >= 0 else -paso

	var nx_i: int = ent.x[i] + dxi
	var ny_i: int = ent.y[i] + dyi
	var nx_j: int = ent.x[j] - dxi
	var ny_j: int = ent.y[j] - dyi

	var valido_i: bool = mapa == null or not mapa.esta_bloqueada(nx_i / Mapa.CM_POR_CELDA, ny_i / Mapa.CM_POR_CELDA)
	var valido_j: bool = mapa == null or not mapa.esta_bloqueada(nx_j / Mapa.CM_POR_CELDA, ny_j / Mapa.CM_POR_CELDA)

	if valido_i:
		ent.x[i] = nx_i
		ent.y[i] = ny_i
	if valido_j:
		ent.x[j] = nx_j
		ent.y[j] = ny_j
