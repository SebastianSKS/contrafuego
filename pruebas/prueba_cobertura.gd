extends Caso
## Cobertura con dirección, flanqueo y supresión.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const COLUMNA := 40


## Campo de 80 x 80 con una pared vertical en x = 40, entre las filas 35 y 44.
func _campo(pared := ".", semilla := 1) -> Simulacion:
	var filas: PackedStringArray = []
	for y in 80:
		filas.append(".".repeat(COLUMNA) + (pared if y >= 35 and y < 45 else ".") + ".".repeat(39))
	var datos := DatosMapa.new()
	datos.filas = filas
	return Simulacion.new(MapaSim.desde_datos(datos), semilla)


func _duro(datos: DatosUnidad, alcance := 0.0) -> DatosUnidad:
	var copia: DatosUnidad = datos.duplicate()
	copia.vida = 1000000.0
	if alcance > 0.0:
		copia.arma = copia.arma.duplicate()
		copia.arma.alcance = alcance
	return copia


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_protege_solo_el_lado_que_tapa() -> void:
	for simbolo: String in ["+", "#"]:
		var mapa := _campo(simbolo).mapa
		var cubierto: float = 0.5 if simbolo == "+" else 0.75
		var lugar := Vector2(41.5, 40.5)
		for caso: Array in [[180, cubierto], [125, cubierto], [235, cubierto],
				[90, 0.0], [270, 0.0], [0, 0.0], [45, 0.0], [115, 0.0]]:
			var tirador := lugar + Vector2.from_angle(deg_to_rad(caso[0])) * 15.0
			verificar_igual(mapa.proteccion(lugar, tirador), caso[1],
				"'%s' contra un tirador a %d°" % [simbolo, caso[0]])
		verificar_igual(mapa.proteccion(lugar, lugar + Vector2(-1.8, 0)), 0.0, "a quemarropa no protege")
		verificar_igual(mapa.proteccion(Vector2(43.5, 40.5), Vector2(20, 40.5)), 0.0,
			"a dos pasos del muro no protege")


## Fracción de disparos que aciertan a un blanco quieto tras el muro.
func _aciertos(pared: String, desde: Vector2) -> float:
	var sim := _campo(pared)
	var blanco := sim.crear_unidad(_duro(FUSILERO, 1.0), 1, Vector2(41, 40))
	var tirador := sim.crear_unidad(_duro(FUSILERO), 0, desde)
	var disparos := 0
	for i in 500 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			disparos += int(evento.tipo == Simulacion.Evento.DISPARO and evento.id == tirador.id)
	return (blanco.datos.vida - blanco.vida) / (FUSILERO.arma.dano * FUSILERO.arma.contra_gente) / maxi(disparos, 1)


func prueba_el_muro_bajo_quita_la_mitad_de_impactos_solo_de_frente() -> void:
	var abierto := _aciertos(".", Vector2(26, 40))
	var de_frente := _aciertos("+", Vector2(26, 40))
	var de_lado := _aciertos("+", Vector2(41, 25))
	verificar(abierto > 0.2, "en campo abierto acierta %.3f" % abierto)
	verificar(absf(de_frente / abierto - 0.5) < 0.08, "de frente: %.2f de lo normal" % (de_frente / abierto))
	verificar(absf(de_lado / abierto - 1.0) < 0.12, "de lado: %.2f de lo normal" % (de_lado / abierto))


func prueba_caminando_no_hay_cobertura() -> void:
	var sim := _campo("+")
	var unidad := sim.crear_unidad(FUSILERO, 1, Vector2(41, 36))
	var combate := sim.combate
	combate._sim = sim
	verificar_igual(combate.cubierta_contra(unidad, Vector2(20, 36.5)), 0.5, "quieto")
	sim.movimiento.ir_a(unidad, Vector2(41.5, 43.5))
	verificar_igual(combate.cubierta_contra(unidad, Vector2(20, 36.5)), 0.0, "caminando")
	combate._sim = null


