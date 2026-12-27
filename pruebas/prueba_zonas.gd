extends Caso
## Modo por zonas: reparto, paso cerrado, punto, oleadas, preparación, contraataques y guardado.

const Principal := preload("res://principal.gd")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const RIVAL := preload("res://datos/facciones/mando_interior.tres")
const SEGUNDO := Simulacion.TICKS_POR_SEGUNDO
const CIUDADES: Array[String] = ["paso_de_varn", "puerto_coral", "varn_invierno", "villa_salitre"]


## Cinco zonas en fila de 60 metros, con las bases en las puntas.
func _mapa() -> DatosMapa:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(300))
	datos.inicio_jugador = Vector2i(30, 30)
	datos.inicio_enemigo = Vector2i(270, 30)
	datos.zonas = {"Tu base": Vector2(30.5, 30.5), "Dos": Vector2(90.5, 30.5), "Tres": Vector2(150.5, 30.5),
		"Cuatro": Vector2(210.5, 30.5), "Suya": Vector2(270.5, 30.5)}
	return datos


func _campo(semilla := 1) -> Simulacion:
	var mapa := _mapa()
	var sim := Simulacion.new(MapaSim.desde_datos(mapa), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(10, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(285, 28))
	sim.zonas.empezar(sim, Zonas.de_mapa(mapa), RIVAL)
	return sim


## Para probar las reglas sin que el combate decida.
func _duro() -> DatosUnidad:
	var duro: DatosUnidad = FUSILERO.duplicate()
	duro.vida = 1000000.0
	return duro


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * SEGUNDO):
		sim.avanzar()


func _hay(sim: Simulacion, segundos: float, evento: Simulacion.Evento) -> Dictionary:
	for i in roundi(segundos * SEGUNDO):
		sim.avanzar()
		for actual in sim.eventos:
			if actual.tipo == evento:
				return actual
	return {}


