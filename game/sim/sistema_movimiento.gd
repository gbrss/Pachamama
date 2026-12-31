## Sistema que mueve un grupo de entidades siguiendo un flow field
## compartido: cada tick fija el destino inmediato de cada entidad a la
## celda siguiente segun el campo, avanza el acumulador de movimiento de
## docs/ESPECIFICACION_SIM.md y aplica separacion local. Al acercarse al
## destino, cada entidad apunta a su propio puesto de formacion en vez de al
## mismo punto exacto (tarea 8 del M1: que no se apilen). Ver docs/
## ARQUITECTURA.md.
class_name SistemaMovimiento
extends RefCounted

## Radio, en centimetros, dentro del cual un grupo deja de seguir el flow
## field celda a celda y apunta directo a su puesto de formacion.
const RADIO_LLEGADA_FORMACION_CM: int = 1000

static func avanzar(ent: Entidades, mapa: Mapa, campo: CampoDeFlujo) -> void:
	var centro_destino_x: int = mapa.centro_x_cm(campo.destino_gx)
	var centro_destino_y: int = mapa.centro_y_cm(campo.destino_gy)
	var radio_llegada2: int = RADIO_LLEGADA_FORMACION_CM * RADIO_LLEGADA_FORMACION_CM

	for i in range(ent.cantidad()):
		var dx_destino: int = ent.x[i] - centro_destino_x
		var dy_destino: int = ent.y[i] - centro_destino_y
		if dx_destino * dx_destino + dy_destino * dy_destino <= radio_llegada2:
			var offset: Array = SistemaFormacion.offset_por_indice(i, ent.radio_cm[i])
			ent.destino_x[i] = centro_destino_x + offset[0]
			ent.destino_y[i] = centro_destino_y + offset[1]
			continue

		var gx: int = ent.x[i] / Mapa.CM_POR_CELDA
		var gy: int = ent.y[i] / Mapa.CM_POR_CELDA
		if not campo.alcanzable(gx, gy):
			continue
		var siguiente: Array = campo.siguiente_celda(gx, gy)
		ent.destino_x[i] = mapa.centro_x_cm(siguiente[0])
		ent.destino_y[i] = mapa.centro_y_cm(siguiente[1])

	ent.mover_todas()
	SistemaSeparacion.separar_todas(ent, mapa)
