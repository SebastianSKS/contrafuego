extends Caso
## Tirador y operador de dron: DISENO.md, sección 6.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const TIRADOR := preload("res://datos/unidades/tirador.tres")
const OPERADOR := preload("res://datos/unidades/operador_dron.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const Evento := Simulacion.Evento


func _campo(muro := "") -> Simulacion:
	var datos := DatosMapa.new()
	for y in 50:
		var fila := ".".repeat(140)
		if muro and y > 2 and y < 47:
			fila = fila.substr(0, 40) + muro + fila.substr(41)
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos))


## Fusilero que no se muere ni dispara: solo mira y recibe.
func _blanco(de: DatosUnidad = FUSILERO, vida := 100000.0) -> DatosUnidad:
	var datos: DatosUnidad = de.duplicate()
	datos.arma = de.arma.duplicate()
	datos.arma.alcance = 0.1
	datos.vida = vida
	return datos


func _segundos(sim: Simulacion, cuantos: float) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		eventos.append_array(sim.eventos)
	return eventos


func _cuantos(eventos: Array[Dictionary], tipo: Evento) -> int:
	return eventos.filter(func(e: Dictionary) -> bool: return e.tipo == tipo).size()


func prueba_el_tirador_ve_y_pega_mas_lejos_que_nadie() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(TIRADOR, 0, Vector2(20.5, 20.5))
	var victima := sim.crear_unidad(FUSILERO, 1, Vector2(76.5, 20.5))
	_segundos(sim, 1.0)
	verificar(sim.es_visible(victima), "lo ve a 56 m")
	_segundos(sim, 40.0)
	verificar(sim.unidad(victima.id) == null, "y lo derriba")
	verificar_igual(tirador.vida, TIRADOR.vida, "sin recibir un tiro")


func prueba_quieto_y_callado_solo_se_ve_de_cerca() -> void:
	var sim := _campo()
	var oculto: DatosUnidad = _blanco(TIRADOR)
	var tirador := sim.crear_unidad(oculto, 0, Vector2(20.5, 20.5))
	var cerca := sim.crear_unidad(_blanco(), 1, Vector2(45.5, 20.5))
	_segundos(sim, 3.0)
	verificar(not sim.es_visible(tirador), "a 25 m no lo ven")
	sim.ordenar(Orden.mover(0, [tirador.id], Vector2(20.5, 25.5)))
	_segundos(sim, 0.7)
	verificar(sim.es_visible(tirador), "caminando sí")
	_segundos(sim, 4.0)
	verificar(not sim.es_visible(tirador), "se detiene y se pierde")
	sim.ordenar(Orden.mover(1, [cerca.id], Vector2(35.5, 25.5)))
	_segundos(sim, 6.0)
	verificar(sim.es_visible(tirador), "a 15 m lo descubren")


func prueba_disparar_lo_delata() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(TIRADOR, 0, Vector2(20.5, 20.5))
	var victima := sim.crear_unidad(_blanco(), 1, Vector2(72.5, 20.5))
	var disparo := false
	for i in 40:
		if _cuantos(_segundos(sim, 0.05), Evento.DISPARO):
			disparo = true
			break
		verificar(not sim.es_visible(tirador), "antes de disparar no lo ven")
	verificar(disparo and sim.es_visible(tirador), "al disparar lo ven aunque esté a 52 m")
	# Ya sin blanco, se vuelve a perder.
	victima.vida = 0.0
	_segundos(sim, 2.5)
	verificar(sim.es_visible(tirador), "sigue delatado casi 3 segundos")
	_segundos(sim, 1.0)
	verificar(not sim.es_visible(tirador), "y luego lo pierden")


func prueba_no_dispara_caminando_y_apenas_dana_un_blindado() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(TIRADOR, 0, Vector2(20.5, 20.5))
	var blindado := sim.crear_unidad(_blanco(BLINDADO, 600.0), 1, Vector2(70.5, 20.5))
	sim.ordenar(Orden.mover(0, [tirador.id], Vector2(20.5, 44.5)))
	verificar_igual(_cuantos(_segundos(sim, 5.0), Evento.DISPARO), 0, "obedece y no se detiene a tirar")
	_segundos(sim, 32.0)
	verificar(blindado.vida > 400.0, "en medio minuto le quita poco: queda en %.0f" % blindado.vida)