func _matar_enemigos(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.bando == 1:
			unidad.vida = 0.0
			unidad.sin_remedio = true


## Desbloquea, quita a los defensores y aguanta el contador entero.
func _tomar(sim: Simulacion, cual: int, tropa: Array[Unidad]) -> void:
	sim.ordenar(Orden.desbloquear(0, cual))
	sim.avanzar()
	_sostener(sim, cual, tropa, sim.zonas.datos.segundos_de_dominio + 3)


func _sostener(sim: Simulacion, cual: int, tropa: Array[Unidad], segundos: float) -> void:
	for i in roundi(segundos * SEGUNDO):
		for k in tropa.size():
			sim.movimiento.detener(tropa[k])
			tropa[k].posicion = sim.zonas.lista[cual].lugar + Vector2(k % 3 - 1, k / 3 - 1) * 1.5
		_matar_enemigos(sim)
		sim.zonas.acabar_tregua()
		sim.avanzar()
		if sim.zonas.lista[cual].estado == Zona.Estado.PROPIA:
			return


func _tropa(sim: Simulacion, cuantos := 4) -> Array[Unidad]:
	var tropa: Array[Unidad] = []
	for i in cuantos:
		tropa.append(sim.crear_unidad(FUSILERO, 0, Vector2(30, 24 + i * 2)))
	return tropa


func prueba_cada_ciudad_tiene_seis_zonas_unidas_a_pie_y_en_vehiculo() -> void:
	var mapas: Array[DatosMapa] = []
	for ciudad in CIUDADES:
		mapas.append(load("res://datos/mapas/%s.tres" % ciudad))
	for numero in [3, 77, 1234]:
		mapas.append(GeneradorMapas.crear(numero))
	for datos in mapas:
		var sim := Simulacion.new(MapaSim.desde_datos(datos))
		sim.crear_edificio(PUESTO, 0, sim.mapa.puesto_jugador)
		sim.crear_edificio(PUESTO, 1, sim.mapa.puesto_enemigo)
		for lugar in datos.puntos_suministro:
			var punto := PuntoSuministro.new()
			punto.lugar = lugar
			sim.economia.puntos.append(punto)
		sim.zonas.empezar(sim, Zonas.de_mapa(datos), RIVAL)
		var zonas := sim.zonas
		verificar_igual(zonas.lista.size(), 6, "%s: seis" % datos.nombre)
		verificar(not sim.mapa.zona_de.has(Zonas.SIN_ZONA), "%s: ninguna celda sin zona" % datos.nombre)
		# Se abren en cualquier orden y siempre se llega a la nueva desde la base.
		var orden: Array[int] = []
		while not zonas.disponibles().is_empty():
			var cual: int = zonas.disponibles()[-1 if orden.size() % 2 else 0]
			orden.append(cual)
			zonas.desbloquear(sim, cual)
			zonas.lista[cual].estado = Zona.Estado.PROPIA
			zonas.fase = Zonas.Fase.PREPARACION
			var casa := Vector2(sim.mapa.inicio_jugador) + Vector2(0.5, 0.5)
			var meta := zonas.lista[cual].lugar
			verificar(not sim.rutas.ruta(casa, meta).is_empty(), "%s: a pie hasta %s" % [datos.nombre, zonas.lista[cual].nombre])
			for rutas: BuscadorRutas in [sim.rutas_vehiculo, sim.rutas_tanque]:
				verificar_igual(rutas.zona(Zonas._celda_transitable(rutas, meta)), rutas.zona(Zonas._celda_transitable(rutas, casa)),
					"%s: en vehículo hasta %s" % [datos.nombre, zonas.lista[cual].nombre])
			verificar(zonas.lista[cual].entradas.size() >= 2, "%s: %s tiene por dónde llegar" % [datos.nombre, zonas.lista[cual].nombre])
			verificar(zonas.quedan(sim, zonas.lista[cual]) >= 2, "%s: %s tiene quien la cuide" % [datos.nombre, zonas.lista[cual].nombre])
			_matar_enemigos(sim)
			sim.retirar_bajas()
		verificar_igual(orden.size(), 5, "%s: se puede llegar a todas" % datos.nombre)


func prueba_nadie_entra_a_una_zona_cerrada() -> void:
	var sim := _campo()
	var tropa := _tropa(sim)
	verificar_igual(Array(sim.zonas.disponibles()), [1], "solo la vecina se puede abrir")
	for unidad in tropa:
		sim.ordenar(Orden.mover(0, [unidad.id], Vector2(150, 30)))
	_segundos(sim, 25)
	for unidad in tropa:
		verificar_igual(Zonas.zona_en(sim.mapa, unidad.posicion), 0, "se queda en la suya")
		verificar(unidad.posicion.x > 50.0, "pero llega hasta la orilla: %s" % unidad.posicion)
	verificar_igual(sim.impedimento(preload("res://datos/edificios/cuartel.tres"), 0, Vector2i(80, 20)),
		Simulacion.Impedimento.ZONA_CERRADA, "ahí no se construye")
	sim.ordenar(Orden.desbloquear(0, 3))
	sim.ordenar(Orden.desbloquear(1, 1))
	sim.avanzar()
	verificar_igual(sim.zonas.fase, Zonas.Fase.PREPARACION, "ni se salta una ni la abre el rival")
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.ordenar(Orden.mover(0, [tropa[0].id], Vector2(75, 30)))
	_segundos(sim, 8)
	verificar_igual(Zonas.zona_en(sim.mapa, tropa[0].posicion), 1, "abierta, sí se entra")
	verificar(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1).size() > 0, "y hay defensores")


func prueba_el_contador_espera_a_los_defensores_se_pausa_y_se_reinicia() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(_duro(), 0, Vector2(30, 24))
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	for unidad in sim.unidades:
		if unidad.bando == 1:
			unidad.sin_fuego = true
	mio.sin_fuego = true
	mio.posicion = zona.lugar
	mio.puesto = zona.lugar
	mio.mantener = true
	_segundos(sim, 2)
	verificar_igual(zona.avance, 0, "con defensores vivos no cuenta")
	_matar_enemigos(sim)
	_segundos(sim, 1)
	sim.zonas.acabar_tregua()
	_segundos(sim, 6)
	var llevaba := zona.avance
	verificar(zona.limpia and llevaba >= 4 * SEGUNDO, "sin ellos, sí: %d" % llevaba)
	var intruso := sim.crear_unidad(_duro(), 1, zona.lugar + Vector2(3, 0))
	intruso.sin_fuego = true
	intruso.mantener = true
	_segundos(sim, 1)
	llevaba = zona.avance
	_segundos(sim, 3)
	verificar(zona.en_disputa and zona.avance == llevaba, "con un enemigo dentro se pausa")
	_matar_enemigos(sim)
	_segundos(sim, 1)
	verificar(zona.avance > llevaba, "y sigue donde iba")
	mio.posicion = zona.lugar + Vector2(-14, 0)
	mio.puesto = mio.posicion
	mio.ancla = mio.posicion
	_segundos(sim, sim.zonas.datos.segundos_de_gracia - 2)
	verificar(zona.avance > 0, "hay unos segundos de gracia")
	verificar(not _hay(sim, 5, Simulacion.Evento.ZONA_REINICIA).is_empty(), "luego vuelve a empezar y avisa")
	verificar_igual([zona.avance, zona.oleada], [0, 0], "desde cero")


