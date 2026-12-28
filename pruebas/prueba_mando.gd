extends Caso
## Radio y comandantes (DISENO.md): lo que piden las tropas, quién contesta y con qué, y que el
## jugador siempre mande más que ellos. También lo que los soldados se gritan entre ellos.

const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const ANTIAEREO := preload("res://datos/unidades/antiaereo.tres")
const FUSILEROS := preload("res://datos/escuadras/fusileros.tres")
const ASALTO := preload("res://datos/escuadras/asalto.tres")
const ANTIBLINDAJE := preload("res://datos/escuadras/antiblindaje.tres")
const MORTEROS := preload("res://datos/escuadras/morteros.tres")
const DEL_INTERIOR := preload("res://datos/escuadras/fusileros_interior.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")

## Los que se usan en casi todas: lugar en DatosFaccion.oficiales.
enum { PACIENTE, ARROJADO, METODICO, CAZADORA, MARTILLO, ARTILLERO, EXACTA, GENEROSO, DE_RESCATE }


## 160 x 100 con muros bajos salteados.
func _suelo() -> MapaSim:
	var datos := DatosMapa.new()
	for y in 100:
		var fila := ".".repeat(160)
		if y % 9 == 4:
			for x in range(20, 150, 14):
				fila = fila.substr(0, x) + "++++" + fila.substr(x + 4)
		datos.filas.append(fila)
	return MapaSim.desde_datos(datos)


## Con un Puesto por bando y, para el jugador, un Cuartel y un Taller.
func _campo(semilla := 1) -> Simulacion:
	var sim := Simulacion.new(_suelo(), semilla)
	sim.crear_edificio(LITORAL.puesto, 0, Vector2i(5, 45))
	sim.crear_edificio(INTERIOR.puesto, 1, Vector2i(148, 45))
	sim.crear_edificio(LITORAL.edificios[0], 0, Vector2i(5, 30))
	sim.crear_edificio(LITORAL.edificios[1], 0, Vector2i(5, 60))
	sim.construibles = [LITORAL.edificios, INTERIOR.edificios]
	sim.mando.candidatos = [LITORAL.oficiales, INTERIOR.oficiales]
	sim.mando.escucha[0] = true
	sim.economia.suministros = [2000, 2000]
	return sim


func _sede(sim: Simulacion, rama: int) -> Edificio:
	for edificio in sim.edificios:
		if edificio.bando == 0 and Mando.rama_de(edificio) == rama:
			return edificio
	return null


func _designar(sim: Simulacion, cual: int, permiso := Oficial.Permiso.RESERVA) -> Oficial:
	var rama: int = LITORAL.oficiales[cual].rama
	sim.ordenar(Orden.designar(0, _sede(sim, rama).id, cual))
	sim.ordenar(Orden.permiso(0, rama, permiso))
	sim.avanzar()
	return sim.mando.oficial(0, rama)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _peloton(sim: Simulacion, cual: DatosEscuadra, bando: int, donde: Vector2, de_reserva := false) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for i in cual.miembros.size():
		var lugar := donde + Vector2(0, i * 1.5)
		while not sim.rutas.cabe(lugar):
			lugar.x += 1.0
		var nuevo := sim.crear_unidad(cual.miembros[i], bando, lugar)
		nuevo.de_reserva = de_reserva
		nuevo.frente = Vector2.RIGHT if bando == 0 else Vector2.LEFT
		ids.append(nuevo.id)
	sim.agrupar(ids)
	return ids


## Un pelotón propio en (70, 26) y tantos enemigos que vienen por él.
func _atacar_el_frente(sim: Simulacion, cuantos: int) -> PackedInt32Array:
	var mios := _peloton(sim, FUSILEROS, 0, Vector2(70, 26))
	for i in cuantos:
		var ellos := _peloton(sim, DEL_INTERIOR, 1, Vector2(100, 18 + i * 9))
		sim.ordenar(Orden.avanzar(1, ellos, Vector2(72, 27)))
	return mios


func _vivos(sim: Simulacion, ids: PackedInt32Array) -> Array[Unidad]:
	var quedan: Array[Unidad] = []
	for id in ids:
		if sim.unidad(id):
			quedan.append(sim.unidad(id))
	return quedan


