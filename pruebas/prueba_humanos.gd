extends Caso
## Arrastrar heridos, rendirse y prisioneros: DISENO.md, "Heridos a cuestas y prisioneros".

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const MEDICO := preload("res://datos/unidades/medico.tres")
const BLINDADO := preload("res://datos/unidades/blindado.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const Evento := Simulacion.Evento


## 80 x 50, con un muro bajo de ocho metros junto a donde cae el herido.
func _campo(con_muro := false) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 50:
		var fila := ".".repeat(80)
		if con_muro and y >= 20 and y < 28:
			fila = fila.substr(0, 26) + "+" + fila.substr(27)
		datos.filas.append(fila)
	return Simulacion.new(MapaSim.desde_datos(datos))


func _segundos(sim: Simulacion, cuantos: float) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()
		eventos.append_array(sim.eventos)
	return eventos


func _cuantos(eventos: Array[Dictionary], tipo: Evento) -> int:
	return eventos.filter(func(e: Dictionary) -> bool: return e.tipo == tipo).size()


func _derribado(sim: Simulacion, bando: int, lugar: Vector2) -> Unidad:
	var unidad := sim.crear_unidad(FUSILERO, bando, lugar)
	unidad.vida = 0.0
	sim.avanzar()
	return unidad


## Alguien que se ve pero no dispara.
func _mudo(sim: Simulacion, bando: int, lugar: Vector2) -> Unidad:
	var unidad := sim.crear_unidad(FUSILERO, bando, lugar)
	unidad.listo_en = 1000000
	return unidad


## Un fusilero solo, malherido y clavado, con dos enemigos enfrente que no disparan.
func _acorralado(sim: Simulacion) -> Unidad:
	_mudo(sim, 1, Vector2(40.5, 24.5))
	_mudo(sim, 1, Vector2(40.5, 27.5))
	var solo := _mudo(sim, 0, Vector2(20.5, 25.5))
	_segundos(sim, 0.5)
	_apurar(sim, solo)
	return solo


func _apurar(sim: Simulacion, unidad: Unidad) -> void:
	unidad.vida = unidad.datos.vida * 0.3
	unidad.supresion = 1.0
	unidad.bajo_fuego_en = sim.tick


func prueba_con_la_orden_uno_lo_lleva_con_el_medico() -> void:
	var sim := _campo()
	sim.crear_unidad(MEDICO, 0, Vector2(20.5, 25.5))
	var caido := _derribado(sim, 0, Vector2(50.5, 25.5))
	var ids: PackedInt32Array = [sim.crear_unidad(FUSILERO, 0, Vector2(48.5, 25.5)).id,
		sim.crear_unidad(FUSILERO, 0, Vector2(60.5, 25.5)).id]
	sim.ordenar(Orden.arrastrar(0, ids, caido.id))
	_segundos(sim, 4.0)
	verificar_igual(sim.unidad(ids[0]).arrastra, caido.id, "va el más cercano")
	verificar(sim.unidad(ids[1]).tarea == null, "y solo él")
	verificar(sim.unidad(ids[0]).sujeta and caido.posicion.x < 49.5, "lo trae a rastras: %s" % caido.posicion)
	verificar(caido.posicion.distance_to(sim.unidad(ids[0]).posicion) < 1.0, "junto a él")
	var eventos := _segundos(sim, 24.0)
	verificar_igual(_cuantos(eventos, Evento.SALVADO), 1, "el médico lo levanta")
	verificar(sim.unidad(ids[0]).tarea == null and sim.unidad(ids[0]).arrastra == 0, "y el otro termina")


func prueba_en_el_hospital_se_levanta_sin_medico() -> void:
	var sim := _campo()
	sim.crear_edificio(HOSPITAL, 0, Vector2i(10, 20))
	var caido := _derribado(sim, 0, Vector2(40.5, 25.5))
	var lleva := sim.crear_unidad(FUSILERO, 0, Vector2(42.5, 25.5))
	sim.ordenar(Orden.arrastrar(0, [lleva.id], caido.id))
	verificar_igual(_cuantos(_segundos(sim, 35.0), Evento.SALVADO), 1, "lo levantan ahí")


func prueba_una_orden_nueva_hace_que_lo_suelte() -> void:
	var sim := _campo()
	sim.crear_unidad(MEDICO, 0, Vector2(10.5, 25.5))
	for orden: String in ["mover", "alto", "mantener"]:
		var caido := _derribado(sim, 0, Vector2(60.5, 25.5))
		var lleva := sim.crear_unidad(FUSILERO, 0, Vector2(60.5, 27.5))
		sim.ordenar(Orden.arrastrar(0, [lleva.id], caido.id))
		_segundos(sim, 3.0)
		verificar(lleva.sujeta, "%s: lo lleva" % orden)
		match orden:
			"mover":
				sim.ordenar(Orden.mover(0, [lleva.id], Vector2(70.5, 40.5)))
			"alto":
				sim.ordenar(Orden.alto(0, [lleva.id]))
			"mantener":
				sim.ordenar(Orden.mantener(0, [lleva.id]))
		sim.avanzar()
		var donde := caido.posicion
		verificar(not lleva.sujeta and lleva.arrastra == 0, "%s: lo suelta en el mismo tick" % orden)
		_segundos(sim, 5.0)
		verificar_igual(caido.posicion, donde, "%s: y ahí se queda" % orden)
		if orden == "mover":
			verificar(lleva.posicion.distance_to(Vector2(70.5, 40.5)) < 5.0, "va a donde se le dijo")
		caido.muere_en = sim.tick
		sim.ordenar(Orden.mover(0, [lleva.id], Vector2(5.5, 5.5)))
		_segundos(sim, 16.0)


func prueba_sin_ordenes_lo_ponen_a_cubierto_y_vuelven() -> void:
	var sim := _campo(true)
	var suyos: Array[Unidad] = []
	for y: float in [22.5, 24.5, 26.5]:
		suyos.append(_mudo(sim, 0, Vector2(25.5, y)))
	_mudo(sim, 1, Vector2(60.5, 24.5))
	_segundos(sim, 1.0)
	var caido := _derribado(sim, 0, Vector2(30.5, 18.5))
	verificar(not sim.mapa.mejor_cobertura(Vector2i(caido.posicion)), "cayó al descubierto")
	var ayudo := false
	for i in 300:
		sim.avanzar()
		ayudo = ayudo or suyos.any(func(u: Unidad) -> bool: return u.sujeta)
		for unidad in suyos:
			verificar(unidad.posicion.distance_to(unidad.ancla) <= Rescate.RADIO + 1.0, "sin irse lejos de lo que cuida")
	verificar(ayudo, "alguien fue por él")
	verificar(sim.mapa.mejor_cobertura(Vector2i(caido.posicion.floor())) != MapaSim.Cobertura.NINGUNA
		or sim.mapa.mejor_cobertura(Vector2i(caido.posicion.floor() - Vector2(0.9, 0))) != MapaSim.Cobertura.NINGUNA,
		"quedó a cubierto: %s" % caido.posicion)
	for unidad in suyos:
		verificar(unidad.arrastra == 0 and unidad.posicion.distance_to(unidad.ancla) <= IASoldado.RADIO + 0.5, "todos en su sitio")


func prueba_ni_quien_mantiene_ni_quien_va_de_camino_se_distrae() -> void:
	var sim := _campo(true)
	var suyos: Array[Unidad] = []
	for y: float in [22.5, 24.5, 26.5]:
		suyos.append(_mudo(sim, 0, Vector2(25.5, y)))
	_mudo(sim, 1, Vector2(60.5, 24.5))
	sim.ordenar(Orden.mantener(0, [suyos[0].id, suyos[1].id, suyos[2].id]))
	_segundos(sim, 1.0)
	_derribado(sim, 0, Vector2(30.5, 18.5))
	var camina := _mudo(sim, 0, Vector2(28.5, 16.5))
	sim.ordenar(Orden.mover(0, [camina.id], Vector2(28.5, 45.5)))
	for i in 160:
		sim.avanzar()
		for unidad: Unidad in suyos + [camina]:
			verificar(unidad.arrastra == 0, "la %d no se distrae" % unidad.id)
	verificar(camina.posicion.distance_to(Vector2(28.5, 45.5)) < 5.0, "y llega")


func prueba_se_rinde_solo_herido_y_rodeado() -> void:
	var sim := _campo()
	var solo := _acorralado(sim)
	var eventos := _segundos(sim, 1.0)
	verificar_igual(_cuantos(eventos, Evento.RENDIDO), 1, "se rinde")
	verificar(sim.unidad(solo.id) == null and sim.rendido(solo.id) == solo, "ya no combate")
	verificar_igual(sim.tropas(0), 0, "ni ocupa lugar en la tropa")
	for caso: String in ["sano", "sin fuego", "acompañado", "contra uno"]:
		var otra := _campo()
		var firme := _acorralado(otra)
		match caso:
			"sano":
				firme.vida = FUSILERO.vida
			"sin fuego":
				firme.supresion = 0.0
			"acompañado":
				_mudo(otra, 0, Vector2(18.5, 25.5))
			"contra uno":
				otra.unidades[0].vida = 0.0
		verificar_igual(_cuantos(_segundos(otra, 1.0), Evento.RENDIDO), 0, "%s, no" % caso)


func prueba_quien_tiene_una_orden_nunca_se_rinde() -> void:
	for caso: String in ["mover", "avanzar", "atacar", "mantener"]:
		var sim := _campo()
		var solo := _acorralado(sim)
		match caso:
			"mover":
				sim.ordenar(Orden.mover(0, [solo.id], Vector2(20.5, 5.5)))
			"avanzar":
				sim.ordenar(Orden.avanzar(0, [solo.id], Vector2(45.5, 25.5)))
			"atacar":
				sim.ordenar(Orden.atacar(0, [solo.id], sim.unidades[0].id))
			"mantener":
				sim.ordenar(Orden.mantener(0, [solo.id]))
		sim.avanzar()
		for i in 40:
			_apurar(sim, solo)
			sim.avanzar()
			verificar(sim.rendidos.is_empty(), "%s: sigue con su orden" % caso)


func prueba_lo_toman_prisionero_y_camina_a_la_base() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 22))
	var solo := _acorralado(sim)
	_segundos(sim, 1.0)
	sim.ordenar(Orden.mover(1, [sim.unidades[0].id], solo.posicion))
	var antes := sim.economia.suministros[1]
	var eventos := _segundos(sim, 6.0)
	verificar_igual(_cuantos(eventos, Evento.PRESO), 1, "basta con llegar a su lado")
	eventos = _segundos(sim, 30.0)
	verificar_igual(_cuantos(eventos, Evento.ENTREGADO), 1, "llega solo a la base")
	verificar(sim.rendidos.is_empty() and sim.presos[1] == 1, "y se cuenta")
	verificar(sim.economia.suministros[1] >= antes + Cautivos.INFORMES, "lo que cuenta vale suministros")


