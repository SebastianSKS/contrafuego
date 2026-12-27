extends Caso
## Reclutar, puntos de reunión y la economía del comandante.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const FUSILEROS := preload("res://datos/escuadras/fusileros.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const Impedimento := Simulacion.Impedimento


func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 28))
	sim.construibles = [[CUARTEL, TALLER], [CUARTEL, TALLER]]
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _de(sim: Simulacion, bando: int) -> Array[Unidad]:
	return sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == bando)


func prueba_reclutar_cuesta_tarda_y_sale_por_la_puerta() -> void:
	var sim := _campo()
	var puesto := sim.nucleo(0)
	sim.ordenar(Orden.reclutar(0, puesto.id, 1))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], Economia.INICIALES - FUSILEROS.costo(), "se paga al pedirlo")
	_segundos(sim, FUSILEROS.duracion() - 0.5)
	verificar_igual(sim.unidades.size(), 0, "aún no está")
	_segundos(sim, 1.0)
	verificar_igual(sim.unidades.size(), 4, "salen a tiempo")
	verificar(puesto.cola.is_empty(), "y deja la cola")
	var nuevo := sim.unidades[0]
	verificar(nuevo.bando == 0 and nuevo.datos == FUSILERO, "es lo que se pidió")
	verificar(Rect2(puesto.zona).grow(2.0).has_point(nuevo.posicion), "junto al edificio")
	verificar(nuevo.posicion.x > puesto.zona.end.x, "por el lado del frente")
	verificar(nuevo.tarea == null, "y espera órdenes")


func prueba_el_punto_de_reunion() -> void:
	var sim := _campo()
	var puesto := sim.nucleo(0)
	var lugar := Vector2(7.5, 10.5)
	sim.economia.suministros[0] = 1000
	sim.ordenar(Orden.reunir(0, puesto.id, lugar))
	for i in 2:
		sim.ordenar(Orden.reclutar(0, puesto.id, 1))
	_segundos(sim, FUSILEROS.duracion() * 2 + 10.0)
	verificar_igual(sim.unidades.size(), 8, "salen los dos pelotones")
	for unidad in sim.unidades:
		verificar(unidad.posicion.distance_to(lugar) < 4.0, "van al punto: %s" % unidad.posicion)
	verificar(sim.unidades[0].posicion.distance_to(sim.unidades[1].posicion) > 0.6, "sin encimarse")


func prueba_cancelar_devuelve_lo_pagado() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 1000
	var puesto := sim.nucleo(0)
	for i in 2:
		sim.ordenar(Orden.reclutar(0, puesto.id, 1))
	_segundos(sim, 2.0)
	sim.ordenar(Orden.cancelar_recluta(0, puesto.id))
	sim.avanzar()
	verificar(puesto.cola.size() == 1 and puesto.avance_recluta > 0.1, "el primero sigue su curso")
	sim.ordenar(Orden.cancelar_recluta(0, puesto.id))
	sim.ordenar(Orden.cancelar_recluta(0, puesto.id))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 1000, "se recupera todo, y no más")
	verificar_igual(puesto.avance_recluta, 0.0, "y no queda avance de regalo")


func prueba_cuando_no_se_puede_reclutar() -> void:
	var sim := _campo()
	var puesto := sim.nucleo(0)
	sim.economia.suministros[0] = 10000
	for i in 9:
		sim.ordenar(Orden.reclutar(0, puesto.id, 1))
	sim.ordenar(Orden.reclutar(0, puesto.id, 0))
	sim.ordenar(Orden.reclutar(0, puesto.id, 3))
	sim.ordenar(Orden.reclutar(1, puesto.id, 0))
	sim.avanzar()
	verificar_igual(puesto.cola.size(), Edificio.COLA_MAXIMA, "la cola tiene tope")
	verificar_igual(sim.impedimento_recluta(puesto, 1), Impedimento.COLA_LLENA, "y se explica")
	verificar_igual(sim.economia.suministros[0], 10000 - Edificio.COLA_MAXIMA * FUSILEROS.costo(),
		"solo se paga lo que entró")
	verificar_igual(sim.economia.suministros[1], Economia.INICIALES, "nadie recluta en casa ajena")
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(14, 28))
	cuartel.avance = 0.5
	var tiradores := cuartel.datos.recluta.size() + 4
	verificar_igual(sim.impedimento_recluta(cuartel, tiradores), Impedimento.SIN_TERMINAR, "obra sin terminar")
	cuartel.avance = 1.0
	verificar_igual(sim.impedimento_recluta(cuartel, tiradores), Impedimento.NINGUNO, "terminada sí")
	for i in cuartel.datos.recluta.size():
		verificar_igual(sim.impedimento_recluta(cuartel, i), Impedimento.SOLO_EN_PELOTON, "nadie se pide solo")
	for i in Simulacion.TROPAS_MAXIMAS - Edificio.COLA_MAXIMA * 4:
		sim.crear_unidad(FUSILERO, 0, Vector2(30, 30))
	verificar_igual(sim.impedimento_recluta(cuartel, tiradores), Impedimento.MUCHAS_TROPAS, "hay un máximo")
	sim.economia.suministros[1] = 10
	verificar_igual(sim.impedimento_recluta(sim.nucleo(1), 1), Impedimento.SIN_SUMINISTROS, "sin dinero")