func _abiertas(sim: Simulacion) -> Array[Peticion]:
	return sim.mando.peticiones.filter(func(p: Peticion) -> bool: return p.abierta())


## Avanza hasta que se cumpla o pasen esos segundos. Devuelve si se cumplió.
func _hasta(sim: Simulacion, segundos: float, que: Callable) -> bool:
	for i in roundi(segundos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		if que.call():
			return true
	return false


func prueba_cada_ejercito_tiene_tres_candidatos_por_rama() -> void:
	for faccion: DatosFaccion in [LITORAL, INTERIOR]:
		var por_rama := [0, 0, 0]
		var nombres := {}
		for datos in faccion.oficiales:
			por_rama[datos.rama] += 1
			nombres[datos.nombre] = true
			verificar(datos.descripcion.length() > 20 and not datos.rasgo.is_empty(), "%s dice cómo es" % datos.nombre)
			verificar(datos.costo > 0 and datos.costo <= 100, "%s cuesta algo razonable" % datos.nombre)
			verificar(datos.ventaja >= 1.0 and datos.respuesta <= 5.0, "%s no deja de contestar" % datos.nombre)
		verificar_igual(por_rama, [3, 3, 3], "tres por rama en %s" % faccion.nombre)
		verificar_igual(nombres.size(), 9, "sin repetir nombres")


func prueba_designar_cuesta_y_solo_vale_en_su_edificio() -> void:
	var sim := _campo()
	var cuartel := _sede(sim, DatosOficial.Rama.INFANTERIA)
	sim.ordenar(Orden.designar(0, cuartel.id, MARTILLO))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 2000, "el de vehículos no despacha en el Cuartel")
	var suyo := _designar(sim, METODICO)
	verificar(suyo != null and suyo.datos == LITORAL.oficiales[METODICO], "queda designado")
	verificar_igual(sim.economia.suministros[0], 2000 - LITORAL.oficiales[METODICO].costo, "y se paga")
	sim.ordenar(Orden.permiso(0, DatosOficial.Rama.INFANTERIA, Oficial.Permiso.TODO))
	sim.ordenar(Orden.designar(0, cuartel.id, ARROJADO))
	sim.avanzar()
	suyo = sim.mando.oficial(0, DatosOficial.Rama.INFANTERIA)
	verificar_igual(suyo.datos, LITORAL.oficiales[ARROJADO], "otro lo releva")
	verificar_igual(suyo.permiso, Oficial.Permiso.TODO, "con los permisos que ya había")
	sim.economia.suministros[0] = 10
	verificar_igual(sim.mando.impedimento(sim, cuartel, METODICO), Simulacion.Impedimento.SIN_SUMINISTROS, "sin dinero no")
	cuartel.vida = 0.0
	sim.avanzar()
	verificar(sim.mando.oficial(0, DatosOficial.Rama.INFANTERIA) == null, "si cae el Cuartel, cae con él")


func prueba_sin_comandante_piden_ayuda_y_nadie_se_mueve() -> void:
	var sim := _campo()
	var reserva := _peloton(sim, FUSILEROS, 0, Vector2(18, 40), true)
	_atacar_el_frente(sim, 3)
	verificar(_hasta(sim, 15.0, func() -> bool: return not _abiertas(sim).is_empty()), "piden ayuda")
	var pide := _abiertas(sim)[0]
	verificar_igual(pide.tipo, Peticion.Tipo.REFUERZO, "refuerzos")
	verificar(pide.gente > pide.propia.x, "porque son más: %.0f contra %.0f" % [pide.gente, pide.propia.x])
	_segundos(sim, 8.0)
	verificar(_vivos(sim, reserva).all(func(u: Unidad) -> bool: return u.tarea == null and u.posicion.x < 30.0),
		"nadie contesta: la reserva sigue en la base")