func prueba_el_dron_vigila_por_encima_de_los_muros() -> void:
	var sim := _campo("#")
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	var espiado := sim.crear_unidad(_blanco(TIRADOR), 1, Vector2(70.5, 20.5))
	_segundos(sim, 2.0)
	verificar(not sim.es_visible(espiado), "tras el muro no se ve nada")
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(60.5, 20.5)))
	_segundos(sim, 5.0)
	verificar(sim.drones.size() == 1 and sim.drones[0].posicion.distance_to(Vector2(60.5, 20.5)) < 1.0, "llega")
	verificar(sim.es_visible(espiado), "y descubre hasta a un tirador escondido")
	_segundos(sim, 39.0)
	verificar(sim.drones.size() == 1 and not sim.drones[0].regresa, "aguanta 45 segundos")
	_segundos(sim, 5.5)
	verificar(sim.drones.is_empty() and operador.dron == 0, "y regresa solo")
	verificar(not Vuelo.disponible(sim, operador), "hay que cambiarle la batería")
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(60.5, 20.5)))
	_segundos(sim, 1.0)
	verificar(sim.drones.is_empty(), "antes de tiempo no despega")
	_segundos(sim, 15.0)
	verificar(Vuelo.disponible(sim, operador), "en 15 segundos está listo")


func prueba_el_dron_no_pasa_de_su_alcance() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(130.5, 20.5)))
	_segundos(sim, 9.0)
	verificar(absf(sim.drones[0].posicion.x - 90.5) < 1.0, "se queda a 70 m: %s" % sim.drones[0].posicion)
	sim.ordenar(Orden.mover(0, [operador.id], Vector2(5.5, 20.5)))
	_segundos(sim, 3.0)
	verificar(sim.drones.is_empty() or sim.drones[0].regresa, "si el operador se aleja, vuelve")


func prueba_el_dron_se_estrella_y_su_operador_gana_experiencia() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	var lejano := sim.crear_unidad(_blanco(FUSILERO, 100.0), 1, Vector2(70.5, 20.5))
	var vecino := sim.crear_unidad(_blanco(FUSILERO, 100.0), 1, Vector2(70.5, 22.5))
	sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, lejano.id))
	_segundos(sim, 1.0)
	verificar(sim.drones.is_empty(), "contra quien no se ve, no va")
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(60.5, 20.5)))
	_segundos(sim, 4.0)
	sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, lejano.id))
	var eventos := _segundos(sim, 2.0)
	verificar_igual(_cuantos(eventos, Evento.DRON_ESTALLA), 1, "se estrella")
	verificar(sim.unidad(lejano.id) == null, "lo mata")
	verificar(vecino.vida < 60.0 and vecino.vida > 20.0, "y alcanza al de al lado: %.0f" % vecino.vida)
	verificar(operador.experiencia > 0.0 and operador.derribados == 1, "cuenta para el operador")
	_segundos(sim, 30.0)
	verificar(not Vuelo.disponible(sim, operador), "armar otro tarda más")
	_segundos(sim, 15.0)
	verificar(Vuelo.disponible(sim, operador), "45 segundos")


func prueba_dos_drones_acaban_con_un_blindado() -> void:
	# El primero lo hace soltar humo. Lo salva del segundo solo mientras dura.
	for espera: float in [0.0, 13.0]:
		var sim := _campo()
		var blindado := sim.crear_unidad(_blanco(BLINDADO, BLINDADO.vida), 1, Vector2(50.5, 20.5))
		for y: float in [20.5, 24.5]:
			var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, y))
			_segundos(sim, 1.0)
			sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, blindado.id))
			_segundos(sim, 4.0)
			if y == 20.5:
				verificar(blindado.vida <= BLINDADO.vida * 0.5 and sim.humos.size() == 1, "el primero le quita la mitad y suelta humo")
				_segundos(sim, espera)
		verificar_igual(sim.unidad(blindado.id) == null, espera > 0.0, "dos bastan, si el segundo espera a que se disipe")


## La respuesta: a un grupo es difícil llegarle y a uno solo, fácil.
func prueba_un_grupo_derriba_drones_y_un_soldado_solo_casi_nunca() -> void:
	var solo := _llegan(1)
	var grupo := _llegan(8)
	verificar(solo >= 16, "contra uno llegan %d de 20" % solo)
	verificar(grupo <= 8, "contra ocho llegan %d de 20" % grupo)