func prueba_si_te_echan_la_oleada_se_repliega() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(_duro(), 0, Vector2(30, 24))
	mio.sin_fuego = true
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	zona.vino = Vector2(118, 30)
	zona.atacantes = sim.zonas._llegar(sim, Vector2(105, 30), 14, 0, zona.lugar)
	zona.limpia = true
	zona.avance = 100
	zona.sola = 1000
	sim.zonas._tomar(sim, 1, 0, 0)
	verificar_igual([zona.avance, zona.limpia], [0, true], "de cero, pero sin defensores")
	_segundos(sim, 40)
	verificar_igual(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1).size(), 0, "se fueron todos")
	verificar(sim.zonas.a_salvo(sim.nucleo(0)), "y desde ahí nadie le tira a tu Puesto")
	sim.zonas.lista[0].atacantes = [mio.id]
	verificar(not sim.zonas.a_salvo(sim.nucleo(0)), "salvo que vengan por él")


func prueba_llegan_tres_oleadas_cada_una_mayor_y_con_aviso() -> void:
	var sim := _campo()
	# Aguantan y no disparan: aquí las oleadas caen cuando lo dice la prueba.
	var tropa: Array[Unidad] = []
	for i in 4:
		tropa.append(sim.crear_unidad(_duro(), 0, Vector2(30, 24 + i * 2)))
		tropa[i].sin_fuego = true
	sim.ordenar(Orden.desbloquear(0, 1))
	var zona := sim.zonas.lista[1]
	var avisos: Array[Dictionary] = []
	var llegaron: Array[int] = []
	var antes := 0
	var vivos := 0
	var cayeron := 0
	for i in 320 * SEGUNDO:
		for k in tropa.size():
			tropa[k].posicion = zona.lugar + Vector2(k - 1.5, 0)
		sim.zonas.acabar_tregua()
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.OLEADA_VIENE:
				avisos.append({avance = zona.avance, lugar = evento.lugar})
		if zona.oleada > antes:
			verificar_igual(vivos, 0, "nadie de la anterior queda en pie")
			llegaron.append(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1).size())
			var primero: Unidad = sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1)[0]
			verificar(primero.posicion.distance_to(avisos[-1].lugar) < 8.0, "llega por donde se avisó")
			verificar(primero.posicion.distance_to(zona.lugar) > 20.0, "y no encima del punto")
		antes = zona.oleada
		# Los de cada oleada aguantan un rato: mientras, no viene otra.
		cayeron = cayeron + 1 if zona.atacantes else 0
		if zona.atacantes.is_empty() or cayeron > 60 * SEGUNDO:
			_matar_enemigos(sim)
		vivos = sim.zonas._vivos(sim, zona.atacantes).size()
		if zona.estado == Zona.Estado.PROPIA:
			break
	verificar_igual(llegaron, [2, 3, 4], "la mitad de lo que dicen los ajustes: es la primera zona")
	verificar_igual(avisos.size(), 3, "las tres se avisan")
	verificar_igual(avisos[1].avance / SEGUNDO, 45, "diez segundos antes")
	verificar_igual(zona.estado, Zona.Estado.PROPIA, "y al aguantarlas la zona es tuya")


