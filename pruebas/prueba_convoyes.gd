extends Caso
## Los camiones de la retaguardia y las tres bases avanzadas.

const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const AVANZADA := preload("res://datos/edificios/base_avanzada.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const DOBLE := preload("res://datos/mejoras/segundo_camion.tres")


func _campo() -> Simulacion:
	var datos := DatosMapa.new()
	for y in 80:
		datos.filas.append(".".repeat(120))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), 3)
	sim.construibles = [LITORAL.edificios, INTERIOR.edificios]
	sim.crear_edificio(PUESTO, 0, Vector2i(20, 37))
	sim.crear_edificio(INTERIOR.puesto, 1, Vector2i(95, 37))
	sim.economia.convoyes.activos = true
	return sim


func _correr(sim: Simulacion, segundos: float) -> void:
	for i in int(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _punto(sim: Simulacion, lugar: Vector2) -> void:
	var punto := PuntoSuministro.new()
	punto.lugar = lugar
	punto.bando = 0
	sim.economia.puntos.append(punto)


func prueba_llega_solo_descarga_y_vuelve() -> void:
	var sim := _campo()
	var puesto := sim.edificios[0]
	_correr(sim, 1.2)
	var suyos := Convoyes.de(sim, puesto)
	verificar_igual(suyos.size(), 1, "al Puesto le llega uno, sin pagarlo")
	verificar(puesto.entrada.x < 4.0, "entra por la orilla de atrás: %s" % puesto.entrada)
	verificar(suyos[0].carga > 0, "ya viene cargado")
	verificar_igual(sim.tropas(0), 0, "no cuenta como tropa")
	var antes := sim.economia.suministros[0]
	var entregas := [0, 0]
	var regreso := false
	for i in 60 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.ENTREGA:
				entregas[evento.bando] += 1
		regreso = regreso or suyos[0].carga == 0 and suyos[0].posicion.distance_to(puesto.entrada) < 4.0
	verificar(entregas[0] >= 2 and entregas[1] >= 2, "va y viene en los dos bandos: %s" % [entregas])
	verificar(regreso, "carga donde entró")
	verificar(sim.economia.suministros[0] > antes + 40, "y se nota en la cuenta")
	var cuenta := 0
	for clave in sim.economia.cuentas[0]:
		cuenta += int(clave == "camiones" and sim.economia.cuentas[0][clave] > 0)
	verificar_igual(cuenta, 1, "aparece en el informe")


func prueba_sin_activarlos_todo_sigue_igual() -> void:
	var sim := _campo()
	sim.economia.convoyes.activos = false
	_correr(sim, 5.0)
	verificar(sim.unidades.is_empty(), "no llega ninguno")
	verificar_igual(sim.economia.pago_base(), Economia.PAGO_BASE, "y la base cobra lo de antes")


func prueba_si_lo_destruyen_tarda_en_llegar_otro() -> void:
	var sim := _campo()
	_correr(sim, 2.0)
	Convoyes.de(sim, sim.edificios[0])[0].vida = 0.0
	_correr(sim, 50.0)
	verificar_igual(Convoyes.de(sim, sim.edificios[0]).size(), 0, "a los 50 s aún no")
	_correr(sim, 15.0)
	verificar_igual(Convoyes.de(sim, sim.edificios[0]).size(), 1, "al minuto, sí")


func prueba_hasta_tres_bases_cada_una_mas_cara_y_con_su_camion() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 5000
	var pagado := []
	for i in 3:
		var lugar := Vector2(45 + i * 10, 15 + i * 24)
		_punto(sim, lugar)
		var antes := sim.economia.suministros[0]
		var precio := sim.costo(AVANZADA, 0)
		sim.ordenar(Orden.construir(0, LITORAL.edificios.find(AVANZADA), Vector2i(lugar) + Vector2i(4, 7)))
		sim.avanzar()
		verificar_igual(sim.avanzadas(0), i + 1, "la número %d se levanta" % (i + 1))
		verificar_igual(antes - sim.economia.suministros[0], precio, "y cuesta lo que se dijo")
		pagado.append(precio)
	verificar_igual(pagado, [200, 240, 280], "cada una cuesta más")
	_punto(sim, Vector2(80, 60))
	verificar_igual(sim.impedimento(AVANZADA, 0, Vector2i(84, 67)), Simulacion.Impedimento.MUCHAS_AVANZADAS, "la cuarta no")
	_correr(sim, AVANZADA.duracion + 25.0)
	var entradas := {}
	for edificio in sim.edificios:
		if edificio.bando == 0:
			verificar_igual(Convoyes.de(sim, edificio).size(), 1, "cada base tiene su camión")
			entradas[edificio.entrada] = true
	verificar_igual(entradas.size(), 4, "y cada camión, su entrada")
	verificar(Convoyes.por_minuto(sim, 0) > 100, "juntos rinden: %d por minuto" % Convoyes.por_minuto(sim, 0))
	# Las cuatro bases reciben de verdad.
	var lejos := sim.edificios[-1]
	var suyo := Convoyes.de(sim, lejos)[0]
	var cargas := 0
	var llevaba := suyo.carga
	for i in 90 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		cargas += int(llevaba > 0 and suyo.carga == 0)
		llevaba = suyo.carga
	verificar(cargas >= 1, "el de la más lejana descarga: %d veces" % cargas)


func prueba_sin_su_base_trabaja_como_los_demas() -> void:
	var sim := _campo()
	_punto(sim, Vector2(60, 40))
	var base := sim.crear_edificio(AVANZADA, 0, Vector2i(64, 44))
	_correr(sim, 3.0)
	var suyo := Convoyes.de(sim, base)[0]
	base.vida = 0.0
	sim.anotar({tipo = Simulacion.Evento.DERRUMBE, id = base.id})
	_correr(sim, 2.0)
	verificar_igual(suyo.base, 0, "queda libre")
	_correr(sim, 60.0)
	verificar(suyo.vida > 0.0 and suyo.punto == 0, "y acarrea del punto")


func prueba_dos_camiones_con_la_mejora() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = 1000
	sim.ordenar(Orden.mejorar(0, -1, PUESTO.mejoras.find(DOBLE)))
	_correr(sim, DOBLE.duracion + 15.0)
	verificar_igual(Convoyes.de(sim, sim.edificios[0]).size(), 2, "le mandan dos")


func prueba_una_orden_no_lo_deja_parado() -> void:
	var sim := _campo()
	_correr(sim, 2.0)
	var suyo := Convoyes.de(sim, sim.edificios[0])[0]
	sim.ordenar(Orden.mover(0, [suyo.id], Vector2(50, 20)))
	_correr(sim, 1.0)
	verificar(suyo.tarea != null and suyo.tarea.tipo == Orden.Tipo.MOVER, "obedece")
	_correr(sim, 40.0)
	verificar(suyo.tarea == null and suyo.acarrea and suyo.posicion.x < 30.0, "y luego regresa a trabajar: %s" % suyo.posicion)
	sim.ordenar(Orden.alto(0, [suyo.id]))
	_correr(sim, 10.0)
	verificar(not suyo.acarrea and not suyo.se_mueve(), "si le dicen alto, se queda")
