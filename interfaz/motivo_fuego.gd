class_name MotivoFuego
## Por qué una unidad no le tira a un enemigo que se ve. En pocas palabras, para el
## cursor y las tarjetas.

## Por debajo de esta parte de su daño, dispararle es perder el tiempo.
const CASI_NADA := 0.2
## Recargas más cortas que esto no se cuentan: pasan sin que nadie las note.
const TICKS_RECARGA := Simulacion.TICKS_POR_SEGUNDO


## Nada si puede tirarle ahora mismo.
static func entre(simulacion: Simulacion, unidad: Unidad, blanco: Unidad) -> String:
	var arma := unidad.datos.arma
	if arma.alcance <= 0.0:
		return "No va armado"
	if unidad.sin_fuego:
		return "Alto el fuego"
	if blanco.datos.blindado and arma.contra_vehiculos < CASI_NADA:
		return "Sus balas no le hacen nada"
	if unidad.sujeta:
		return "Carga a un herido"
	var lejos := unidad.posicion.distance_to(blanco.posicion)
	if lejos > unidad.alcance():
		return "Lejos: faltan %d m" % ceili(lejos - unidad.alcance())
	if lejos < arma.alcance_minimo:
		return "Demasiado cerca"
	if not arma.indirecta and not _lo_ve(simulacion, unidad, blanco):
		return "El humo lo tapa" if simulacion.mapa.hay_humo(unidad.posicion, blanco.posicion) else "Algo lo tapa"
	return recarga(simulacion, unidad)


static func recarga(simulacion: Simulacion, unidad: Unidad) -> String:
	var falta := unidad.listo_en - simulacion.tick
	return "Recarga: %d s" % ceili(float(falta) / Simulacion.TICKS_POR_SEGUNDO) if falta > TICKS_RECARGA else ""


## Lo que dice el cursor sobre un enemigo: cuántos le tiran desde donde están y, si no
## son todos, lo que más estorba a los demás.
static func resumen(simulacion: Simulacion, unidades: Array[Unidad], blanco: Unidad) -> String:
	var pueden := 0
	var cuantos: Dictionary[String, int] = {}
	var ejemplo: Dictionary[String, String] = {}
	for unidad in unidades:
		var motivo := entre(simulacion, unidad, blanco)
		if motivo.is_empty():
			pueden += 1
			continue
		# "Lejos: faltan 8 m" y "Lejos: faltan 9 m" son lo mismo: se enseña el menor.
		var clase := motivo.get_slice(":", 0)
		cuantos[clase] = cuantos.get(clase, 0) + 1
		if not ejemplo.has(clase) or motivo.naturalnocasecmp_to(ejemplo[clase]) < 0:
			ejemplo[clase] = motivo
	if cuantos.is_empty():
		return "A tiro"
	var peor := ""
	for clase in cuantos:
		if peor.is_empty() or cuantos[clase] > cuantos[peor]:
			peor = clase
	return ejemplo[peor] if pueden == 0 else "%d de %d a tiro. %s" % [pueden, unidades.size(), ejemplo[peor]]


static func _lo_ve(simulacion: Simulacion, unidad: Unidad, blanco: Unidad) -> bool:
	if unidad.dentro:
		return simulacion.guarnicion.ventana_para(simulacion, unidad, blanco.id) != Vector2.INF
	if blanco.dentro and Guarnicion.junto_a(simulacion.casa(blanco.dentro), unidad.posicion):
		return true
	return simulacion.mapa.vista_libre(unidad.posicion, blanco.posicion)