func prueba_una_oleada_que_se_esconde_acaba_por_irse() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(_duro(), 0, Vector2(30, 24))
	mio.sin_fuego = true
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	zona.limpia = true
	zona.avance = 20 * SEGUNDO
	zona.oleada = 1
	zona.vino = Vector2(118, 30)
	var oculto := sim.crear_unidad(_duro(), 1, Vector2(118, 55))
	oculto.sin_fuego = true
	oculto.mantener = true
	zona.atacantes = [oculto.id]
	var aviso := {}
	for i in (sim.zonas.datos.segundos_de_oleada + 2) * SEGUNDO:
		mio.posicion = zona.lugar
		sim.avanzar()
		oculto.posicion = Vector2(118, 55)
		if aviso.is_empty():
			if i % 400 == 0:
				verificar(zona.avance <= 20 * SEGUNDO + 5, "mientras quede uno, el contador espera")
			for evento in sim.eventos:
				if evento.tipo == Simulacion.Evento.OLEADA_CAE:
					aviso = evento
	verificar_igual(aviso.get("oleada"), 1, "se va y se avisa")
	verificar(zona.avance > 20 * SEGUNDO, "y el contador sigue")


func prueba_los_que_tiran_de_lejos_acaban_por_cargar() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(_duro(), 0, Vector2(30, 24))
	mio.sin_fuego = true
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	zona.limpia = true
	zona.oleada = 1
	var lejano := sim.crear_unidad(_duro(), 1, Vector2(112, 30))
	zona.atacantes = [lejano.id]
	var espera := sim.zonas.datos.segundos_para_cargar
	for i in (espera + 15) * SEGUNDO:
		mio.posicion = zona.lugar
		sim.avanzar()
		if i == (espera - 2) * SEGUNDO:
			verificar(lejano.posicion.distance_to(zona.lugar) > PuntoSuministro.RADIO, "al principio tira de lejos")
	verificar(lejano.posicion.distance_to(zona.lugar) <= PuntoSuministro.RADIO, "y luego entra al punto")


func prueba_hay_tiempo_para_acomodarse_antes_de_las_oleadas() -> void:
	var sim := _campo()
	var mio := sim.crear_unidad(_duro(), 0, Vector2(30, 24))
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	_segundos(sim, 5)
	var zona := sim.zonas.lista[1]
	var todo := sim.zonas.datos.segundos_para_acomodarse * SEGUNDO
	verificar(zona.limpia and zona.tregua == todo, "sin nadie en la bandera, el tiempo no corre")
	for i in 30 * SEGUNDO:
		mio.posicion = zona.lugar
		sim.avanzar()
	verificar(zona.tregua < todo and zona.tregua > 0 and zona.avance == 0, "con alguien, sí: %d" % zona.tregua)
	verificar_igual(sim.unidades.size(), 1, "y nadie llega")
	var falta := sim.zonas.contraataque_en - sim.tick
	for i in 10 * SEGUNDO:
		mio.posicion = zona.lugar
		sim.avanzar()
	verificar(absi(sim.zonas.contraataque_en - sim.tick - falta) < SEGUNDO, "el contraataque también espera")
	sim.ordenar(Orden.empezar_oleadas(1))
	sim.avanzar()
	verificar(zona.tregua > 0, "el rival no lo adelanta")
	sim.ordenar(Orden.empezar_oleadas(0))
	for i in SEGUNDO:
		mio.posicion = zona.lugar
		sim.avanzar()
	verificar(zona.tregua == 0 and zona.avance > 0, "el jugador, sí")
	zona.sola = 1000
	sim.zonas._tomar(sim, 1, 0, 0)
	verificar_igual(zona.tregua, todo, "y si pierde el punto, vuelve a tenerlo")


func prueba_la_oleada_camina_al_punto() -> void:
	var sim := _campo()
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	zona.atacantes = sim.zonas._llegar(sim, sim.zonas._elegir_entrada(sim, zona), 6, 1, zona.lugar)
	verificar_igual(zona.atacantes.size(), 7, "llegan todos")
	_segundos(sim, 40)
	var dentro := sim.unidades.filter(func(u: Unidad) -> bool: return u.posicion.distance_to(zona.lugar) <= PuntoSuministro.RADIO)
	verificar(dentro.size() >= 3, "y se meten al punto: %d" % dentro.size())