func prueba_los_suyos_lo_liberan_y_si_nadie_va_se_escapa() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 22))
	var solo := _acorralado(sim)
	_segundos(sim, 1.0)
	sim.ordenar(Orden.mover(1, [sim.unidades[0].id], solo.posicion))
	_segundos(sim, 8.0)
	verificar_igual(solo.captor, 1, "va preso")
	var amigo := _mudo(sim, 0, solo.posicion + Vector2(4, 0))
	verificar_igual(_cuantos(_segundos(sim, 3.0), Evento.LIBRE), 1, "uno de los suyos lo libera")
	verificar(sim.unidad(solo.id) == solo and amigo.vida > 0.0, "y vuelve a la partida")
	sim.ordenar(Orden.mover(0, [solo.id], Vector2(40.5, 45.5)))
	_segundos(sim, 0.2)
	verificar(solo.se_mueve(), "obedece otra vez")
	var otra := _campo()
	var olvidado := _acorralado(otra)
	_segundos(otra, 1.0)
	otra.ordenar(Orden.mover(1, [otra.unidades[0].id, otra.unidades[1].id], Vector2(75.5, 5.5)))
	var eventos := _segundos(otra, 40.0)
	verificar_igual(_cuantos(eventos, Evento.LIBRE), 1, "si nadie va por él, se escapa")
	verificar(otra.unidad(olvidado.id) != null, "y sigue siendo de los suyos")