func _llegan(cuantos: int) -> int:
	var llegan := 0
	for intento in 20:
		var datos := DatosMapa.new()
		for y in 50:
			datos.filas.append(".".repeat(140))
		var sim := Simulacion.new(MapaSim.desde_datos(datos), 100 + intento)
		var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
		var primero: Unidad = null
		for i in cuantos:
			var unidad := sim.crear_unidad(FUSILERO, 1, Vector2(70.5 + i % 2 * 3, 14.5 + i * 2))
			if primero == null or i == cuantos / 2:
				primero = unidad
		sim.ordenar(Orden.dron(0, [operador.id], primero.posicion - Vector2(35.0, 0.0)))
		_segundos(sim, 1.5)
		primero.visto_hasta = sim.tick + 1000
		sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, primero.id))
		llegan += _cuantos(_segundos(sim, 6.0), Evento.DRON_ESTALLA)
	return llegan


func prueba_si_cae_el_operador_cae_el_dron() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(40.5, 20.5)))
	_segundos(sim, 2.0)
	operador.vida = 0.0
	verificar_igual(_cuantos(_segundos(sim, 0.2), Evento.DRON_CAE), 1, "cae")
	verificar(sim.drones.is_empty(), "y ya no está")


func prueba_pilotando_no_dispara_pero_obedece() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	var enemigo := sim.crear_unidad(_blanco(), 1, Vector2(30.5, 20.5))
	verificar(_cuantos(_segundos(sim, 3.0), Evento.DISPARO) > 0, "sin dron usa la pistola")
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(60.5, 30.5)))
	sim.avanzar()
	verificar_igual(_cuantos(_segundos(sim, 5.0), Evento.DISPARO), 0, "con el dron en el aire, no")
	sim.ordenar(Orden.mover(0, [operador.id], Vector2(20.5, 30.5)))
	_segundos(sim, 5.0)
	verificar(operador.posicion.distance_to(Vector2(20.5, 30.5)) < 1.0, "camina mientras lo maneja")
	verificar(sim.drones.size() == 1 and enemigo.vida > 0.0, "sin perderlo")


func prueba_un_grupo_que_avanza_no_se_detiene_por_un_dron() -> void:
	var sim := _campo()
	var caminante := sim.crear_unidad(FUSILERO, 0, Vector2(20.5, 20.5))
	var operador := sim.crear_unidad(OPERADOR, 1, Vector2(85.5, 45.5))
	sim.ordenar(Orden.dron(1, [operador.id], Vector2(40.5, 20.5)))
	_segundos(sim, 4.0)
	sim.ordenar(Orden.avanzar(0, [caminante.id], Vector2(45.5, 20.5)))
	var eventos := _segundos(sim, 10.0)
	verificar(_cuantos(eventos, Evento.DISPARO) > 0, "le tira")
	verificar(caminante.posicion.x > 44.0, "y sigue su camino: %s" % caminante.posicion)


func prueba_la_interferencia_devuelve_al_que_vigila() -> void:
	var sim := _campo()
	var base := sim.crear_edificio(PUESTO, 1, Vector2i(60, 22))
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 24.5))
	sim.ordenar(Orden.dron(0, [operador.id], base.centro()))
	var eventos := _segundos(sim, 3.5)
	verificar_igual(_cuantos(eventos, Evento.DRON_SIN_SENAL), 1, "pierde la señal")
	verificar(base.descubierto, "pero alcanzó a ver la base")
	eventos = _segundos(sim, 8.0)
	verificar_igual([_cuantos(eventos, Evento.DRON_CAE), operador.dron], [0, 0], "y vuelve entero")
	# La propia no estorba.
	var otro := sim.crear_unidad(OPERADOR, 1, Vector2(50.5, 24.5))
	sim.ordenar(Orden.dron(1, [otro.id], base.centro()))
	verificar_igual(_cuantos(_segundos(sim, 5.0), Evento.DRON_SIN_SENAL), 0, "la de su propio bando no le hace nada")
	# En obra o derribada, tampoco.
	base.vida = 0.0
	verificar(Vuelo.emisores(sim, 0).is_empty(), "caída no corta nada")