func prueba_al_conquistar_hay_premio_tope_y_calma() -> void:
	var sim := _campo()
	var tropa := _tropa(sim)
	var reglas := sim.zonas.datos
	_segundos(sim, 1000)
	verificar_igual(sim.economia.suministros[0], Economia.INICIALES + reglas.tope_de_produccion, "en preparación se produce hasta el tope")
	verificar_igual(sim.unidades.size(), 4, "y nadie ataca, dure lo que dure")
	var caja := sim.economia.suministros[0]
	_tomar(sim, 1, tropa)
	verificar_igual(sim.zonas.fase, Zonas.Fase.PREPARACION, "vuelve la preparación")
	verificar(sim.economia.suministros[0] > caja + reglas.recompensa, "con premio, y mientras atacas se cobra sin tope")
	verificar_igual(sim.economia.cuentas[0].get("zonas"), reglas.recompensa, "el de la primera")
	verificar_igual(Array(sim.zonas.disponibles()), [2], "ahora se puede abrir la que sigue")
	caja = sim.economia.suministros[0]
	_segundos(sim, 700)
	verificar_igual(sim.economia.suministros[0], caja + reglas.tope_de_produccion, "el tope vale en cada preparación")
	_tomar(sim, 2, tropa)
	verificar_igual(sim.economia.cuentas[0].zonas, reglas.recompensa * 2 + reglas.recompensa_por_zona, "y la siguiente paga más")


func prueba_los_restos_se_van_o_se_rinden() -> void:
	var sim := _campo()
	var tropa := _tropa(sim)
	sim.ordenar(Orden.desbloquear(0, 1))
	sim.avanzar()
	_matar_enemigos(sim)
	sim.avanzar()
	var zona := sim.zonas.lista[1]
	var lejos := sim.crear_unidad(FUSILERO, 1, Vector2(110, 5))
	var visto := sim.crear_unidad(FUSILERO, 1, Vector2(104, 50))
	for unidad: Unidad in tropa + [lejos, visto]:
		unidad.sin_fuego = true
	for i in tropa.size():
		tropa[i].posicion = zona.lugar + Vector2(i, 0)
	zona.limpia = true
	zona.oleada = 3
	zona.avance = sim.zonas.hace_falta(zona) - 5
	visto.visto_hasta = sim.tick + 1000
	lejos.visto_hasta = -1
	sim.zonas._revisar_puntos(sim)
	verificar_igual(zona.estado, Zona.Estado.PROPIA, "se toma")
	verificar(sim.unidad(lejos.id) == null and lejos not in sim.rendidos, "a quien no ves, se va")
	verificar(sim.unidad(visto.id) == null and visto in sim.rendidos, "a quien ves, se rinde")
	_segundos(sim, 90)
	verificar(not sim.unidades.any(func(u: Unidad) -> bool: return u.bando == 1), "y nadie vuelve en la preparación")


func prueba_contraataque_quita_una_zona_y_se_recupera() -> void:
	var sim := _campo()
	var tropa := _tropa(sim)
	_tomar(sim, 1, tropa)
	for unidad in tropa:
		unidad.posicion = Vector2(20, 45)
		unidad.puesto = unidad.posicion
		unidad.ancla = unidad.posicion
	sim.ordenar(Orden.desbloquear(0, 2))
	sim.avanzar()
	var reglas := sim.zonas.datos
	var aviso := _hay(sim, reglas.segundos_primer_contraataque + 1, Simulacion.Evento.CONTRAATAQUE)
	verificar_igual(aviso.get("zona"), 1, "avisa a cuál va: solo la que da al enemigo")
	var desde := sim.tick
	while sim.zonas.lista[1].atacantes.is_empty() and sim.tick < desde + 60 * SEGUNDO:
		sim.avanzar()
	verificar_igual((sim.tick - desde) / SEGUNDO, reglas.segundos_de_alerta, "con tiempo para acomodarse")
	verificar(not _hay(sim, 90, Simulacion.Evento.ZONA_PERDIDA).is_empty(), "sin defensa se pierde")
	verificar_igual(sim.zonas.lista[1].estado, Zona.Estado.PERDIDA, "queda perdida")
	verificar(sim.mapa.es_transitable(Vector2i(90, 40)), "pero abierta")
	verificar(sim.zonas.quedan(sim, sim.zonas.lista[1]) > 0, "y con gente cuidándola")
	# Tomar la otra no da preparación mientras falte recuperar esta.
	_sostener(sim, 2, tropa, 130)
	verificar_igual([sim.zonas.lista[2].estado, sim.zonas.fase], [Zona.Estado.PROPIA, Zonas.Fase.ATAQUE], "sigue el ataque")
	var caja: int = sim.economia.cuentas[0].zonas
	_sostener(sim, 1, tropa, reglas.segundos_de_reconquista + 3)
	verificar_igual([sim.zonas.lista[1].estado, sim.zonas.fase], [Zona.Estado.PROPIA, Zonas.Fase.PREPARACION], "se recupera y vuelve la calma")
	verificar_igual(sim.economia.cuentas[0].zonas, caja, "sin otro premio")