func prueba_si_cae_el_edificio_se_pierde_la_cola() -> void:
	var sim := _campo()
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(14, 28))
	sim.ordenar(Orden.reclutar(0, cuartel.id, cuartel.datos.recluta.size()))
	sim.avanzar()
	verificar_igual(sim.tropas(0), 4, "cuentan desde que se pide")
	cuartel.vida = 0.0
	_segundos(sim, 20.0)
	verificar_igual(sim.unidades.size(), 0, "nadie sale de unas ruinas")
	verificar_igual(sim.tropas(0), 0, "y deja de contar")


func prueba_el_comandante_levanta_su_economia() -> void:
	var sim := _campo()
	for lugar: Vector2 in [Vector2(55.5, 12.5), Vector2(24.5, 47.5)]:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(66.5, 25.5 + i * 2))
	var comandante := Comandante.new(1, sim.mapa, 3)
	var minimo := 0
	for i in 200 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
		minimo = mini(minimo, sim.economia.suministros[1])
	verificar_igual(sim.economia.puntos[0].bando, 1, "toma el punto de su lado")
	verificar(sim.edificios.any(func(e: Edificio) -> bool:
		return e.bando == 1 and e.datos == CUARTEL and e.terminado()), "construye un cuartel")
	verificar(_de(sim, 1).size() >= 6, "y recluta: %d" % _de(sim, 1).size())
	verificar(_de(sim, 1).any(func(u: Unidad) -> bool: return u.datos != FUSILERO), "de varios tipos")
	verificar_igual(minimo, 0, "sin endeudarse")
	verificar_igual(sim.unidades.size(), _de(sim, 1).size(), "sin tocar al otro bando")


func prueba_el_comandante_se_repone_sin_soldados() -> void:
	var sim := _campo()
	sim.crear_unidad(FUSILERO, 0, Vector2(2.5, 2.5))
	var comandante := Comandante.new(1, sim.mapa, 3)
	for i in 30 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
	verificar(_de(sim, 1).size() > 0, "recluta aunque empiece de cero")
	verificar(sim.desenlace.is_empty(), "y la partida sigue")


func prueba_una_escuadra_sale_completa_y_junta() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 2000
	var cuartel := sim.crear_edificio(CUARTEL, 0, Vector2i(14, 28))
	var asalto := cuartel.datos.recluta.size() + 1
	var suyos := cuartel.datos.miembros_de(asalto)
	verificar(suyos.size() == 5 and cuartel.datos.costo_de(asalto) < 50 * 3 + 90 + 80, "juntos cuestan menos: %d" % cuartel.datos.costo_de(asalto))
	sim.ordenar(Orden.reunir(0, cuartel.id, Vector2(35, 30)))
	sim.ordenar(Orden.reclutar(0, cuartel.id, asalto))
	sim.avanzar()
	verificar_igual(sim.tropas(0), 5, "cuentan todos desde que se piden")
	_segundos(sim, cuartel.datos.duracion_de(asalto) - 1.0)
	verificar_igual(sim.unidades.size(), 0, "nadie sale antes")
	_segundos(sim, 1.5)
	verificar_igual(sim.unidades.size(), 5, "y salen a la vez")
	var primera := sim.unidades[0].escuadra
	verificar(primera != 0 and sim.unidades.all(func(u: Unidad) -> bool: return u.escuadra == primera), "son una escuadra")
	_segundos(sim, 20.0)
	for unidad in sim.unidades:
		verificar(unidad.posicion.distance_to(Vector2(35, 30)) < 5.0, "van juntos a la reunión")


func prueba_una_escuadra_se_cancela_y_respeta_el_maximo() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 1000
	var puesto := sim.nucleo(0)
	sim.ordenar(Orden.reclutar(0, puesto.id, 1))
	sim.ordenar(Orden.cancelar_recluta(0, puesto.id))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 1000, "se devuelve entera")
	for i in Simulacion.TROPAS_MAXIMAS - 3:
		sim.crear_unidad(FUSILERO, 0, Vector2(30, 30))
	verificar_igual(sim.impedimento_recluta(puesto, 1), Impedimento.MUCHAS_TROPAS, "cuatro ya no caben")


func prueba_las_escuadras_de_los_dos_ejercitos() -> void:
	for faccion: DatosFaccion in [load("res://datos/facciones/guardia_litoral.tres"), load("res://datos/facciones/mando_interior.tres")]:
		var vistas := 0
		var de_aqui: Array[DatosUnidad] = []
		for edificio: DatosEdificio in faccion.edificios + [faccion.puesto]:
			de_aqui.append_array(edificio.recluta)
			for cual in edificio.recluta.size():
				verificar(edificio.recluta[cual].es_vehiculo or edificio.escuadras.any(func(e: DatosEscuadra) -> bool:
					return edificio.recluta[cual] in e.miembros), "%s viene en algún pelotón de %s" % [edificio.recluta[cual].nombre, edificio.nombre])
		for edificio: DatosEdificio in faccion.edificios + [faccion.puesto]:
			for escuadra in edificio.escuadras:
				vistas += 1
				var suma := 0
				for miembro in escuadra.miembros:
					suma += miembro.costo
					verificar(miembro in de_aqui, "%s: %s se recluta ahí" % [escuadra.nombre, miembro.nombre])
				verificar(escuadra.miembros.size() > 1 and escuadra.costo() < suma, "%s sale más barata" % escuadra.nombre)
		verificar_igual(vistas, 13, faccion.nombre)