func prueba_el_de_infanteria_manda_lo_que_falta_y_vuelven() -> void:
	var sim := _campo()
	var oficial := _designar(sim, METODICO)
	var reservas: Array[PackedInt32Array] = []
	for i in 4:
		reservas.append(_peloton(sim, FUSILEROS, 0, Vector2(16 + i * 4, 40), true))
	_atacar_el_frente(sim, 2)
	verificar(_hasta(sim, 20.0, func() -> bool: return oficial.atendidas > 0), "contesta")
	_segundos(sim, 1.0)
	var van := reservas.filter(func(ids: PackedInt32Array) -> bool: return sim.unidad(ids[0]).encargo > 0)
	verificar(van.size() >= 1 and van.size() <= 3, "manda a %d de 4 pelotones, no a todos" % van.size())
	verificar(reservas.any(func(ids: PackedInt32Array) -> bool: return sim.unidad(ids[0]).encargo == 0), "guarda al menos uno")
	verificar(_hasta(sim, 90.0, func() -> bool: return oficial.cumplidas > 0), "lo resuelven")
	_segundos(sim, 45.0)
	for ids: PackedInt32Array in van:
		for unidad in _vivos(sim, ids):
			verificar(unidad.encargo == 0 and unidad.posicion.x < 45.0, "de regreso en la base: x %.0f" % unidad.posicion.x)


func prueba_la_orden_del_jugador_gana_siempre() -> void:
	var sim := _campo()
	_designar(sim, ARROJADO)
	var reserva := _peloton(sim, FUSILEROS, 0, Vector2(18, 40), true)
	_atacar_el_frente(sim, 2)
	verificar(_hasta(sim, 20.0, func() -> bool: return sim.unidad(reserva[0]).encargo > 0), "los manda")
	sim.ordenar(Orden.mover(0, reserva, Vector2(20, 80)))
	_segundos(sim, 1.0)
	verificar(_vivos(sim, reserva).all(func(u: Unidad) -> bool: return u.encargo == 0 and not u.de_reserva), "ya no son suyos")
	_segundos(sim, 25.0)
	for unidad in _vivos(sim, reserva):
		verificar(unidad.posicion.distance_to(Vector2(20, 80)) < 8.0, "están donde dijo el jugador: %s" % unidad.posicion)
	# En el mismo tick, llegue primero la que llegue.
	var otros := _peloton(sim, FUSILEROS, 0, Vector2(18, 50), true)
	var suya := Orden.mover(0, otros, Vector2(60, 50))
	suya.mando = true
	for orden: Orden in [suya, Orden.mover(0, otros, Vector2(20, 90)), suya]:
		sim.ordenar(orden)
	sim.avanzar()
	verificar(sim.unidad(otros[0]).destino_final().distance_to(Vector2(20, 90)) < 8.0, "gana la del jugador")


func prueba_solo_toca_a_la_reserva_si_no_le_dieron_permiso() -> void:
	for permiso: Oficial.Permiso in [Oficial.Permiso.RESERVA, Oficial.Permiso.TODO]:
		var sim := _campo()
		var oficial := _designar(sim, ARROJADO, permiso)
		sim.economia.suministros[0] = 0
		var puestos := _peloton(sim, FUSILEROS, 0, Vector2(18, 40))
		var firmes := _peloton(sim, FUSILEROS, 0, Vector2(18, 70))
		sim.ordenar(Orden.mantener(0, firmes))
		_atacar_el_frente(sim, 2)
		_segundos(sim, 14.0)
		var fueron := _vivos(sim, puestos).any(func(u: Unidad) -> bool: return u.encargo > 0)
		verificar_igual(fueron, permiso == Oficial.Permiso.TODO, "a quien puso el jugador, solo con permiso para todo")
		verificar(_vivos(sim, firmes).all(func(u: Unidad) -> bool: return u.mantener and u.encargo == 0),
			"a quien mantiene su posición, nunca")
		if permiso == Oficial.Permiso.RESERVA:
			verificar(sim.mando.peticiones.any(func(p: Peticion) -> bool: return p.estado == Peticion.Estado.PROPUESTA and p.motivo == &"mover"),
				"pero propone moverlos")
			verificar_igual(oficial.atendidas, 0, "y espera")