func prueba_se_gana_con_la_ultima_y_se_pierde_con_la_base() -> void:
	var sim := _campo()
	var tropa := _tropa(sim)
	sim.nucleo(1).vida = 0.0
	sim.avanzar()
	verificar(sim.desenlace.is_empty(), "tirar su Puesto no basta")
	for cual in [1, 2, 3, 4]:
		_tomar(sim, cual, tropa)
		# Los contraataques que no se dejaron pasar.
		for i in sim.zonas.en(Zona.Estado.PERDIDA):
			_sostener(sim, i, tropa, 40)
	verificar_igual([sim.desenlace.get("ganador"), sim.desenlace.get("por_zonas")], [0, true], "con todas, ganas")
	var otra := _campo()
	otra.nucleo(0).vida = 0.0
	otra.avanzar()
	verificar_igual(otra.desenlace.get("ganador"), 1, "sin tu Puesto, pierdes")


func prueba_la_base_se_ataca_solo_si_da_al_enemigo() -> void:
	var sim := _campo()
	verificar_igual(Array(sim.zonas.expuestas()), [0], "al empezar, sí")
	sim.zonas.lista[1].estado = Zona.Estado.PROPIA
	verificar_igual(Array(sim.zonas.expuestas()), [1], "con la vecina tomada, ya no")
	sim.zonas.lista[1].estado = Zona.Estado.PERDIDA
	var ids := sim.zonas._llegar(sim, Vector2(55, 30), 6, 0, sim.zonas._meta(sim, 0))
	sim.zonas.lista[0].atacantes = ids
	_segundos(sim, 60)
	verificar(sim.nucleo(0) == null or sim.nucleo(0).vida < PUESTO.vida, "y ahí van por el Puesto")


func prueba_se_guarda_y_sigue_igual() -> void:
	for momento in [0, 1, 2]:
		var sim := _campo(momento + 5)
		var tropa := _tropa(sim)
		if momento > 0:
			_tomar(sim, 1, tropa)
			sim.ordenar(Orden.desbloquear(0, 2))
			_segundos(sim, 70 if momento == 1 else 115)
		else:
			_segundos(sim, 5)
		var datos: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
		var otra := EstadoPartida.restaurar(datos, MapaSim.desde_datos(_mapa()))
		verificar_igual(otra.mapa.zona_de, sim.mapa.zona_de, "mismas zonas")
		verificar_igual(otra.huella(), sim.huella(), "vuelve igual, caso %d" % momento)
		_segundos(sim, 60)
		_segundos(otra, 60)
		verificar_igual(otra.huella(), sim.huella(), "y sigue igual, caso %d" % momento)
	var vieja := EstadoPartida.guardar(Simulacion.new(MapaSim.desde_datos(_mapa())))
	vieja.erase("zonas")
	verificar(not EstadoPartida.restaurar(vieja, MapaSim.desde_datos(_mapa())).zonas.activa, "las partidas viejas no lo traen")


var _juego: Node3D


func _abrir(modo_zonas := true) -> void:
	Principal.por_zonas = modo_zonas
	arbol.root.size = Vector2i(1600, 900)
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	arbol.current_scene = _juego
	_juego.get_node("Camara").bordes_activos = false


func _cerrar() -> void:
	arbol.current_scene.free()
	Principal.por_zonas = false
	for partida in Guardado.lista():
		Guardado.borrar(partida.ruta)


func _boton(texto: String) -> Button:
	for boton: Button in _juego._panel_zonas.find_children("*", "Button", true, false):
		if boton.text.begins_with(texto) and boton.is_visible_in_tree():
			return boton
	verificar(false, "falta el botón %s" % texto)
	return Button.new()


