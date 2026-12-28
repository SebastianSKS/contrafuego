class_name Compas
extends RefCounted
## Hace que lleguen juntos los de un pelotón y, al avanzar, todos los de una misma orden: al
## que se adelanta le acorta el paso y al que se rezaga se lo alarga un poco. Nunca detiene a
## nadie. Si les tiran o tienen a quién tirarle, cada quien vuelve a su propio paso.

## Cada cuántos ticks se comparan.
const CADA := 10
## Metros de ventaja que no importan, por la raíz de cuántos son: un grupo ocupa lugar. Y
## los que faltan desde ahí para ir lo más despacio.
const JUNTOS := 1.5
const ADELANTADO := 7.0
const MAS_LENTO := 0.6
## Cuánto más que su velocidad puede ir un soldado que se quedó atrás.
const APRIETA := 1.12
## Metros. Quien viene de más lejos no hace esperar a los demás.
const APARTE := 25.0
## Ticks sin tiros cerca para volver a acompasarse.
const CALMA := 60


static func acompasar(unidades: Array[Unidad], tick: int) -> void:
	var grupos: Dictionary[int, Array] = {}
	var en_peligro: Dictionary[int, bool] = {}
	for unidad in unidades:
		unidad.compas = 0.0
		var grupo := _grupo_de(unidad)
		if grupo == 0:
			continue
		if unidad.objetivo or tick - unidad.bajo_fuego_en < CALMA:
			en_peligro[grupo] = true
		if unidad.camina():
			grupos.get_or_add(grupo, []).append(unidad)
	for grupo in grupos:
		if grupos[grupo].size() > 1 and not en_peligro.has(grupo):
			_igualar(grupos[grupo])


## Los de una escuadra, si solo van a un lugar. Al avanzar, los de la misma orden: así los
## vehículos no llegan solos. 0 si va por su cuenta.
static func _grupo_de(unidad: Unidad) -> int:
	if unidad.tarea == null or unidad.tarea.desviada:
		return 0
	if unidad.tarea.tipo == Orden.Tipo.AVANZAR and unidad.tarea.grupo:
		return -unidad.tarea.grupo
	return unidad.escuadra if unidad.tarea.tipo in [Orden.Tipo.MOVER, Orden.Tipo.AVANZAR] and not unidad.datos.es_vehiculo else 0


static func _igualar(grupo: Array) -> void:
	var faltan: PackedFloat32Array = []
	var primero := INF
	for unidad: Unidad in grupo:
		var falta := unidad.por_recorrer()
		faltan.append(falta)
		primero = minf(primero, falta)
	var ultimo := 0.0
	var paso := INF
	for i in grupo.size():
		if faltan[i] - primero <= APARTE:
			ultimo = maxf(ultimo, faltan[i])
			paso = minf(paso, grupo[i].paso_maximo())
	var juntos := JUNTOS * sqrt(grupo.size())
	for i in grupo.size():
		if faltan[i] <= ultimo:
			grupo[i].compas = paso * clampf(1.0 + (juntos - ultimo + faltan[i]) / ADELANTADO, MAS_LENTO, 1.2)