func prueba_si_pregunta_espera_la_respuesta() -> void:
	var sim := _campo()
	_designar(sim, ARROJADO, Oficial.Permiso.PREGUNTA)
	var reserva := _peloton(sim, FUSILEROS, 0, Vector2(18, 40), true)
	_atacar_el_frente(sim, 2)
	var propuesta := func() -> Array:
		return sim.mando.peticiones.filter(func(p: Peticion) -> bool: return p.estado == Peticion.Estado.PROPUESTA)
	verificar(_hasta(sim, 20.0, func() -> bool: return not propuesta.call().is_empty()), "propone")
	_segundos(sim, 3.0)
	verificar(_vivos(sim, reserva).all(func(u: Unidad) -> bool: return u.encargo == 0 and u.tarea == null), "y no mueve a nadie")
	verificar_igual(propuesta.call().size(), 1, "pregunta una sola vez")
	sim.ordenar(Orden.contestar(0, propuesta.call()[0].id, true))
	_segundos(sim, 2.0)
	verificar(_vivos(sim, reserva).all(func(u: Unidad) -> bool: return u.encargo > 0), "con el sí, van")
	var otra := _campo()
	_designar(otra, ARROJADO, Oficial.Permiso.PREGUNTA)
	reserva = _peloton(otra, FUSILEROS, 0, Vector2(18, 40), true)
	_atacar_el_frente(otra, 2)
	_hasta(otra, 20.0, func() -> bool: return not otra.mando.peticiones.is_empty() and otra.mando.peticiones[0].estado == Peticion.Estado.PROPUESTA)
	otra.ordenar(Orden.contestar(0, otra.mando.peticiones[0].id, false))
	_segundos(otra, 6.0)
	verificar(_vivos(otra, reserva).all(func(u: Unidad) -> bool: return u.encargo == 0), "con el no, se quedan")


func prueba_no_manda_a_nadie_a_morir() -> void:
	var sim := _campo()
	_designar(sim, METODICO)
	var reserva := _peloton(sim, FUSILEROS, 0, Vector2(18, 40), true)
	var mios := _atacar_el_frente(sim, 7)
	verificar(_hasta(sim, 20.0, func() -> bool:
		return sim.mando.peticiones.any(func(p: Peticion) -> bool: return p.motivo == &"retirada")), "propone que se retiren")
	verificar(_vivos(sim, reserva).all(func(u: Unidad) -> bool: return u.encargo == 0), "la reserva se queda: no alcanza")
	var pide: Peticion = sim.mando.peticiones.filter(func(p: Peticion) -> bool: return p.motivo == &"retirada")[0]
	verificar_igual(pide.estado, Peticion.Estado.PROPUESTA, "a los del jugador no los saca sin preguntar")
	sim.ordenar(Orden.contestar(0, pide.id, true))
	_segundos(sim, 2.0)
	verificar(_vivos(sim, mios).all(Repliegue.va), "con el sí, se repliegan")


func prueba_contra_un_blindado_manda_cohetes() -> void:
	var sim := _campo()
	_designar(sim, METODICO)
	var fusiles := _peloton(sim, FUSILEROS, 0, Vector2(18, 36), true)
	var cohetes := _peloton(sim, ANTIBLINDAJE, 0, Vector2(18, 50), true)
	_peloton(sim, FUSILEROS, 0, Vector2(70, 26))
	var carro := sim.crear_unidad(BLINDADO, 1, Vector2(104, 27))
	sim.ordenar(Orden.avanzar(1, [carro.id], Vector2(88, 27)))
	verificar(_hasta(sim, 20.0, func() -> bool: return _vivos(sim, cohetes).any(func(u: Unidad) -> bool: return u.encargo > 0)), "van los cohetes")
	var pide := _abiertas(sim)[0]
	verificar_igual(pide.tipo, Peticion.Tipo.BLINDADO, "pidieron ayuda contra un blindado")
	verificar(_vivos(sim, fusiles).all(func(u: Unidad) -> bool: return u.encargo == 0), "los fusileros no sirven para eso")