func prueba_la_pantalla_deja_elegir_confirmar_y_avisa() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: PanelZonas = _juego._panel_zonas
	_juego._process(0.06)
	verificar(panel.visible and not _juego._marcador.visible and _juego.comandante == null, "el panel es el de las zonas")
	verificar_igual(panel._titulo.text, "PREPARACIÓN", "se empieza preparando")
	verificar_igual(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1).size(), 0, "sin enemigos todavía")
	verificar_igual(sim.pelotones.lista.values().map(func(p: Array) -> int: return p.size()), [4, 5], "con dos pelotones para empezar")
	_boton("La arboleda").pressed.emit()
	_juego._process(0.06)
	verificar_igual([panel.elegida, sim.zonas.fase], [2, Zonas.Fase.PREPARACION], "elegir no abre")
	_boton("Elegir otra").pressed.emit()
	_juego._process(0.06)
	_boton("Barrio de abajo").pressed.emit()
	_juego._process(0.06)
	_boton("Atacar Barrio de abajo").pressed.emit()
	_juego._process(0.06)
	_juego._process(0.06)
	verificar_igual(sim.zonas.atacada, 1, "confirmar, sí")
	_juego._process(0.06)
	verificar("Barrio de abajo" in panel._titulo.text and "defensores" in panel._detalle.text, "dice qué toca: %s" % panel._detalle.text)
	verificar_igual(panel._reloj.text, "2:00", "con su contador")
	var zona := sim.zonas.lista[1]
	for unidad in sim.unidades:
		if unidad.bando == 0:
			unidad.posicion = zona.lugar
			unidad.puesto = zona.lugar
			unidad.ancla = zona.lugar
	_matar_enemigos(sim)
	for i in 20:
		_juego._process(0.05)
	verificar("ACOMÓDATE" in panel._titulo.text and not "2:00" in panel._reloj.text, "primero, tiempo para acomodarse: %s" % panel._titulo.text)
	_boton("Estamos listos").pressed.emit()
	for i in 8 * 20:
		_juego._process(0.05)
	verificar(zona.viene != Vector2.INF and "Oleada 1 de 3" in panel._detalle.text, "anuncia la oleada: %s" % panel._detalle.text)
	verificar_igual(_juego._senales_zonas.senales.size(), 1, "con su flecha")
	for i in 12 * 20:
		_juego._process(0.05)
		if zona.atacantes:
			break
	_juego._process(0.06)
	verificar("Oleada 1 de 3: quedan 2" in panel._detalle.text, "y cuántos faltan por caer: %s" % panel._detalle.text)
	_cerrar()


func prueba_el_modo_se_guarda_y_se_abre_desde_su_archivo() -> void:
	Principal.dificultad = load("res://datos/dificultades/dificil.tres")
	_abrir()
	_juego.simulacion.ordenar(Orden.desbloquear(0, 1))
	for i in 300:
		_juego.simulacion.avanzar()
	_juego.guardar_partida()
	var huella: int = _juego.simulacion.huella()
	verificar_igual(Guardado.lista()[0].ficha.modo, "Por zonas", "su ficha lo dice")
	Principal.por_zonas = false
	Principal.dificultad = load("res://datos/dificultades/normal.tres")
	_juego.cargar_partida()
	await esperar_cuadros(4)
	_juego = arbol.current_scene
	verificar(Principal.por_zonas and _juego._panel_zonas.visible, "se abre en su modo")
	verificar_igual(_juego.simulacion.huella(), huella, "donde iba")
	verificar_igual([Principal.dificultad.nombre, _juego.simulacion.zonas.fuerza], ["Difícil", 1.35], "con su dificultad")
	Principal.dificultad = load("res://datos/dificultades/normal.tres")
	_cerrar()


func prueba_los_demas_modos_no_cambian() -> void:
	_abrir(false)
	verificar(not _juego._panel_zonas.visible and not _juego.simulacion.zonas.activa, "sin panel ni zonas")
	verificar(_juego.comandante != null and _juego.simulacion.tropas(1) > 0, "con su enemigo de siempre")
	verificar(_juego.simulacion.mapa.zona_de.is_empty() and _juego._niebla.cerrado == null, "y todo el mapa abierto")
	_cerrar()
