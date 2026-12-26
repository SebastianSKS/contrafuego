extends Caso
## Lo que hacen los soldados por su cuenta: DISENO.md, "Iniciativa".

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")


## 90 x 60. "muros": {x: [desde, hasta]} de muro bajo; "altos", de muro alto.
func _campo(muros := {}, altos := {}) -> Simulacion:
	return Simulacion.new(_mapa(muros, altos))


func _mapa(muros: Dictionary, altos: Dictionary) -> MapaSim:
	var datos := DatosMapa.new()
	for y in 60:
		var fila := ""
		for x in 90:
			var celda := "."
			if muros.has(x) and y >= muros[x][0] and y <= muros[x][1]:
				celda = "+"
			if altos.has(x) and y >= altos[x][0] and y <= altos[x][1]:
				celda = "#"
			fila += celda
		datos.filas.append(fila)
	return MapaSim.desde_datos(datos)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


## No dispara y no muere: solo se deja ver.
func _mudo(sim: Simulacion, bando: int, lugar: Vector2) -> Unidad:
	var unidad := sim.crear_unidad(FUSILERO, bando, lugar)
	unidad.listo_en = 1000000
	return unidad


## Uno pelea contra un enemigo; otro, a 13 m, no alcanza a verlo por el muro alto.
func _pelea() -> Array:
	var sim := _campo({36: [24, 34]}, {33: [36, 50]})
	var pelea := _mudo(sim, 0, Vector2(35.5, 26.5))
	var otro := _mudo(sim, 0, Vector2(31.5, 38.5))
	var enemigo := _mudo(sim, 1, Vector2(60.5, 29.5))
	return [sim, pelea, otro, enemigo]


func prueba_apoya_a_un_companero_y_vuelve() -> void:
	var p := _pelea()
	var sim: Simulacion = p[0]
	var otro: Unidad = p[2]
	var ancla := otro.ancla
	_segundos(sim, 1.0)
	verificar(p[1].objetivo == p[3].id, "el primero tiene blanco")
	var apoyo := false
	for i in 200:
		sim.avanzar()
		apoyo = apoyo or otro.iniciativa == Iniciativa.APOYA
		verificar(otro.posicion.distance_to(ancla) <= Iniciativa.RADIO + 0.5, "sin alejarse de más")
	verificar(apoyo, "va a apoyarlo")
	verificar_igual(otro.objetivo, p[3].id, "y ya le apunta")
	verificar(sim.mapa.proteccion(otro.posicion, p[3].posicion) >= 0.5, "desde una cobertura")
	sim.ordenar(Orden.mover(1, [p[3].id], Vector2(88.5, 2.5)))
	_segundos(sim, 40.0)
	verificar_igual(otro.iniciativa, 0, "al terminar")
	verificar(otro.posicion.distance_to(ancla) <= IASoldado.RADIO, "vuelve a su puesto: %s" % otro.posicion)


func prueba_ni_quien_mantiene_ni_un_medico_van() -> void:
	var p := _pelea()
	var sim: Simulacion = p[0]
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(30.5, 38.5))
	sim.ordenar(Orden.mantener(0, [p[2].id]))
	for i in 200:
		sim.avanzar()
		verificar(p[2].iniciativa == 0 and medico.iniciativa == 0, "se quedan")
	verificar(p[2].posicion.distance_to(Vector2(31.5, 38.5)) < 0.1, "sin dar un paso")