func prueba_la_artilleria_no_tira_junto_a_los_suyos() -> void:
	var sim := _campo()
	_designar(sim, ARTILLERO)
	var tubos := _peloton(sim, MORTEROS, 0, Vector2(35, 40), true)
	_atacar_el_frente(sim, 3)
	var cayeron: PackedVector2Array = []
	var cerca := INF
	for i in 40 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		for id in tubos:
			var tubo := sim.unidad(id)
			if tubo and tubo.tarea and tubo.tarea.tipo == Orden.Tipo.BOMBARDEAR and not cayeron.has(tubo.tarea.destino):
				cayeron.append(tubo.tarea.destino)
				for unidad in sim.unidades:
					if unidad.bando == 0:
						cerca = minf(cerca, unidad.posicion.distance_to(tubo.tarea.destino))
	verificar(not cayeron.is_empty(), "bombardea por radio")
	var radio: float = MORTEROS.miembros[0].arma.radio_explosion
	verificar(cerca > radio, "nunca encima de los propios: a %.1f m, radio %.1f" % [cerca, radio])


func prueba_el_avion_no_quema_a_los_suyos_ni_gasta_de_mas() -> void:
	var sim := _campo()
	_designar(sim, GENEROSO)
	_atacar_el_frente(sim, 3)
	var bombas: Array[Aeronave] = []
	verificar(_hasta(sim, 25.0, func() -> bool: return not sim.aviacion.naves.is_empty()), "manda algo")
	bombas.assign(sim.aviacion.naves)
	verificar_igual(bombas[0].bando, 0, "suyo")
	# Con menos de lo que vale la bomba, no.
	var otra := _campo()
	_designar(otra, EXACTA)
	_atacar_el_frente(otra, 1)
	_segundos(otra, 20.0)
	verificar(otra.aviacion.naves.is_empty(), "por un pelotón, la Exacta no gasta")
	# Y con los suyos cerca busca una franja que no los toque.
	var junta := _campo()
	_designar(junta, GENEROSO)
	var mios := _peloton(junta, FUSILEROS, 0, Vector2(70, 26))
	for id in mios:
		junta.unidad(id).datos = FUSILERO.duplicate()
		junta.unidad(id).datos.vida = 100000.0
		junta.unidad(id).vida = 100000.0
	for i in 3:
		_peloton(junta, DEL_INTERIOR, 1, Vector2(78 + i * 2, 24))
	var bomba := Aviacion.CATALOGO[Aviacion.AVION]
	for i in 15 * Simulacion.TICKS_POR_SEGUNDO:
		junta.avanzar()
		for nave in junta.aviacion.naves:
			if nave.datos != bomba:
				continue
			for unidad in _vivos(junta, mios):
				var hasta := unidad.posicion - nave.destino
				verificar(absf(hasta.dot(nave.rumbo)) > Aviacion.largo(bomba) / 2.0 or absf(hasta.dot(nave.rumbo.orthogonal())) > bomba.radio,
					"nadie propio queda en la franja")


func prueba_el_medico_de_la_reserva_va_por_el_herido() -> void:
	var sim := _campo()
	_designar(sim, ARROJADO)
	var medico := sim.crear_unidad(MEDICO, 0, Vector2(35, 26))
	medico.de_reserva = true
	var mios := _peloton(sim, FUSILEROS, 0, Vector2(70, 26))
	sim.unidad(mios[0]).vida = 0.0
	sim.unidad(mios[0]).sin_remedio = false
	verificar(_hasta(sim, 6.0, func() -> bool: return medico.encargo > 0), "va por él")
	verificar(_hasta(sim, 40.0, func() -> bool: return sim.unidad(mios[0]) != null), "y lo levanta")


func prueba_el_blindado_roto_va_al_taller_y_vuelve() -> void:
	var sim := _campo()
	_designar(sim, CAZADORA)
	var carro := sim.crear_unidad(BLINDADO, 0, Vector2(40, 45))
	carro.de_reserva = true
	carro.vida = BLINDADO.vida * 0.3
	verificar(_hasta(sim, 6.0, func() -> bool: return Repliegue.va(carro)), "lo llama al taller")
	verificar(_hasta(sim, 90.0, func() -> bool: return carro.vida > BLINDADO.vida * 0.9), "lo reparan")
	verificar(_hasta(sim, 45.0, func() -> bool: return carro.posicion.distance_to(Vector2(40, 45)) < 5.0 and carro.encargo == 0),
		"vuelve a donde estaba: %s" % carro.posicion)