func prueba_la_interferencia_protege_lo_de_adentro() -> void:
	const CAMION := preload("res://datos/unidades/camion.tres")
	for lejos: float in [4.0, 10.0]:
		var sim := _campo()
		var camion := sim.crear_unidad(CAMION, 1, Vector2(60.5, 24.5))
		Acarreo.detener(camion)
		var blanco := sim.crear_unidad(_blanco(), 1, Vector2(60.5 - lejos, 24.5))
		var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 24.5))
		operador.sin_fuego = true
		blanco.visto_hasta = 100000
		var pasa := Vuelo.llega(Vuelo.emisores(sim, 0), operador.posicion, blanco.posicion)
		sim.ordenar(Orden.dron(0, [operador.id], Vector2.ZERO, blanco.id))
		var eventos := _segundos(sim, 5.0)
		var estallo := _cuantos(eventos, Evento.DRON_ESTALLA) == 1
		verificar_igual(estallo, lejos > 8.0, "a %d m del camión" % lejos)
		verificar_igual(pasa, estallo, "y se sabía antes de mandarlo")
		if not estallo:
			verificar(eventos.any(func(e: Dictionary) -> bool: return e.tipo == Evento.DRON_CAE and e.has("interferencia")),
				"cae y se dice por qué")


func prueba_nadie_manda_drones_ajenos() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	var fusilero := sim.crear_unidad(FUSILERO, 0, Vector2(22.5, 20.5))
	sim.ordenar(Orden.dron(1, [operador.id], Vector2(30.5, 20.5)))
	sim.ordenar(Orden.dron(0, [fusilero.id], Vector2(30.5, 20.5)))
	sim.avanzar()
	verificar(sim.drones.is_empty(), "ni el rival ni quien no es operador")


func prueba_guardar_con_un_dron_en_el_aire_sigue_igual() -> void:
	var sim := _campo()
	var operador := sim.crear_unidad(OPERADOR, 0, Vector2(20.5, 20.5))
	sim.crear_unidad(TIRADOR, 1, Vector2(70.5, 20.5))
	for y in 3:
		sim.crear_unidad(FUSILERO, 1, Vector2(60.5, 15.5 + y * 3))
	sim.ordenar(Orden.dron(0, [operador.id], Vector2(55.5, 20.5)))
	_segundos(sim, 2.0)
	var texto := var_to_str(EstadoPartida.guardar(sim))
	var otra := EstadoPartida.restaurar(str_to_var(texto), sim.mapa)
	verificar(otra != null and otra.drones.size() == 1, "vuelve con el dron volando")
	_segundos(sim, 20.0)
	_segundos(otra, 20.0)
	verificar_igual(otra.huella(), sim.huella(), "y todo termina igual")


func prueba_el_comandante_los_recluta_y_los_usa() -> void:
	var suman := Vector2i.ZERO
	for semilla in [7, 8, 9]:
		suman += _partida_con_intruso(semilla)
	verificar(suman.x >= 1, "recluta %d tiradores en tres partidas" % suman.x)
	verificar(suman.y >= 1, "y %d operadores" % suman.y)


## Tiradores y operadores que terminó teniendo.
func _partida_con_intruso(semilla: int) -> Vector2i:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 0, Vector2i(125, 20))
	sim.crear_edificio(PUESTO, 1, Vector2i(8, 20))
	for x: int in [20, 30, 40]:
		sim.crear_edificio(CUARTEL, 1, Vector2i(x, 8))
	for i in 20:
		sim.crear_unidad(FUSILERO, 1, Vector2(20.5 + i % 5 * 2, 30.5 + i / 5 * 2))
	var intruso := sim.crear_unidad(_blanco(BLINDADO, 5000.0), 0, Vector2(62.5, 24.5))
	sim.economia.suministros[1] = 5000
	var comandante := Comandante.new(1, sim.mapa, semilla)
	var ataques := 0
	for i in 120 * Simulacion.TICKS_POR_SEGUNDO:
		comandante.avanzar(sim)
		sim.avanzar()
		sim.economia.suministros[1] = 5000
		ataques += _cuantos(sim.eventos, Evento.DRON_ESTALLA)
	var tiradores := 0
	var operadores := 0
	for unidad in sim.unidades:
		tiradores += int(unidad.bando == 1 and unidad.datos == TIRADOR)
		operadores += int(unidad.bando == 1 and unidad.datos == OPERADOR)
	verificar(tiradores <= Comandante.TIRADORES_MAXIMOS, "tiene %d tiradores" % tiradores)
	verificar(operadores <= Comandante.OPERADORES_MAXIMOS, "y %d operadores" % operadores)
	verificar(operadores == 0 or (ataques >= 1 and intruso.vida < 5000.0), "estrella %d drones contra el intruso" % ataques)
	return Vector2i(tiradores, operadores)
