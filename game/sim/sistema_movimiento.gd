## Sistema que mueve un grupo de entidades siguiendo un flow field
## compartido: cada tick fija el destino inmediato de cada entidad a la
## celda siguiente segun el campo, y despues avanza el acumulador de
## movimiento de docs/ESPECIFICACION_SIM.md. Ver docs/ARQUITECTURA.md.
class_name SistemaMovimiento
extends RefCounted

static func avanzar(ent: Entidades, mapa: Mapa, campo: CampoDeFlujo) -> void:
	for i in range(ent.cantidad()):
		var gx: int = ent.x[i] / Mapa.CM_POR_CELDA
		var gy: int = ent.y[i] / Mapa.CM_POR_CELDA
		if not campo.alcanzable(gx, gy):
			continue
		var siguiente: Array = campo.siguiente_celda(gx, gy)
		ent.destino_x[i] = mapa.centro_x_cm(siguiente[0])
		ent.destino_y[i] = mapa.centro_y_cm(siguiente[1])
	ent.mover_todas()