func prueba_recluta_solo_con_permiso_y_sin_dejar_en_cero() -> void:
	var sim := _campo()
	var oficial := _designar(sim, METODICO, Oficial.Permiso.TODO)
	sim.economia.suministros[0] = 500
	_atacar_el_frente(sim, 2)
	var pidio := func() -> bool: return sim.edificios.any(func(e: Edificio) -> bool: return e.bando == 0 and not e.cola.is_empty())
	verificar(_hasta(sim, 25.0, pidio), "sin a quién mandar, recluta")
	verificar(sim.economia.suministros[0] >= oficial.datos.ahorro, "y deja lo del jugador: %d" % sim.economia.suministros[0])
	var otra := _campo()
	_designar(otra, METODICO)
	_atacar_el_frente(otra, 2)
	_segundos(otra, 12.0)
	verificar(not otra.edificios.any(func(e: Edificio) -> bool: return not e.cola.is_empty()), "sin permiso, no gasta")
	verificar(otra.mando.peticiones.any(func(p: Peticion) -> bool: return p.motivo == &"reclutar"), "lo propone")


func prueba_ante_una_ofensiva_forma_a_la_reserva() -> void:
	var sim := _campo()
	_designar(sim, METODICO)
	var reservas: Array[PackedInt32Array] = [_peloton(sim, FUSILEROS, 0, Vector2(16, 40), true), _peloton(sim, ASALTO, 0, Vector2(20, 40), true)]
	sim.ordenar(Orden.alerta(0, Vector2(145, 48)))
	_segundos(sim, 25.0)
	var casa := sim.nucleo(0).centro()
	for ids in reservas:
		for unidad in _vivos(sim, ids):
			verificar(unidad.posicion.x > casa.x + 15.0 and unidad.posicion.distance_to(casa) < 60.0,
				"delante del Puesto: %s" % unidad.posicion)
			verificar(unidad.frente.dot(Vector2.RIGHT) > 0.5, "viendo hacia donde vienen: %s" % unidad.frente)
	sim.ordenar(Orden.alerta(0, Vector2.INF))
	_segundos(sim, 25.0)
	verificar(_vivos(sim, reservas[0]).all(func(u: Unidad) -> bool: return u.encargo == 0 and u.posicion.x < 30.0), "pasada la alerta, vuelven")


func prueba_los_que_salen_del_cuartel_quedan_de_reserva() -> void:
	var sim := _campo()
	var cuartel := _sede(sim, DatosOficial.Rama.INFANTERIA)
	sim.ordenar(Orden.reunir(0, cuartel.id, Vector2(30, 30)))
	sim.ordenar(Orden.reclutar(0, cuartel.id, cuartel.datos.recluta.size()))
	verificar(_hasta(sim, 60.0, func() -> bool: return not sim.unidades.is_empty()), "salen")
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.de_reserva and u.tarea != null), "de reserva y camino a su reunión")
	var ids: PackedInt32Array = sim.unidades.map(func(u: Unidad) -> int: return u.id)
	sim.ordenar(Orden.mover(0, ids, Vector2(40, 40)))
	sim.avanzar()
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return not u.de_reserva), "con una orden del jugador dejan de serlo")
	sim.ordenar(Orden.reserva(0, ids, true))
	sim.avanzar()
	verificar(sim.unidades.all(func(u: Unidad) -> bool: return u.de_reserva and u.tarea != null), "y se pueden devolver sin que dejen lo que hacen")


func prueba_un_grito_pone_a_cubierto_a_los_de_al_lado() -> void:
	var sim := _campo()
	# Junto al muro, pero del lado equivocado: ven al norte y el enemigo viene del sur.
	var mios := _peloton(sim, FUSILEROS, 0, Vector2(63.5, 48.5))
	for id in mios:
		sim.unidad(id).frente = Vector2.ZERO
		sim.unidad(id).mirando = Vector2.UP
	_segundos(sim, 2.0)
	sim.crear_unidad(FUSILERO, 1, Vector2(60, 82))
	var voz := {}
	for i in 60:
		sim.avanzar()
		for evento in sim.eventos:
			if evento.tipo == Simulacion.Evento.VOZ and evento.bando == 0:
				voz = evento
		if voz:
			break
	verificar_igual(voz.get("clase"), Voces.CONTACTO, "alguien lo canta")
	verificar(mios.has(voz.get("contesta", 0)), "y otro le contesta")
	verificar(_vivos(sim, mios).all(func(u: Unidad) -> bool: return u.alerta.dot(Vector2.DOWN) > 0.7), "todos saben por dónde viene")