## Cinco atacantes contra cuatro defensores tras el muro. Devuelve si ganan.
func _asalto(semilla: int, flanco: bool) -> bool:
	var sim := _campo("+", semilla)
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(41, 38 + i))
	for i in 5:
		# A 15 m del centro de los defensores en los dos casos.
		sim.crear_unidad(FUSILERO, 0, Vector2(39 + i, 25) if flanco else Vector2(26, 38 + i))
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		var quedan := [0, 0]
		for unidad in sim.unidades:
			quedan[unidad.bando] += 1
		if quedan[1] == 0:
			return true
		if quedan[0] == 0:
			return false
	return false


func prueba_flanquear_cambia_el_resultado() -> void:
	const PARTIDAS := 160
	var resultados: Array[Vector2i] = []
	resultados.resize(PARTIDAS)
	var tarea := WorkerThreadPool.add_group_task(func(i: int) -> void:
		resultados[i] = Vector2i(int(_asalto(i + 1, false)), int(_asalto(i + 1, true))), PARTIDAS)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var suma := Vector2i.ZERO
	for resultado in resultados:
		suma += resultado
	var de_frente := 100.0 * suma.x / PARTIDAS
	var por_flanco := 100.0 * suma.y / PARTIDAS
	print("         5 contra 4 tras un muro: de frente gana %.0f %%, por el flanco %.0f %%"
		% [de_frente, por_flanco])
	verificar(por_flanco - de_frente >= 30.0, "flanquear sube la victoria de %.0f a %.0f %%"
		% [de_frente, por_flanco])


func prueba_la_ametralladora_suprime_y_luego_se_pasa() -> void:
	var sim := _campo()
	var victima := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(50, 40))
	var companero := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(51, 40))
	var lejano := sim.crear_unidad(_duro(FUSILERO), 1, Vector2(50, 60))
	var tirador := sim.crear_unidad(_duro(AMETRALLADOR), 0, Vector2(30, 40))
	var normal := sim.combate.probabilidad(victima, 15.0)
	_segundos(sim, 12.0)
	verificar(victima.esta_suprimida(), "suprimido: %.2f" % victima.supresion)
	verificar(companero.supresion > 0.2, "también a quien está al lado: %.2f" % companero.supresion)
	verificar_igual(lejano.supresion, 0.0, "a 20 m no le afecta")
	verificar(sim.combate.probabilidad(victima, 15.0) < normal * 0.75, "apunta peor")
	verificar(victima.velocidad() < FUSILERO.velocidad * 0.85, "va más lento")
	tirador.vida = 0.0
	_segundos(sim, 6.0)
	verificar_igual(victima.supresion, 0.0, "se repone al cesar el fuego")
	verificar_igual(victima.velocidad(), FUSILERO.velocidad, "y recupera su velocidad")


func prueba_el_fuego_propio_no_suprime() -> void:
	var sim := _campo()
	sim.crear_unidad(_duro(AMETRALLADOR), 0, Vector2(30, 40))
	var amigo := sim.crear_unidad(_duro(FUSILERO, 1.0), 0, Vector2(49, 40))
	var blanco := sim.crear_unidad(_duro(FUSILERO, 0.5), 1, Vector2(50, 40))
	_segundos(sim, 10.0)
	verificar(blanco.supresion > 0.5, "el blanco sí queda suprimido")
	verificar_igual(amigo.supresion, 0.0, "supresión del amigo junto al blanco")


func prueba_se_avisa_solo_cuando_lo_flanquean() -> void:
	for flanco: bool in [false, true]:
		var sim := _campo("+")
		var blanco := sim.crear_unidad(_duro(FUSILERO, 1.0), 1, Vector2(41, 40))
		sim.crear_unidad(_duro(FUSILERO), 0, Vector2(41, 25) if flanco else Vector2(26, 40))
		_segundos(sim, 5.0)
		verificar_igual(blanco.flanqueada_hasta >= sim.tick, flanco, "aviso con flanco = %s" % flanco)
