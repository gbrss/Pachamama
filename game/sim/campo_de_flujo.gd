## Flow field por celda destino, calculado con Dijkstra sobre costos enteros
## (caso de costo uniforme 1, equivalente a un BFS), compartido por todo el
## grupo que va al mismo destino. Ver docs/ARQUITECTURA.md, seccion
## Pathfinding.
class_name CampoDeFlujo
extends RefCounted

const INFINITO: int = 2147483647
const VECINOS: Array = [[1, 0], [-1, 0], [0, 1], [0, -1]]

var distancia: PackedInt32Array
var siguiente_dx: PackedInt32Array
var siguiente_dy: PackedInt32Array
var destino_gx: int
var destino_gy: int
var celdas_lado: int

static func calcular(mapa: Mapa, destino_gx: int, destino_gy: int) -> CampoDeFlujo:
	var campo := CampoDeFlujo.new()
	campo.destino_gx = destino_gx
	campo.destino_gy = destino_gy
	campo.celdas_lado = mapa.celdas_lado

	var n: int = mapa.celdas_lado * mapa.celdas_lado
	campo.distancia = PackedInt32Array()
	campo.distancia.resize(n)
	for i in range(n):
		campo.distancia[i] = INFINITO
	campo.siguiente_dx = PackedInt32Array()
	campo.siguiente_dx.resize(n)
	campo.siguiente_dy = PackedInt32Array()
	campo.siguiente_dy.resize(n)

	if mapa.esta_bloqueada(destino_gx, destino_gy):
		return campo

	var cola: Array[int] = []
	var cabeza: int = 0
	var idx_destino: int = mapa.indice(destino_gx, destino_gy)
	campo.distancia[idx_destino] = 0
	cola.append(idx_destino)

	while cabeza < cola.size():
		var actual: int = cola[cabeza]
		cabeza += 1
		var cx: int = actual % mapa.celdas_lado
		var cy: int = actual / mapa.celdas_lado
		var dist_actual: int = campo.distancia[actual]
		for delta in VECINOS:
			var nx: int = cx + delta[0]
			var ny: int = cy + delta[1]
			if not mapa.dentro_del_mapa(nx, ny) or mapa.esta_bloqueada(nx, ny):
				continue
			var nidx: int = mapa.indice(nx, ny)
			if campo.distancia[nidx] != INFINITO:
				continue
			campo.distancia[nidx] = dist_actual + 1
			campo.siguiente_dx[nidx] = cx - nx
			campo.siguiente_dy[nidx] = cy - ny
			cola.append(nidx)

	return campo

func alcanzable(gx: int, gy: int) -> bool:
	if gx < 0 or gx >= celdas_lado or gy < 0 or gy >= celdas_lado:
		return false
	return distancia[gy * celdas_lado + gx] != INFINITO

## Celda siguiente hacia el destino desde (gx, gy). Si ya es el destino,
## retorna la misma celda.
func siguiente_celda(gx: int, gy: int) -> Array:
	if gx == destino_gx and gy == destino_gy:
		return [gx, gy]
	var idx: int = gy * celdas_lado + gx
	return [gx + siguiente_dx[idx], gy + siguiente_dy[idx]]
