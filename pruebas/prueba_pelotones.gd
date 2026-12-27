extends Caso
## Junto a un hospital, un pelotón se cura y se le reponen los que le faltan.

const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const ASALTO := preload("res://datos/escuadras/asalto.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const CERCA := Vector2(30, 30)
const LEJOS := Vector2(55, 30)


## Un hospital terminado y un pelotón de asalto formado en ese lugar.
func _campo(donde: Vector2) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(80))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 1)
	sim.crear_edificio(PUESTO, 0, Vector2i(3, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(73, 28))
	sim.crear_edificio(HOSPITAL, 0, Vector2i(20, 28))
	sim.economia.suministros[0] = 1000
	var ids: PackedInt32Array = []
	for i in ASALTO.miembros.size():
		ids.append(sim.crear_unidad(ASALTO.miembros[i], 0, donde + Vector2(0, i * 1.2 - 2.4)).id)
	sim.agrupar(ids)
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _mata(sim: Simulacion, cual: int) -> void:
	var quien := sim.unidades[cual]
	sim.sanidad.derribar(sim, quien)
	sim._por_id.erase(quien.id)
	sim.unidades.remove_at(cual)
	sim.heridos.erase(quien)


func _tipos(sim: Simulacion) -> Array:
	var nombres := sim.unidades.map(func(u: Unidad) -> String: return u.datos.nombre)
	nombres.sort()
	return nombres


func prueba_junto_al_hospital_se_reponen_uno_por_uno_y_se_curan() -> void:
	var sim := _campo(CERCA)
	var completos := _tipos(sim)
	var numero := sim.unidades[0].escuadra
	_mata(sim, 4)
	_mata(sim, 0)
	sim.unidades[0].vida = 10.0
	verificar_igual(sim.pelotones.faltan(sim, numero).size(), 2, "le faltan un fusilero y el médico")
	var cambios: Array[int] = [sim.unidades.size()]
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if sim.unidades.size() != cambios[-1]:
			cambios.append(sim.unidades.size())
	verificar_igual(cambios, [3, 4, 5], "llegan de uno en uno, y no más")
	verificar_igual(_tipos(sim), completos, "vuelve a ser el mismo pelotón")
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.escuadra == numero), "y quedan en él")
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.posicion.distance_to(CERCA) < 6.0), "a su lado")
	verificar_igual(sim.unidades[0].vida, FUSILERO.vida, "el lastimado se curó solo")
	verificar_igual(-sim.economia.cuentas[0].tropas, Pelotones.precio(FUSILERO) + Pelotones.precio(ASALTO.miembros[4]), "se paga cada uno")


func prueba_lejos_bajo_fuego_o_sin_dinero_nadie_llega() -> void:
	var lejos := _campo(LEJOS)
	_mata(lejos, 0)
	_segundos(lejos, 20.0)
	verificar_igual(lejos.unidades.size(), 4, "lejos no llega nadie")
	var pobre := _campo(CERCA)
	_mata(pobre, 0)
	pobre.economia.suministros[0] = -500
	_segundos(pobre, 20.0)
	verificar_igual(pobre.unidades.size(), 4, "sin dinero tampoco")
	var atacado := _campo(CERCA)
	_mata(atacado, 0)
	for i in 20:
		atacado.unidades[1].bajo_fuego_en = atacado.tick
		_segundos(atacado, 1.0)
	verificar_igual(atacado.unidades.size(), 4, "ni mientras les tiran")
	var lleno := _campo(CERCA)
	_mata(lleno, 0)
	for i in Simulacion.TROPAS_MAXIMAS - 4:
		lleno.crear_unidad(FUSILERO, 0, Vector2(10 + i % 10, 5 + i / 10))
	_segundos(lleno, 20.0)
	verificar_igual(lleno.tropas(0), Simulacion.TROPAS_MAXIMAS, "ni por encima del tope")


func prueba_si_se_van_antes_se_devuelve_lo_pagado() -> void:
	var sim := _campo(CERCA)
	_mata(sim, 0)
	_segundos(sim, 2.0)
	var hospital := sim.edificios[2]
	verificar(hospital.repone != 0 and hospital.avance_recluta > 0.0, "ya lo prepara")
	verificar_igual(sim.tropas(0), 5, "y cuenta para el tope")
	for unidad in sim.unidades:
		unidad.posicion = LEJOS + Vector2(0, unidad.id)
	_segundos(sim, 2.0)
	verificar(hospital.repone == 0 and hospital.avance_recluta == 0.0, "lo deja")
	verificar_igual(sim.economia.cuentas[0].tropas, 0, "y devuelve el dinero")


func prueba_partir_un_peloton_no_regala_soldados() -> void:
	var sim := _campo(CERCA)
	var numero := sim.unidades[0].escuadra
	sim.ordenar(Orden.hacer_escuadra(0, [sim.unidades[0].id, sim.unidades[1].id]))
	sim.avanzar()
	var otro := sim.unidades[0].escuadra
	verificar(otro != numero and sim.pelotones.lista[otro].size() == 2 and sim.pelotones.lista[numero].size() == 3, "cada quien con los suyos")
	_segundos(sim, 15.0)
	verificar_igual(sim.unidades.size(), 5, "a ninguno le falta nadie")
	_mata(sim, 0)
	_segundos(sim, 15.0)
	verificar_igual(sim.unidades.filter(func(u: Unidad) -> bool: return u.escuadra == otro).size(), 2, "y cada uno se repone aparte")


func prueba_guardada_a_medio_reponer_sigue_igual_y_las_viejas_abren() -> void:
	var sim := _campo(CERCA)
	_mata(sim, 0)
	_segundos(sim, 2.0)
	var guardada := EstadoPartida.guardar(sim)
	var mapa := DatosMapa.new()
	for y in 60:
		mapa.filas.append(".".repeat(80))
	var copia := EstadoPartida.restaurar(guardada, MapaSim.desde_datos(mapa))
	verificar_igual(copia.huella(), sim.huella(), "es la misma")
	_segundos(sim, 15.0)
	_segundos(copia, 15.0)
	verificar(copia.huella() == sim.huella() and copia.unidades.size() == 5, "y llega el que faltaba")
	guardada.erase("pelotones")
	var vieja := EstadoPartida.restaurar(guardada, MapaSim.desde_datos(mapa))
	verificar_igual(vieja.pelotones.lista[vieja.unidades[0].escuadra].size(), 4, "en una anterior, cada pelotón queda como estaba")
	_segundos(vieja, 5.0)


func prueba_la_computadora_lleva_a_los_incompletos() -> void:
	var sim := _campo(Vector2(12, 45))
	_mata(sim, 0)
	var comandante := Comandante.new(0, sim.mapa, 3)
	comandante._atender_heridos(sim, sim.unidades.duplicate())
	_segundos(sim, 40.0)
	verificar_igual(sim.unidades.size(), 5, "van, y vuelven a estar completos")