func prueba_un_soldado_sin_ordenes_va_por_el_y_vuelve() -> void:
	var sim := _campo()
	var solo := _acorralado(sim)
	_segundos(sim, 1.0)
	verificar(not sim.rendidos.is_empty(), "se rindió")
	sim.unidades.clear()
	sim._por_id.clear()
	var guardia := sim.crear_unidad(FUSILERO, 1, Vector2(28.5, 25.5))
	var tanque := sim.crear_unidad(BLINDADO, 1, Vector2(20.5, 29.5))
	_segundos(sim, 6.0)
	verificar_igual(solo.captor, 1, "va a tomarlo")
	_segundos(sim, 4.0)
	verificar(guardia.posicion.distance_to(Vector2(28.5, 25.5)) < 1.0, "y vuelve a su sitio: %s" % guardia.posicion)
	verificar(tanque.va_por == 0, "un vehículo no")


func prueba_guardar_a_media_faena() -> void:
	var sim := _campo()
	sim.crear_edificio(PUESTO, 1, Vector2i(70, 22))
	sim.crear_unidad(MEDICO, 0, Vector2(5.5, 40.5))
	var solo := _acorralado(sim)
	_segundos(sim, 1.0)
	sim.ordenar(Orden.mover(1, [sim.unidades[1].id], solo.posicion))
	var caido := _derribado(sim, 0, Vector2(30.5, 45.5))
	var lleva := _mudo(sim, 0, Vector2(31.5, 45.5))
	sim.ordenar(Orden.arrastrar(0, [lleva.id], caido.id))
	_segundos(sim, 5.0)
	verificar(lleva.sujeta and not sim.rendidos.is_empty(), "hay uno a rastras y un rendido")
	var datos := DatosMapa.new()
	for y in 50:
		datos.filas.append(".".repeat(80))
	var bytes: Dictionary = bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim)))
	var copia := EstadoPartida.restaurar(bytes, MapaSim.desde_datos(datos))
	verificar_igual(copia.huella(), sim.huella(), "la misma huella")
	for i in 600:
		sim.avanzar()
		copia.avanzar()
	verificar_igual(copia.huella(), sim.huella(), "y sigue igual")
	verificar_igual(copia.presos, sim.presos, "con los mismos prisioneros")