func prueba_cualquier_orden_cancela_la_iniciativa() -> void:
	for orden: String in ["mover", "avanzar", "alto", "mantener"]:
		var p := _pelea()
		var sim: Simulacion = p[0]
		var otro: Unidad = p[2]
		for i in 200:
			if not (otro.iniciativa and otro.se_mueve()):
				sim.avanzar()
		verificar(otro.iniciativa != 0, "%s: iba por su cuenta" % orden)
		match orden:
			"mover":
				sim.ordenar(Orden.mover(0, [otro.id], Vector2(5.5, 55.5)))
			"avanzar":
				sim.ordenar(Orden.avanzar(0, [otro.id], Vector2(5.5, 55.5)))
			"alto":
				sim.ordenar(Orden.alto(0, [otro.id]))
			"mantener":
				sim.ordenar(Orden.mantener(0, [otro.id]))
		sim.avanzar()
		verificar_igual(otro.iniciativa, 0, "%s: la deja en el mismo tick" % orden)
		if orden == "mantener":
			var donde := otro.posicion
			_segundos(sim, 5.0)
			verificar_igual(otro.posicion, donde, "y no se mueve más")
		elif orden != "alto":
			_segundos(sim, 30.0)
			verificar(otro.posicion.distance_to(Vector2(5.5, 55.5)) <= 5.0, "%s: y llega" % orden)


func prueba_flanquea_a_quien_esta_cubierto() -> void:
	# El enemigo está tras un muro que lo tapa de frente, no por el costado.
	var muros := {36: [18, 28], 52: [30, 34]}
	for x in range(41, 47):
		muros[x] = [13, 13]
	var sim := _campo(muros)
	var suyos: Array[Unidad] = []
	for y: float in [20.5, 22.5, 24.5, 26.5]:
		suyos.append(_mudo(sim, 0, Vector2(35.5, y)))
	var enemigo := _mudo(sim, 1, Vector2(53.5, 32.5))
	sim.ordenar(Orden.mantener(1, [enemigo.id]))
	var a_la_vez := 0
	var tira_de_lado := false
	for i in 600:
		sim.avanzar()
		var van := suyos.filter(func(u: Unidad) -> bool: return u.iniciativa == Iniciativa.FLANQUEA)
		a_la_vez = maxi(a_la_vez, van.size())
		for unidad: Unidad in van:
			tira_de_lado = tira_de_lado or (not unidad.se_mueve() and unidad.objetivo == enemigo.id \
				and sim.mapa.proteccion(enemigo.posicion, unidad.posicion) == 0.0)
	verificar_igual(a_la_vez, 1, "va uno solo; los demás lo entretienen")
	verificar(tira_de_lado, "y le tira por donde el muro no lo tapa")


func prueba_malherido_se_repliega_y_sano_no() -> void:
	for sano: bool in [false, true]:
		var sim := _campo({}, {25: [24, 30]})
		var unidad := _mudo(sim, 0, Vector2(30.5, 27.5))
		var enemigo := _mudo(sim, 1, Vector2(60.5, 27.5))
		sim.ordenar(Orden.mantener(1, [enemigo.id]))
		_segundos(sim, 1.0)
		if not sano:
			unidad.vida = FUSILERO.vida * 0.3
		for i in 120:
			unidad.bajo_fuego_en = sim.tick
			unidad.supresion = 0.2
			sim.avanzar()
		if sano:
			verificar_igual(unidad.iniciativa, 0, "sano, aguanta")
		else:
			verificar_igual(unidad.iniciativa, Iniciativa.SE_REPLIEGA, "malherido, se repliega")
			verificar(not sim.mapa.vista_libre(enemigo.posicion, unidad.posicion), "a donde no lo ven")
			sim.ordenar(Orden.mover(0, [unidad.id], Vector2(45.5, 40.5)))
			_segundos(sim, 12.0)
			verificar(unidad.posicion.distance_to(Vector2(45.5, 40.5)) <= 5.0, "pero si se le ordena, va")


func prueba_guardar_a_medio_camino() -> void:
	var p := _pelea()
	var sim: Simulacion = p[0]
	for i in 200:
		if not (p[2].iniciativa and p[2].se_mueve()):
			sim.avanzar()
	verificar(p[2].iniciativa != 0, "va de camino")
	var bytes: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var copia := EstadoPartida.restaurar(bytes, _mapa({36: [24, 34]}, {33: [36, 50]}))
	verificar_igual(copia.huella(), sim.huella(), "la misma huella")
	for i in 400:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