func prueba_cubren_a_quien_esta_clavado() -> void:
	var sim := _campo()
	var clavado := sim.crear_unidad(FUSILERO, 0, Vector2(60, 50))
	var amigo := sim.crear_unidad(FUSILERO, 0, Vector2(60, 56))
	var lejos := sim.crear_unidad(FUSILERO, 1, Vector2(86, 50))
	var cerca := sim.crear_unidad(FUSILERO, 1, Vector2(80, 60))
	for unidad: Unidad in [clavado, amigo, lejos, cerca]:
		unidad.datos = FUSILERO.duplicate()
		unidad.datos.vida = 100000.0
		unidad.vida = 100000.0
		unidad.mantener = true
	cerca.sin_fuego = true
	_segundos(sim, 2.0)
	verificar_igual(amigo.objetivo, cerca.id, "le tira al más próximo")
	lejos.objetivo = clavado.id
	var cambia := false
	var menos := 1.0
	for i in 40:
		clavado.supresion = 1.0
		amigo.supresion = 0.0
		lejos.supresion = 0.0
		sim.avanzar()
		cambia = cambia or amigo.objetivo == lejos.id
		menos = minf(menos, clavado.supresion)
	verificar_igual(lejos.objetivo, clavado.id, "el de lejos lo tiene clavado")
	verificar(cambia, "y su compañero deja al otro para cubrirlo")
	verificar(menos < 1.0 - Voces.ALIVIO + 0.15, "al saberse cubierto se repone: %.2f" % menos)


func prueba_cada_quien_lo_cubre_de_uno_distinto() -> void:
	var sim := _campo()
	var clavado := sim.crear_unidad(FUSILERO, 0, Vector2(60, 50))
	var amigos: Array[Unidad] = [sim.crear_unidad(FUSILERO, 0, Vector2(58, 56)), sim.crear_unidad(FUSILERO, 0, Vector2(62, 56))]
	var rivales: Array[Unidad] = [sim.crear_unidad(FUSILERO, 1, Vector2(84, 50)), sim.crear_unidad(FUSILERO, 1, Vector2(84, 55))]
	for unidad: Unidad in [clavado] + amigos + rivales:
		unidad.datos = FUSILERO.duplicate()
		unidad.datos.vida = 100000.0
		unidad.vida = 100000.0
		unidad.mantener = true
	var cubiertos := {}
	for i in 60:
		clavado.supresion = 1.0
		for unidad: Unidad in amigos + rivales:
			unidad.supresion = 0.0
		for rival in rivales:
			rival.objetivo = clavado.id
		for amigo in amigos:
			amigo.objetivo = 0
		sim.avanzar()
		var piden := amigos.map(func(u: Unidad) -> int: return u.pedido if sim.tick < u.pedido_hasta else 0)
		if not piden.has(0):
			cubiertos[piden[0]] = true
			cubiertos[piden[1]] = true
			break
	verificar_igual(cubiertos.size(), 2, "cada compañero toma a uno")


func prueba_se_guarda_a_media_peticion() -> void:
	var sim := _campo(7)
	_designar(sim, METODICO)
	_designar(sim, ARTILLERO)
	for i in 3:
		_peloton(sim, FUSILEROS, 0, Vector2(16 + i * 4, 40), true)
	_peloton(sim, MORTEROS, 0, Vector2(35, 50), true)
	_atacar_el_frente(sim, 2)
	verificar(_hasta(sim, 20.0, func() -> bool: return sim.mando.oficial(0, 0).atendidas > 0), "ya van en camino")
	var guardada := EstadoPartida.guardar(sim)
	var otra := EstadoPartida.restaurar(guardada, _suelo())
	verificar(otra != null, "se abre")
	verificar_igual(otra.huella(), sim.huella(), "igual que estaba")
	for i in 20 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		otra.avanzar()
	verificar_igual(otra.huella(), sim.huella(), "y sigue igual 20 segundos después")
	verificar(otra.mando.oficial(0, 0).datos == LITORAL.oficiales[METODICO], "con el mismo comandante")
