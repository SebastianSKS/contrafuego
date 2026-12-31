extends Caso
## Juega de verdad: manda clics y teclas al juego completo.

const DT := 1.0 / 60.0

const OCHO: PackedStringArray = ["fusilero", "fusilero", "fusilero", "fusilero",
	"ametrallador", "ametrallador", "antiblindaje", "antiblindaje"]

var _juego: Node3D
var _camara: CamaraRts


## Sin comandante, para que el rival no construya ni capture en medio de la prueba.
func _abrir(con_comandante := false) -> void:
	arbol.root.size = Vector2i(1600, 900)
	_juego = load("res://principal.tscn").instantiate()
	# Ocho por bando y de los tres tipos, para tener qué elegir.
	var ocho: Array[DatosUnidad] = []
	for nombre in OCHO:
		ocho.append(load("res://datos/unidades/%s.tres" % nombre))
	_juego.unidades_iniciales = ocho
	arbol.root.add_child(_juego)
	Ritmo.valor = 1.0
	# Sin camiones que lleguen solos: casi todas cuentan unidades.
	_juego.simulacion.economia.convoyes.activos = false
	if not con_comandante:
		_juego.comandante = null
	_camara = _juego.get_node("Camara")
	_camara.bordes_activos = false
	_juego.set_process(false)
	_camara.set_process(false)
	_avanzar(0.1)


func _avanzar(segundos: float) -> void:
	for i in ceili(segundos / DT):
		_camara._process(DT)
		_juego._process(DT)


func _boton(boton: MouseButton, donde: Vector2, pulsado: bool, mayus := false, doble := false) -> void:
	var evento := InputEventMouseButton.new()
	evento.button_index = boton
	evento.position = donde
	evento.pressed = pulsado
	evento.shift_pressed = mayus
	evento.double_click = doble
	arbol.root.push_input(evento)


func _clic(donde: Vector2, boton := MOUSE_BUTTON_LEFT, mayus := false) -> void:
	_boton(boton, donde, true, mayus)
	_boton(boton, donde, false, mayus)


func _arrastrar(desde: Vector2, hasta: Vector2, mayus := false) -> void:
	_boton(MOUSE_BUTTON_LEFT, desde, true, mayus)
	var evento := InputEventMouseMotion.new()
	evento.position = hasta
	evento.relative = hasta - desde
	arbol.root.push_input(evento)
	_boton(MOUSE_BUTTON_LEFT, hasta, false, mayus)


func _tecla(tecla: Key, ctrl := false) -> void:
	for pulsada: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		evento.ctrl_pressed = ctrl
		evento.pressed = pulsada
		arbol.root.push_input(evento)


func _en_pantalla(id: int) -> Vector2:
	var lugar: Vector2 = _juego.simulacion.unidad(id).posicion
	return _camara.unproject_position(Vector3(lugar.x, 0.9, lugar.y))


func _suelo(punto: Vector2) -> Vector2:
	return _camara.unproject_position(Vector3(punto.x, 0.0, punto.y))


func _elegidas() -> Array:
	var ids := Array(_juego.seleccion.ids())
	ids.sort()
	return ids


func prueba_clic_elige_y_en_vacio_suelta() -> void:
	_abrir()
	for id in range(1, 9):
		_clic(_en_pantalla(id))
		verificar_igual(_elegidas(), [id], "clic sobre la unidad %d" % id)
	_clic(_suelo(Vector2(30, 112)))
	verificar_igual(_elegidas(), [], "clic en el suelo")
	_juego.free()


func prueba_mayus_suma_y_quita() -> void:
	_abrir()
	_clic(_en_pantalla(1))
	_clic(_en_pantalla(5), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [1, 5], "suma")
	_clic(_en_pantalla(1), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [5], "quita")
	_clic(_suelo(Vector2(30, 112)), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [5], "Mayús en vacío no pierde la selección")
	_juego.free()


func prueba_caja_en_cualquier_sentido() -> void:
	_abrir()
	var marco := Rect2(_en_pantalla(1), Vector2.ZERO)
	for id in range(2, 9):
		marco = marco.expand(_en_pantalla(id))
	marco = marco.grow(30)
	for sentido: Array in [[marco.position, marco.end], [marco.end, marco.position]]:
		_clic(_suelo(Vector2(30, 112)))
		_arrastrar(sentido[0], sentido[1])
		verificar_igual(_elegidas(), range(1, 9), "caja con todos")
	_arrastrar(_en_pantalla(3) - Vector2(9, 9), _en_pantalla(3) + Vector2(9, 9))
	verificar_igual(_elegidas(), [3], "caja chica sobre uno")
	_juego.free()


func prueba_doble_clic_elige_el_mismo_tipo() -> void:
	_abrir()
	for caso: Array in [[1, [1, 2, 3, 4]], [6, [5, 6]], [7, [7, 8]]]:
		_clic(_en_pantalla(caso[0]))
		_boton(MOUSE_BUTTON_LEFT, _en_pantalla(caso[0]), true, false, true)
		_boton(MOUSE_BUTTON_LEFT, _en_pantalla(caso[0]), false)
		verificar_igual(_elegidas(), caso[1], "doble clic en la unidad %d" % caso[0])
	_juego.free()


func prueba_no_se_eligen_enemigos() -> void:
	_abrir()
	var enemigo: Unidad = _juego.simulacion.crear_unidad(
		load("res://datos/unidades/fusilero.tres"), 1, Vector2(28, 111))
	_avanzar(0.1)
	_clic(_en_pantalla(enemigo.id))
	verificar_igual(_elegidas(), [], "clic sobre un enemigo")
	_arrastrar(Vector2(2, 2), Vector2(1598, 898))
	verificar_igual(_elegidas(), range(1, 9), "la caja ignora al enemigo")
	_juego.free()


func prueba_grupos() -> void:
	_abrir()
	_clic(_en_pantalla(2))
	_clic(_en_pantalla(7), MOUSE_BUTTON_LEFT, true)
	_tecla(KEY_3, true)
	_clic(_en_pantalla(4))
	_tecla(KEY_5)
	verificar_igual(_elegidas(), [4], "un grupo sin crear no cambia nada")
	_tecla(KEY_3)
	verificar_igual(_elegidas(), [2, 7], "llama al grupo 3")
	_camara.ir_a(Vector2(100, 30))
	_avanzar(1.5)
	_tecla(KEY_3)
	_tecla(KEY_3)
	_avanzar(1.5)
	verificar(_camara.foco().distance_to(Vector2(22, 106)) < 5.0, "doble 3 lleva la cámara al grupo")
	_juego.free()


func prueba_clic_derecho_mueve_y_se_ve_al_instante() -> void:
	_abrir()
	var destino := Vector2(27.3, 111.2)
	var unidad: Unidad = _juego.simulacion.unidad(1)
	var inicio := unidad.posicion
	_clic(_en_pantalla(1))
	_clic(_suelo(destino), MOUSE_BUTTON_RIGHT)
	verificar_igual(_juego.get_node("VistaOrdenes").marcas_activas(), 1, "marca sin esperar al tick")
	_avanzar(0.1)
	verificar(unidad.posicion != inicio, "reacciona en 100 ms o menos")
	_avanzar(5.0)
	verificar(unidad.posicion.distance_to(destino) < 0.05, "llegó a %s" % unidad.posicion)
	_juego.free()


func prueba_mayus_encadena_y_s_detiene() -> void:
	_abrir()
	var unidad: Unidad = _juego.simulacion.unidad(2)
	_clic(_en_pantalla(2))
	_clic(_suelo(Vector2(27, 110)), MOUSE_BUTTON_RIGHT, true)
	_clic(_suelo(Vector2(20, 111)), MOUSE_BUTTON_RIGHT, true)
	_avanzar(0.1)
	verificar_igual(unidad.pendientes.size(), 1, "un destino en espera")
	_tecla(KEY_S)
	_avanzar(0.1)
	var lugar := unidad.posicion
	_avanzar(1.0)
	verificar_igual(unidad.posicion, lugar, "S lo detiene")
	_juego.free()


func prueba_en_pausa_se_ordena_pero_no_avanza() -> void:
	_abrir()
	var unidad: Unidad = _juego.simulacion.unidad(1)
	var inicio := unidad.posicion
	_tecla(KEY_SPACE)
	_clic(_en_pantalla(1))
	_clic(_suelo(Vector2(27, 110)), MOUSE_BUTTON_RIGHT)
	_avanzar(1.0)
	verificar_igual(unidad.posicion, inicio, "quieto en pausa")
	verificar(_juego.get_node("Interfaz/Pausa").visible, "se avisa la pausa")
	_tecla(KEY_SPACE)
	_avanzar(4.0)
	verificar(unidad.posicion.distance_to(Vector2(27, 110)) < 0.05, "al reanudar obedece")
	_juego.free()


func prueba_clic_en_el_rio_lleva_a_la_orilla() -> void:
	_abrir()
	_camara.ir_a(Vector2(45, 50))
	_avanzar(1.5)
	var sim: Simulacion = _juego.simulacion
	var agua := Vector2(45.5, 47.5)
	while sim.mapa.tipo(Vector2i(agua)) != MapaSim.Celda.AGUA:
		agua.y += 1.0
	# Hay enemigos cerca del río: aquí solo importa a dónde llega.
	sim.unidad(1).vida = 100000.0
	_juego.seleccion.elegir([1])
	_clic(_suelo(agua), MOUSE_BUTTON_RIGHT)
	_avanzar(40.0)
	# Al llegar puede cubrirse cerca; lo que cuida es la orilla.
	var orilla := sim.unidad(1).ancla
	var final := sim.unidad(1).posicion
	verificar(sim.mapa.es_transitable(Vector2i(final)), "termina en tierra")
	verificar(orilla.distance_to(agua) < 6.0, "en la orilla cercana: %s" % orilla)
	verificar(final.distance_to(orilla) <= IASoldado.RADIO, "y no se aleja de ella")
	_juego.free()


func prueba_se_dibujan_las_rutas_de_muchos_soldados() -> void:
	_abrir()
	var vista: VistaOrdenes = _juego.get_node("VistaOrdenes")
	var ids: PackedInt32Array = range(1, 9)
	_juego.seleccion.elegir(ids)
	for i in 12:
		_juego.simulacion.ordenar(Orden.mover(0, ids, Vector2(20 + i % 2 * 8, 112), true))
	_avanzar(0.1)
	var esperadas := 0
	for unidad: Unidad in _juego.simulacion.unidades:
		esperadas += unidad.ruta.size() + unidad.pendientes.size()
	verificar(esperadas > 64, "supera el espacio inicial: %d" % esperadas)
	verificar_igual(vista.franjas_visibles(), esperadas, "un tramo dibujado por punto")
	_juego.seleccion.elegir([])
	_avanzar(0.1)
	verificar_igual(vista.franjas_visibles(), 0, "sin selección no se dibujan")
	_juego.free()


func _enemigo(lugar: Vector2) -> Unidad:
	var datos: DatosUnidad = load("res://datos/unidades/fusilero.tres").duplicate()
	datos.vida = 100000.0
	var enemigo: Unidad = _juego.simulacion.crear_unidad(datos, 1, lugar)
	_avanzar(0.4)
	return enemigo


func prueba_clic_derecho_en_un_enemigo_ordena_atacar() -> void:
	_abrir()
	var enemigo := _enemigo(Vector2(30, 104))
	var unidad: Unidad = _juego.simulacion.unidad(1)
	_clic(_en_pantalla(1))
	_clic(_en_pantalla(enemigo.id), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.ATACAR, "orden de atacar")
	verificar_igual(unidad.tarea.objetivo if unidad.tarea else 0, enemigo.id, "a ese enemigo")
	_avanzar(2.0)
	verificar(_juego.get_node("Interfaz/BarrasVida").barras_visibles() > 0, "se ven barras de vida")
	verificar(enemigo.vida < enemigo.datos.vida, "le hace daño")
	_juego.free()


func prueba_a_y_clic_avanza_atacando() -> void:
	_abrir()
	var unidad: Unidad = _juego.simulacion.unidad(1)
	_tecla(KEY_A)
	_clic(_en_pantalla(1))
	verificar_igual(_elegidas(), [1], "A sin selección no cambia el clic")
	_tecla(KEY_A)
	_clic(_suelo(Vector2(28, 111)))
	_avanzar(0.1)
	verificar(unidad.tarea != null and unidad.tarea.tipo == Orden.Tipo.AVANZAR, "avanza atacando")
	verificar_igual(_elegidas(), [1], "no pierde la selección")
	for cancelar: Callable in [_tecla.bind(KEY_ESCAPE),
			_clic.bind(_suelo(Vector2(20, 100)), MOUSE_BUTTON_RIGHT)]:
		var antes := unidad.tarea
		_tecla(KEY_A)
		cancelar.call()
		_avanzar(0.1)
		verificar(unidad.tarea == antes, "cancelar no da ninguna orden")
	_clic(_suelo(Vector2(30, 112)))
	verificar_igual(_elegidas(), [], "tras cancelar, el clic vuelve a elegir")
	_juego.free()


## Arrastrar con el botón derecho los forma en esa línea; sin arrastrar solo van ahí.
func prueba_arrastrar_con_el_derecho_forma_una_linea() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var ordenes: VistaOrdenes = _juego.get_node("VistaOrdenes")
	_juego.seleccion.elegir([1, 2, 3, 4])
	var desde := Vector2(22, 108)
	var hasta := Vector2(32, 108)
	_boton(MOUSE_BUTTON_RIGHT, _suelo(desde), true)
	_avanzar(0.1)
	verificar(sim.unidad(1).tarea != null and sim.unidad(1).tarea.frente == Vector2.ZERO, "salen en cuanto se pulsa")
	verificar(ordenes.linea_previa.is_empty(), "sin arrastrar no hay línea")
	var mueve := InputEventMouseMotion.new()
	mueve.position = _suelo(hasta)
	arbol.root.push_input(mueve)
	_avanzar(0.05)
	verificar_igual(ordenes.linea_previa.get("lugares", {}).size(), 4, "enseña el lugar de los cuatro")
	var previa: Dictionary = ordenes.linea_previa.lugares.duplicate()
	_boton(MOUSE_BUTTON_RIGHT, _suelo(hasta), false)
	_avanzar(0.1)
	for id in range(1, 5):
		var tarea := sim.unidad(id).tarea
		verificar(tarea != null and tarea.destino.distance_to(previa[id]) < 0.1, "va a donde se enseñó")
		verificar(tarea != null and tarea.frente.distance_to(Vector2(0, -1)) < 0.02, "y quedará viendo hacia arriba")
	verificar(ordenes.linea_previa.is_empty(), "al soltar deja de enseñarla")
	# Con Mayús, primero termina lo que hacía.
	_boton(MOUSE_BUTTON_RIGHT, _suelo(Vector2(24, 112)), true, true)
	_avanzar(0.1)
	verificar(sim.unidad(1).pendientes.is_empty(), "con Mayús espera a que se suelte")
	mueve.position = _suelo(Vector2(24, 104))
	arbol.root.push_input(mueve)
	_boton(MOUSE_BUTTON_RIGHT, _suelo(Vector2(24, 104)), false, true)
	_avanzar(0.1)
	verificar_igual(sim.unidad(1).pendientes.size(), 1, "una sola orden más")
	verificar(sim.unidad(1).pendientes and sim.unidad(1).pendientes[0].frente.distance_to(Vector2(-1, 0)) < 0.02, "y es la línea")
	_clic(_suelo(Vector2(26, 106)), MOUSE_BUTTON_RIGHT, true)
	_avanzar(0.1)
	verificar_igual(sim.unidad(1).pendientes.size(), 2, "un clic con Mayús se encadena igual que siempre")
	# Con la A van peleando.
	_tecla(KEY_A)
	_arrastrar(_suelo(Vector2(20, 104)), _suelo(Vector2(30, 104)))
	_avanzar(0.1)
	var ultima := sim.unidad(1).tarea
	verificar(ultima != null and ultima.tipo == Orden.Tipo.AVANZAR and ultima.frente != Vector2.ZERO, "A y arrastrar: avanzan y se forman")
	verificar_igual(_elegidas(), [1, 2, 3, 4], "sin perder la selección")
	_juego.free()


func prueba_los_enemigos_ocultos_no_se_ven_ni_se_tocan() -> void:
	_abrir()
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	var sim: Simulacion = _juego.simulacion
	var ocultos := 0
	for unidad in sim.unidades:
		if unidad.bando == 1:
			ocultos += 1
			verificar(not vista.modelo_de(unidad.id).visible, "el enemigo %d no se dibuja" % unidad.id)
	verificar_igual(ocultos, 8, "enemigos en el mapa")
	var visible_ := _enemigo(Vector2(30, 104))
	verificar(vista.modelo_de(visible_.id).visible, "al que ven sí se dibuja")
	_juego.free()


func prueba_quien_muere_sale_de_todo() -> void:
	_abrir()
	_clic(_en_pantalla(2))
	_clic(_en_pantalla(3), MOUSE_BUTTON_LEFT, true)
	_tecla(KEY_4, true)
	_juego.simulacion.unidad(2).sin_remedio = true
	_juego.simulacion.unidad(2).vida = 0.0
	_avanzar(0.1)
	verificar_igual(_elegidas(), [3], "sale de la selección")
	_clic(_suelo(Vector2(30, 112)))
	_tecla(KEY_4)
	verificar_igual(_elegidas(), [3], "sale del grupo")
	verificar(_juego.get_node("VistaUnidades").modelo_de(2) == null, "ya no se actualiza")
	_avanzar(1.0)
	_juego.free()


func prueba_un_medico_salva_a_un_herido_con_un_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	var barras: Control = _juego.get_node("Interfaz/BarrasVida")
	var medico := sim.crear_unidad(load("res://datos/unidades/medico.tres"), 0, Vector2(28.5, 100.5))
	var caido := sim.unidad(2)
	# Lejos del médico, para que no vaya por su cuenta.
	caido.posicion = Vector2(20.5, 113.5)
	caido.posicion_anterior = caido.posicion
	_avanzar(0.1)
	_juego.seleccion.elegir([2, 3])
	_tecla(KEY_4, true)
	caido.vida = 0.0
	_avanzar(1.0)
	verificar_igual(_elegidas(), [3], "el herido no obedece: sale de la selección")
	verificar_igual(barras.heridos_visibles(), 1, "se señala cuánto le queda")
	verificar(String(vista.modelo_de(2).postura()).begins_with("herido"), "está en el suelo")
	_tecla(KEY_4)
	verificar_igual(_elegidas(), [3], "llamar al grupo elige a los que están en pie")
	_clic(_suelo(caido.posicion), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar_igual(medico.atiende, 0, "un fusilero no manda al médico")
	_juego.seleccion.elegir([medico.id])
	_clic(_suelo(caido.posicion), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar_igual(medico.atiende, 2, "clic derecho con el médico: va por él")
	var se_arrodillo := false
	for i in 40:
		_avanzar(0.5)
		se_arrodillo = se_arrodillo or String(vista.modelo_de(medico.id).postura()) == "atender"
		if sim.unidad(2):
			break
	verificar(se_arrodillo, "se arrodilla a atenderlo")
	verificar(sim.unidad(2) == caido, "lo salva")
	_avanzar(1.5)
	verificar(not String(vista.modelo_de(2).postura()).begins_with("herido"), "se pone de pie")
	verificar_igual(barras.heridos_visibles(), 0, "y desaparece la señal")
	_tecla(KEY_4)
	verificar_igual(_elegidas(), [2, 3], "sigue en su grupo")
	_juego.free()


func prueba_se_ve_quien_es_y_su_rango() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var barras: Control = _juego.get_node("Interfaz/BarrasVida")
	var soldado := sim.unidad(2)
	_clic(_en_pantalla(2))
	_avanzar(0.1)
	verificar("Soldado " + soldado.nombre in panel._texto.text and "0 de 15 para cabo" in panel._texto.text,
		"la ficha dice quién es: %s" % panel._texto.text)
	_juego.seleccion.elegir([])
	_avanzar(0.1)
	verificar_igual([barras.barras_visibles(), barras.galones_visibles()], [0, 0], "nadie destaca")
	Escalafon.premiar(sim, soldado, 20.0)
	_juego._atender_eventos()
	_avanzar(0.1)
	verificar_igual(barras.galones_visibles(), 1, "al ascender se ven sus galones")
	verificar("Cabo " + soldado.nombre in _juego.get_node("Interfaz/Avisos").text, "y se avisa")
	_avanzar(5.0)
	verificar_igual(barras.galones_visibles(), 0, "luego se quitan")
	_juego.seleccion.elegir([2])
	_avanzar(0.1)
	verificar_igual(barras.galones_visibles(), 1, "y vuelven al elegirlo")
	_juego.seleccion.elegir([2, 3])
	_avanzar(0.1)
	verificar("2 Fusileros" in panel._texto.text, "de varios se dice cuántos: %s" % panel._texto.text)
	soldado.vida = 0.0
	soldado.sin_remedio = true
	_avanzar(0.1)
	verificar("Murió: Cabo " + soldado.nombre in _juego.get_node("Interfaz/Avisos").text, "se dice qué veterano murió")
	_juego.free()


func prueba_la_niebla_sigue_a_los_soldados() -> void:
	_abrir()
	var niebla: NieblaGuerra = _juego.get_node("Niebla")
	var esperar := func() -> void:
		for i in 3:
			_avanzar(0.25)
			niebla.terminar_calculo()
	esperar.call()
	var base := Vector2(22, 106)
	verificar(niebla.se_ve(base), "se ve alrededor de los soldados")
	verificar(not niebla.se_exploro(Vector2(105, 21)), "la base enemiga está sin explorar")
	for unidad: Unidad in _juego.simulacion.unidades.duplicate():
		if unidad.bando == 0:
			unidad.posicion = Vector2(104, 60)
			unidad.puesto = unidad.posicion
	esperar.call()
	verificar(not niebla.se_ve(base), "al irse deja de verse")
	verificar(niebla.se_exploro(base), "pero queda explorada")
	_juego.free()


func prueba_los_disparos_se_dibujan() -> void:
	_abrir()
	_enemigo(Vector2(30, 104))
	var maximo := 0
	for i in 120:
		_avanzar(DT)
		maximo = maxi(maximo, _juego.get_node("VistaCombate").balas_visibles())
	verificar(maximo > 0, "se ven balas")
	_juego.free()


func prueba_se_ve_la_cobertura_bajo_el_cursor_y_en_el_soldado() -> void:
	_abrir()
	var vista: VistaOrdenes = _juego.get_node("VistaOrdenes")
	var barras: Control = _juego.get_node("Interfaz/BarrasVida")
	var sim: Simulacion = _juego.simulacion
	# Busca junto a la base un sitio con muro bajo al lado.
	var sitio := BuscadorRutas.NINGUNA
	for y in range(85, 120):
		for x in range(8, 45):
			if sitio == BuscadorRutas.NINGUNA and sim.mapa.es_transitable(Vector2i(x, y)) \
					and sim.mapa.mejor_cobertura(Vector2i(x, y)) == MapaSim.Cobertura.BAJA:
				sitio = Vector2i(x, y)
	verificar(sitio != BuscadorRutas.NINGUNA, "hay cobertura cerca de la base")
	var punto := Vector2(sitio) + Vector2(0.5, 0.5)
	_camara.ir_a(punto)
	_avanzar(1.5)
	var mover := InputEventMouseMotion.new()
	mover.position = _suelo(punto)
	arbol.root.push_input(mover)
	_avanzar(0.1)
	verificar_igual(vista.coberturas_visibles(), 0, "sin selección no estorba")
	_juego.seleccion.elegir([1])
	_avanzar(0.1)
	verificar(vista.coberturas_visibles() > 0, "con selección se señala")
	verificar_igual(barras.escudos_visibles(), 0, "en campo abierto no lleva escudo")
	_clic(_suelo(punto), MOUSE_BUTTON_RIGHT)
	_avanzar(15.0)
	verificar(sim.unidad(1).posicion.distance_to(punto) < 0.1, "llegó al muro")
	verificar_igual(barras.escudos_visibles(), 1, "a cubierto lleva escudo")
	_juego.free()


func prueba_los_dos_bandos_empiezan_con_lo_mismo_y_en_espejo() -> void:
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	var tipos: Array[Array] = [[], []]
	var lugares: Array[PackedVector2Array] = [[], []]
	for unidad: Unidad in _juego.simulacion.unidades:
		tipos[unidad.bando].append(unidad.datos.nombre)
		lugares[unidad.bando].append(unidad.posicion)
	verificar_igual(tipos[0], ["Fusilero", "Fusilero", "Fusilero", "Fusilero"], "cuatro fusileros")
	verificar_igual(tipos[1], ["Miliciano", "Miliciano", "Miliciano", "Miliciano"], "y cuatro de los suyos enfrente")
	var lado := Vector2(_juego.mapa.ancho, _juego.mapa.alto)
	for i in 4:
		verificar((lado - lugares[0][i]).distance_to(lugares[1][i]) < 1.5, "en lugares opuestos")
	for bando in 2:
		verificar_igual(_juego.simulacion.economia.suministros[bando], _juego.facciones[bando].suministros_iniciales, "y con lo que a cada uno le cuesta empezar")
	_juego.free()


func prueba_h_mantiene_la_posicion_y_f4_explica() -> void:
	_abrir()
	var decisiones: Control = _juego.get_node("Interfaz/Decisiones")
	var unidad: Unidad = _juego.simulacion.unidad(1)
	_tecla(KEY_H)
	_avanzar(0.1)
	verificar(not unidad.mantener, "H sin selección no hace nada")
	_clic(_en_pantalla(1))
	_clic(_suelo(Vector2(28, 111)), MOUSE_BUTTON_RIGHT)
	_avanzar(0.3)
	_tecla(KEY_H)
	_avanzar(0.1)
	verificar(unidad.mantener and not unidad.se_mueve(), "H lo detiene y lo fija")
	verificar_igual(decisiones.notas().size(), 0, "sin F4 no se explica nada")
	_tecla(KEY_F4)
	_avanzar(0.1)
	verificar_igual(decisiones.notas().size(), 1, "F4 explica al seleccionado")
	verificar_igual(decisiones.notas()[0].motivo, "Mantiene la posición", "motivo")
	_clic(_suelo(Vector2(28, 111)), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(not unidad.mantener, "una orden nueva lo libera")
	verificar_igual(decisiones.notas()[0].motivo, "Obedece: mover", "y se explica")
	_tecla(KEY_F4)
	_avanzar(0.1)
	verificar_igual(decisiones.notas().size(), 0, "F4 lo oculta")
	_juego.free()


func prueba_clic_derecho_en_la_base_enemiga_la_ataca() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var puesto := sim.nucleo(1)
	_clic(_en_pantalla(1))
	_tecla(KEY_END)
	_avanzar(1.5)
	verificar(_camara.foco().distance_to(puesto.centro()) < 1.0, "Fin lleva a la base enemiga")
	# Al techo: el clic debe contar en todo el bulto, no solo en el suelo que pisa.
	_clic(_camara.unproject_position(Vector3(puesto.centro().x, 3.0, puesto.centro().y)), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	var tarea := sim.unidad(1).tarea
	verificar(tarea != null and tarea.tipo == Orden.Tipo.ATACAR and tarea.objetivo == puesto.id,
		"ordena atacarla aunque no se vea")
	_juego.free()


func prueba_avisa_si_atacan_la_base() -> void:
	_abrir()
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	verificar(avisos.visible and "Destruye" in avisos.text, "al empezar dice el objetivo")
	_avanzar(15.0)
	verificar(not avisos.visible, "y luego se quita")
	var puesto: Edificio = _juego.simulacion.nucleo(0)
	puesto.vida -= 100.0
	puesto.atacado_en = _juego.simulacion.tick
	_avanzar(0.1)
	verificar(avisos.visible and "Atacan" in avisos.text, "avisa del ataque")
	verificar_igual(_juego.get_node("Interfaz/BarrasVida").barras_de_edificios(), 1, "muestra su vida")
	_juego.free()


func prueba_la_partida_termina_y_se_puede_jugar_otra() -> void:
	for gana: bool in [true, false]:
		_abrir()
		arbol.current_scene = _juego
		var final: Control = _juego.get_node("Interfaz/Final")
		verificar(not final.visible, "mientras se juega no estorba")
		var caido: Edificio = _juego.simulacion.nucleo(1 if gana else 0)
		caido.vida = 0.0
		_avanzar(1.0)
		verificar(not final.visible, "primero deja ver el derrumbe")
		_avanzar(2.0)
		verificar(final.visible, "aparece el resultado")
		verificar_igual(final.get_node("Columna/Titulo").text, "VICTORIA" if gana else "DERROTA", "título")
		_verificar_informe(final)
		var tick: int = _juego.simulacion.tick
		_tecla(KEY_SPACE)
		_avanzar(0.5)
		verificar_igual(_juego.simulacion.tick, tick, "la simulación se detiene")
		var vieja := _juego.get_instance_id()
		if arbol.current_scene == _juego:
			final.get_node("Columna/Botones/Otra").pressed.emit()
		await esperar_cuadros(4)
		var nueva: Node3D = arbol.current_scene
		verificar(nueva != null and nueva.get_instance_id() != vieja, "se abre otra partida")
		if nueva:
			verificar(nueva.simulacion.desenlace.is_empty(), "y está por jugarse")
			nueva.free()


func _textos(nodo: Node) -> PackedStringArray:
	var todos: PackedStringArray = []
	for letrero: Label in nodo.find_children("*", "Label", true, false):
		todos.append(letrero.text)
	return todos


func _verificar_informe(final: Control) -> void:
	var textos := _textos(final)
	for esperado in ["Tropas que llegaron", "Al empezar", "Sin usar al final", "Tus tropas", "Fusilero", "Momentos clave"]:
		verificar(textos.has(esperado), "el informe dice: %s" % esperado)
	final.get_node("Columna/Informe").get_child(2).get_node("Cambiar").pressed.emit()
	verificar(_textos(final).has("Tropas del enemigo"), "y enseña las del enemigo")
	var caben: Vector2 = final.get_combined_minimum_size()
	verificar(caben.x <= 1600 and caben.y <= 900, "cabe en la pantalla: %s" % caben)
	var raton := InputEventMouseMotion.new()
	raton.position = Vector2(9999, 50)
	final.grafica._gui_input(raton)
	var ultima: Array = _juego.simulacion.informe.muestras[-1]
	verificar_igual(final.grafica.leyenda(final.grafica._senalada)[1], "Tú: %d" % ultima[1], "la gráfica dice cuántos había")


func prueba_construir_con_tecla_y_con_boton() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaEdificios = _juego.get_node("VistaEdificios")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var lugar := Vector2(28, 97)
	_clic(_en_pantalla(1))
	_tecla(KEY_C)
	_raton_a(_suelo(lugar))
	_avanzar(0.1)
	verificar(vista.silueta_visible(), "C enseña la silueta")
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(not vista.silueta_visible() and sim.unidad(1).tarea == null, "clic derecho solo cancela")
	_tecla(KEY_C)
	_clic(_suelo(Vector2(45, 90)))
	_avanzar(0.1)
	verificar("lejos" in avisos.text.to_lower(), "explica por qué no: %s" % avisos.text)
	verificar_igual(sim.edificios.size(), 2, "y no construye")
	_clic(_suelo(lugar))
	_avanzar(0.2)
	verificar_igual(sim.edificios.size(), 3, "en buen lugar sí")
	verificar(not vista.silueta_visible(), "y deja de colocar")
	verificar_igual(Array(_elegidas()), [1], "sin perder la selección")
	verificar(vista.modelo_de(-3).corte < 1.0 and vista.obra_de(-3) != null, "la obra empieza por el cimiento")
	verificar_igual(_juego.get_node("Interfaz/BarrasVida").barras_de_edificios(), 1, "con su barra")
	_tecla(KEY_T)
	_avanzar(0.1)
	verificar("Faltan" in avisos.text, "avisa si no alcanza")
	_avanzar(21.0)
	verificar(vista.modelo_de(-3).corte == INF and vista.obra_de(-3) == null, "al terminar se ve entera y sin andamios")
	verificar("terminada: Cuartel" in avisos.text, "y lo avisa")
	sim.economia.suministros[0] = 1000
	_avanzar(0.1)
	# El panel se acomoda en los cuadros reales del motor.
	await esperar_cuadros(2)
	var boton: Button = _juego.get_node("Interfaz/PanelEconomia").find_children("", "Button", true, false)[1]
	_clic(boton.get_global_rect().get_center())
	_raton_a(_suelo(lugar))
	_avanzar(0.1)
	verificar(vista.silueta_visible(), "el botón también empieza a colocar")
	_tecla(KEY_ESCAPE)
	_avanzar(0.1)
	verificar(not vista.silueta_visible(), "Esc cancela")
	_juego.free()


func prueba_r_gira_lo_que_se_va_a_colocar() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaEdificios = _juego.get_node("VistaEdificios")
	var control: ControlOrdenes = _juego.get_node("Interfaz/Control")
	var lugar := Vector2(28, 97)
	sim.economia.suministros[0] = 2000
	_tecla(KEY_C)
	_raton_a(_suelo(lugar))
	_avanzar(0.1)
	verificar_igual(vista._silueta.rotation.y, 0.0, "empieza de frente")
	verificar("Cuartel" in control.rotulo_obra[0], "junto al cursor dice qué es y cuánto cuesta: %s" % control.rotulo_obra[0])
	_tecla(KEY_R)
	_avanzar(0.1)
	verificar(absf(angle_difference(vista._silueta.rotation.y, -PI / 2.0)) < 0.01, "R le da un cuarto de vuelta")
	_clic(_suelo(lugar))
	_avanzar(0.2)
	var nuevo: Edificio = sim.edificios[-1]
	verificar_igual([nuevo.giro, nuevo.zona.size], [1, Vector2i(4, 6)], "y así se construye")
	verificar(absf(angle_difference(vista.modelo_de(nuevo.id).rotation.y, -PI / 2.0)) < 0.01, "su modelo también está de lado")
	_tecla(KEY_C)
	_raton_a(_suelo(lugar))
	_avanzar(0.3)
	verificar(absf(angle_difference(vista._silueta.rotation.y, -PI / 2.0)) < 0.01, "el siguiente sale igual de girado")
	verificar(vista._estorbos.visible and vista._estorbos.multimesh.instance_count > 0, "encima de otro, marca lo que estorba")
	verificar(not control.rotulo_obra[1].begins_with("Clic"), "y dice por qué no: %s" % control.rotulo_obra[1])
	_tecla(KEY_ESCAPE)
	_avanzar(0.1)
	verificar(control.rotulo_obra.is_empty() and not vista._estorbos.visible, "Esc quita todo")
	_juego.free()


func prueba_pedir_una_y_otra_vez_con_teclas_y_con_el_raton() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var puesto := sim.nucleo(0)
	var panel: Control = _juego._panel_edificio
	sim.economia.suministros[0] = 3000
	_juego.seleccion.elegir_edificio(puesto.id)
	_avanzar(0.1)
	await esperar_cuadros(2)
	verificar(panel._pista.is_visible_in_tree() and not panel._parar.visible, "sin pedidos enseña la pista")
	var alto := panel.size.y
	_tecla(KEY_Z, true)
	_avanzar(0.2)
	var cual: int = puesto.datos.primeros()[0]
	verificar_igual([puesto.repite, puesto.cola.size()], [cual, 1], "Ctrl + Z lo pide y lo repite")
	await esperar_cuadros(2)
	verificar(panel._botones[0].repite and panel._parar.is_visible_in_tree() and "Se repite" in panel._estado.text, "se ve en su casilla y en el letrero")
	verificar_igual(panel.size.y, alto, "sin que el panel cambie de altura")
	_clic(panel._parar.get_global_rect().get_center())
	_avanzar(0.2)
	verificar_igual([puesto.repite, puesto.cola.size()], [-1, 1], "«No repetir» solo quita lo de repetir")
	_clic(panel._botones[0].get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	_avanzar(0.2)
	verificar_igual(puesto.repite, cual, "clic derecho en la casilla: igual que Ctrl")
	_clic(panel._botones[0].get_global_rect().get_center(), MOUSE_BUTTON_RIGHT)
	_avanzar(0.2)
	verificar_igual(puesto.repite, -1, "y otro lo apaga")
	verificar(puesto.reunion == Vector2.INF, "sin mover el punto de reunión")
	_juego.free()


func prueba_el_ingeniero_ayuda_en_la_obra_con_clic_derecho() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var ficha: Label = _juego.get_node("Interfaz/PanelSeleccion")._texto
	sim.economia.suministros[0] = 2000
	var lugar := Vector2(28, 97)
	_tecla(KEY_C)
	_clic(_suelo(lugar))
	_avanzar(0.2)
	var obra: Edificio = sim.edificios[-1]
	var suyo := sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(28.5, 101.5))
	_juego.seleccion.elegir([suyo.id])
	_avanzar(0.1)
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(4.0)
	verificar_igual(suyo.labora, obra.id, "trabaja en ella")
	verificar("Ayuda" in ficha.text, "y su ficha lo dice: %s" % ficha.text)
	_juego.seleccion.elegir_edificio(obra.id)
	_avanzar(0.1)
	verificar("ayuda un ingeniero" in _juego._panel_edificio._estado.text, "la obra también: %s" % _juego._panel_edificio._estado.text)
	while not obra.terminado():
		_avanzar(0.5)
	obra.vida -= 200.0
	_juego.seleccion.elegir([suyo.id])
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(1.0)
	verificar("Repara" in ficha.text, "dañado, lo repara: %s" % ficha.text)
	_avanzar(15.0)
	verificar_igual(obra.vida, obra.datos.vida, "hasta dejarlo como nuevo")
	_juego.free()


func prueba_los_reclutas_salen_por_la_puerta() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	verificar(vista._salen.is_empty(), "los del principio ya estaban afuera")
	var puesto := sim.nucleo(0)
	_camara.ir_a(puesto.centro())
	sim.economia.suministros[0] = 2000
	var antes := sim.unidades.map(func(u: Unidad) -> int: return u.id)
	sim.ordenar(Orden.reclutar(0, puesto.id, puesto.datos.primeros()[0]))
	_avanzar(0.1)
	puesto.avance_recluta = 0.999
	while sim.unidades.size() == antes.size():
		_avanzar(DT)
	var nuevos := sim.unidades.filter(func(u: Unidad) -> bool: return u.id not in antes)
	verificar_igual(vista._salen.size(), nuevos.size(), "todos vienen de adentro")
	var primero: Unidad = nuevos[0]
	var de: Vector3 = vista.modelo_de(primero.id).position
	var en_la_puerta := Vector2(de.x, de.z)
	verificar(Rect2(puesto.zona).grow(0.2).has_point(en_la_puerta), "empieza en la puerta: %s" % en_la_puerta)
	_avanzar(4.0)
	verificar(vista._salen.is_empty(), "y a los cuatro segundos ya están todos afuera")
	for nuevo: Unidad in nuevos:
		var es: Vector3 = vista.modelo_de(nuevo.id).position
		verificar(Vector2(es.x, es.z).distance_to(nuevo.posicion) < 0.6, "donde la simulación dice")
	_juego.free()


func _raton_a(donde: Vector2) -> void:
	var evento := InputEventMouseMotion.new()
	evento.position = donde
	arbol.root.push_input(evento)


func prueba_capturar_se_ve_y_se_avisa() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var lugar := sim.economia.puntos[0].lugar
	_camara.ir_a(lugar)
	_avanzar(1.0)
	_juego.seleccion.elegir([5])
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	verificar("fusileros" in avisos.text, "avisa que un ametrallador no captura")
	_juego.seleccion.elegir([1, 2, 3])
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	var barras := 0
	for i in 40:
		_avanzar(0.5)
		barras = maxi(barras, _juego.get_node("Interfaz/BarrasVida").barras_de_puntos())
		if sim.economia.puntos[0].bando == 0:
			break
	_avanzar(0.1)
	verificar_igual(sim.economia.puntos[0].bando, 0, "lo capturan")
	verificar_igual(barras, 1, "se ve el avance")
	verificar("capturado" in avisos.text, "y se avisa")
	_juego.free()


func prueba_los_edificios_rivales_se_ocultan_hasta_verlos() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var oculto := sim.crear_edificio(load("res://datos/edificios/cuartel.tres"), 1, Vector2i(96, 14))
	_avanzar(0.1)
	var vista: VistaEdificios = _juego.get_node("VistaEdificios")
	verificar(not vista.modelo_de(oculto.id).visible, "no se ve")
	verificar(vista.modelo_de(sim.nucleo(1).id).visible, "la base sí, siempre")
	_camara.ir_a(oculto.centro())
	_avanzar(1.5)
	verificar(_juego.get_node("Interfaz/Control").edificio_en(_suelo(oculto.centro()), 1) == null,
		"ni responde al cursor")
	sim.crear_unidad(_juego.unidades_iniciales[0], 0, Vector2(98.5, 20.5))
	_avanzar(0.6)
	verificar(vista.modelo_de(oculto.id).visible, "al descubrirlo aparece")
	_juego.free()


func prueba_reclutar_con_clics_y_teclas() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var puesto := sim.nucleo(0)
	var panel: Control = _juego.get_node("Interfaz/PanelEdificio")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var techo := _camara.unproject_position(Vector3(puesto.centro().x, 3.0, puesto.centro().y))
	sim.economia.suministros[0] = 1000
	_clic(_en_pantalla(1))
	_tecla(KEY_Z)
	_clic(techo)
	_avanzar(0.1)
	verificar_igual(_juego.seleccion.edificio, puesto.id, "un clic elige el edificio")
	verificar_igual(_elegidas(), [], "y suelta a los soldados")
	verificar(panel.visible and puesto.cola.is_empty(), "aparece su panel; Z sin edificio no hacía nada")
	verificar(_juego.get_node("VistaOrdenes").franjas_visibles() >= 4, "se marca en el suelo")
	_tecla(KEY_Z)
	_tecla(KEY_X)
	_avanzar(0.1)
	verificar_igual(puesto.cola.size(), 1, "Z recluta; X no existe en el Puesto")
	verificar(panel._botones.size() == 1 and puesto.por_salir().size() == 4, "y solo hay pelotones")
	await esperar_cuadros(2)
	_clic(panel._botones[0].get_global_rect().get_center())
	_avanzar(0.1)
	verificar_igual(puesto.cola.size(), 2, "el botón también")
	_clic(panel._cancelar.get_global_rect().get_center())
	_avanzar(0.1)
	verificar_igual(puesto.cola.size(), 1, "y el otro cancela")
	verificar_igual(_juego.seleccion.edificio, puesto.id, "pulsar botones no suelta el edificio")
	var lugar := Vector2(28, 104)
	_clic(_suelo(lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(puesto.reunion.distance_to(lugar) < 0.5, "clic derecho pone el punto de reunión")
	sim.economia.suministros[0] = 10
	_tecla(KEY_Z)
	verificar("Faltan" in avisos.text, "avisa si no alcanza")
	_avanzar(32.0)
	verificar_igual(sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0).size(), 12, "sale el pelotón")
	var nuevo: Unidad = sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)[-1]
	verificar(nuevo.posicion.distance_to(lugar) < 6.0, "y va a donde se le dijo: a %.1f m" % nuevo.posicion.distance_to(lugar))
	_clic(_en_pantalla(1))
	_avanzar(0.1)
	verificar(not panel.visible and _juego.seleccion.edificio == 0, "elegir un soldado suelta el edificio")
	_juego.free()


func prueba_el_panel_sigue_a_cada_edificio() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelEdificio")
	var cuartel := sim.crear_edificio(load("res://datos/edificios/cuartel.tres"), 0, Vector2i(19, 101))
	var taller := sim.crear_edificio(load("res://datos/edificios/taller.tres"), 0, Vector2i(29, 104))
	var visibles := func() -> int:
		return panel.find_children("", "Button", true, false).filter(
			func(b: Button) -> bool: return b.is_visible_in_tree() and not b.is_queued_for_deletion()).size()
	_juego.seleccion.elegir_edificio(cuartel.id)
	_avanzar(0.1)
	verificar_igual(visibles.call(), 7 + 3 + 1 + 1, "el cuartel ofrece siete pelotones, tres mejoras, desmontarlo y designar a quien mande; nadie suelto")
	cuartel.avance = 0.5
	_avanzar(0.1)
	verificar_igual(visibles.call(), 1, "en obra solo se puede quitar")
	_juego.seleccion.elegir_edificio(taller.id)
	_avanzar(0.1)
	verificar_igual(visibles.call(), 13 + 3 + 1 + 1, "el taller ofrece once vehículos, dos escuadras, sus mejoras y su mando")
	verificar("Repara" in panel._estado.text, "y explica lo que hace")
	taller.vida = 0.0
	sim.eventos.clear()
	_juego._atender_derrumbe(taller)
	_avanzar(0.1)
	verificar(not panel.visible, "si cae, se cierra")
	_juego.free()


func prueba_el_camion_recibe_su_ruta_con_un_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var ficha: Label = _juego.get_node("Interfaz/PanelSeleccion")._texto
	_juego.comandante = null
	var camion := sim.crear_unidad(load("res://datos/unidades/camion.tres"), 0, Vector2(26, 98))
	var bandera := sim.economia.puntos[0]
	_juego.seleccion.elegir([camion.id])
	_avanzar(0.1)
	verificar("Sin trabajo" in ficha.text, "la ficha dice qué le falta")
	_juego.get_node("Camara").ir_a(bandera.lugar)
	_avanzar(1.0)
	_clic(_suelo(bandera.lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar("no es tuyo" in avisos.text, "avisa si el punto no es suyo: %s" % avisos.text)
	verificar(not camion.acarrea, "y va, como toda orden")
	bandera.bando = 0
	bandera.dominio = 1.0
	_clic(_suelo(bandera.lugar), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(camion.acarrea and camion.punto == 0, "clic derecho en un punto propio: su ruta")
	_avanzar(14.0)
	verificar("Cargando" in ficha.text or "Lleva" in ficha.text, "carga: %s" % ficha.text)
	sim.anotar({tipo = Simulacion.Evento.ENTREGA, bando = 0, cantidad = 17, id = camion.id, lugar = Vector2.ZERO})
	_juego._atender_eventos()
	_avanzar(0.1)
	verificar("+17" in _juego.get_node("Interfaz/PanelEconomia")._suministros.text, "lo entregado se ve en la cuenta")
	camion.carga = 17
	camion.vida = 0.0
	sim.eventos.clear()
	sim.retirar_bajas()
	_juego._atender_eventos()
	verificar("perdiste 17" in avisos.text, "si lo destruyen se dice cuánto llevaba: %s" % avisos.text)
	_juego.free()


func prueba_bombardear_con_w_y_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var ordenes: Node = _juego.get_node("VistaOrdenes")
	_juego.comandante = null
	var mortero := sim.crear_unidad(load("res://datos/unidades/morterista.tres"), 0, Vector2(26, 98))
	_juego.seleccion.elegir([sim.unidades[0].id])
	_avanzar(0.1)
	_tecla(KEY_W)
	verificar("Solo morteros" in avisos.text, "sin artillería lo dice: %s" % avisos.text)
	verificar(not panel._fuego.visible, "ni hay botón")
	_juego.seleccion.elegir([mortero.id])
	_avanzar(0.1)
	verificar(panel._fuego.visible and "Espera a que alguien vea" in panel._texto.text, "la ficha explica qué espera")
	_tecla(KEY_W)
	_avanzar(0.1)
	verificar_igual(ordenes.alcances.size(), 1, "enseña desde dónde y hasta dónde tira")
	_clic(_suelo(Vector2(30, 98)))
	_avanzar(0.1)
	verificar("muy cerca" in avisos.text and mortero.tarea == null, "de cerca avisa y no tira: %s" % avisos.text)
	var lejos := Vector2(40, 82)
	_tecla(KEY_W)
	_clic(_suelo(lejos))
	_avanzar(0.1)
	verificar(mortero.tarea != null and mortero.tarea.tipo == Orden.Tipo.BOMBARDEAR
		and mortero.tarea.destino.distance_to(lejos) < 0.5, "W y clic: bombardea ahí")
	verificar("Bombardea" in panel._texto.text, "y la ficha lo dice: %s" % panel._texto.text)
	verificar(ordenes.alcances.is_empty(), "un clic, una salva")
	var visto := 0
	for i in 60:
		_avanzar(0.1)
		visto = maxi(visto, ordenes.caidas_a_la_vista())
	verificar(visto > 0, "se señala dónde va a caer")
	_tecla(KEY_W)
	_clic(_suelo(lejos), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(ordenes.alcances.is_empty() and mortero.tarea.tipo == Orden.Tipo.BOMBARDEAR, "clic derecho cancela la elección")
	_juego.free()


func prueba_suprimir_con_w_clic_o_arrastrando() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var ordenes: Node = _juego.get_node("VistaOrdenes")
	var control: Node = _juego.get_node("Interfaz/Control")
	_juego.comandante = null
	var tirador: DatosUnidad = load("res://datos/unidades/ametrallador.tres")
	var uno := sim.crear_unidad(tirador, 0, Vector2(26, 98))
	var otro := sim.crear_unidad(tirador, 0, Vector2(30, 98))
	var fusilero := sim.unidades[0]
	_juego.seleccion.elegir([uno.id, fusilero.id])
	_avanzar(0.1)
	verificar_igual(panel._fuego.nombre, "Suprimir", "el botón dice lo que harían")
	verificar(panel._fuego.imagen == panel.SUPRIMIR and "barren" in panel._fuego.tooltip_text, "con su símbolo y su explicación")
	_tecla(KEY_W)
	_avanzar(0.1)
	verificar(ordenes.areas_previas.size() == 1 and control.rotulo_area != "", "enseña lo que abarca y qué va a pasar")
	var lugar := Vector2(31, 90)
	_clic(_suelo(lugar))
	_avanzar(0.1)
	verificar(uno.tarea != null and uno.tarea.tipo == Orden.Tipo.SUPRIMIR and uno.tarea.destino.distance_to(lugar) < 0.6, "W y clic: barre ahí")
	verificar(fusilero.tarea == null, "el fusilero se queda como estaba")
	verificar(ordenes.areas_previas.is_empty() and control.rotulo_area == "", "un clic, una orden")
	_juego.seleccion.elegir([uno.id])
	_avanzar(0.3)
	verificar("Suprime: ráfaga" in panel._texto.text, "la ficha dice cuánto lleva: %s" % panel._texto.text)
	verificar_igual(EstadoTropa.de(sim, uno).texto, "Suprimiendo", "y su tarjeta también")
	# Arrastrando, a cada quien le toca la parte que le queda de frente.
	_juego.seleccion.elegir([otro.id, uno.id])
	_tecla(KEY_W)
	_boton(MOUSE_BUTTON_LEFT, _suelo(Vector2(28, 90)), true)
	_raton_a(_suelo(Vector2(36, 90)))
	_avanzar(0.1)
	verificar_igual(ordenes.areas_previas.size(), 2, "una parte para cada uno")
	_boton(MOUSE_BUTTON_LEFT, _suelo(Vector2(36, 90)), false)
	_avanzar(0.1)
	verificar(uno.tarea.destino.distance_to(Vector2(30, 90)) < 0.7 and otro.tarea.destino.distance_to(Vector2(34, 90)) < 0.7,
		"sin cruzarse: %s y %s" % [uno.tarea.destino, otro.tarea.destino])
	# Con un mortero, el mismo clic sirve para los dos.
	var mortero := sim.crear_unidad(load("res://datos/unidades/morterista.tres"), 0, Vector2(26, 100))
	_juego.seleccion.elegir([uno.id, mortero.id])
	_avanzar(0.1)
	verificar_igual(panel._fuego.nombre, "Fuego al área", "juntos")
	_tecla(KEY_W)
	_clic(_suelo(Vector2(28, 76)))
	_avanzar(0.1)
	verificar(mortero.tarea.tipo == Orden.Tipo.BOMBARDEAR and uno.tarea.tipo == Orden.Tipo.SUPRIMIR, "cada quien a lo suyo")
	_juego.free()


func prueba_guardar_y_cargar_desde_el_juego() -> void:
	var ruta := Guardado.ruta
	Guardado.ruta = "user://prueba_control.guardado"
	if Guardado.existe():
		DirAccess.remove_absolute(Guardado.ruta)
	_abrir(true)
	arbol.current_scene = _juego
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	_tecla(KEY_F9)
	verificar("No hay" in avisos.text, "sin partida guardada, avisa")
	_clic(_en_pantalla(1))
	_clic(_en_pantalla(5), MOUSE_BUTTON_LEFT, true)
	_tecla(KEY_3, true)
	_clic(_suelo(Vector2(28, 111)), MOUSE_BUTTON_RIGHT)
	_avanzar(6.0)
	var caida: Casa = _juego.simulacion.casas[13]
	caida.vida = 0.0
	_juego.simulacion.mapa.derrumbar(caida.zona)
	_juego.simulacion.rutas.revisar_mapa()
	_camara.ir_a(Vector2(40, 90))
	_camara.girar(1)
	_avanzar(1.0)
	_tecla(KEY_F5)
	verificar("guardada" in avisos.text, "F5 guarda")
	var huella: int = _juego.simulacion.huella()
	var explorado: PackedByteArray = _juego.get_node("Niebla").explorado().duplicate()
	_avanzar(5.0)
	var vieja := _juego.get_instance_id()
	_tecla(KEY_F9)
	await esperar_cuadros(4)
	var nueva: Node3D = arbol.current_scene
	verificar(nueva != null and nueva.get_instance_id() != vieja, "F9 abre la guardada")
	if nueva:
		verificar_igual(nueva.simulacion.huella(), huella, "tal como estaba")
		verificar(nueva.pausado, "en pausa")
		verificar(nueva.get_node("VistaMapa").casas.nodo_de(13) != null
			and nueva.get_node("VistaMapa").casas.nodo_de(12) == null, "la casa caída sigue caída")
		verificar_igual(Array(nueva.seleccion.ids()), [1, 5], "con la misma selección")
		verificar_igual(Array(nueva.seleccion.grupo(3)), [1, 5], "y los grupos")
		verificar(nueva.get_node("Camara").foco().distance_to(Vector2(40, 90)) < 0.5, "la cámara en su lugar")
		var ahora: PackedByteArray = nueva.get_node("Niebla").explorado()
		var perdidas := 0
		for i in ahora.size():
			perdidas += int(explorado[i] > 0 and ahora[i] == 0)
		verificar_igual(perdidas, 0, "y lo explorado")
		nueva.free()
	DirAccess.remove_absolute(Guardado.ruta)
	Guardado.ruta = ruta


func prueba_el_blindado_se_elige_se_dibuja_y_estalla() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var datos: DatosUnidad = load("res://datos/unidades/blindado.tres")
	var tanque := sim.crear_unidad(datos, 0, Vector2(30.5, 110.5))
	tanque.mirando = Vector2.RIGHT
	_avanzar(0.3)
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	# Cerca de la orilla del casco, donde un soldado no contaría.
	_clic(_camara.unproject_position(Vector3(tanque.posicion.x + 0.9, 1.0, tanque.posicion.y)))
	_avanzar(0.1)
	verificar_igual(_elegidas(), [tanque.id], "se elige con un clic en el casco")
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	verificar("Blindado   Humo automático: listo" in panel._texto.text, "se nombra y dice si tiene humo")
	var enemigo := _enemigo(Vector2(30.5, 98.5))
	_avanzar(1.0)
	verificar_igual(tanque.objetivo, enemigo.id, "apunta")
	var modelo := vista.modelo_de(tanque.id)
	var canon := modelo.global_position.direction_to(modelo.boca_del_arma())
	verificar(Vector2(canon.x, canon.z).normalized().dot(Vector2.UP) > 0.8, "la torreta mira al enemigo")
	tanque.vida = 0.0
	var marcas: int = _juego.get_node("VistaCombate").crateres.cuantos()
	var bocanadas: int = _juego.get_node("VistaCombate").particulas.bocanadas
	_avanzar(0.1)
	verificar(sim.unidad(tanque.id) == null and vista.modelo_de(tanque.id) == null, "se destruye")
	verificar_igual(_elegidas(), [], "y deja de estar elegido")
	verificar(_juego.get_node("VistaCombate").particulas.bocanadas >= bocanadas + 20, "con explosión")
	verificar(_juego.get_node("VistaCombate").crateres.cuantos() > marcas, "y queda la marca en el suelo")
	_juego.free()


func prueba_ctrl_y_clic_derecho_derriba_una_casa() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var casa := sim.casas[13]
	var fusilero := sim.crear_unidad(load("res://datos/unidades/fusilero.tres"), 0, Vector2(36.5, 70.5))
	var cohetes := sim.crear_unidad(load("res://datos/unidades/antiblindaje.tres"), 0, Vector2(38.5, 70.5))
	_camara.ir_a(casa.centro())
	_avanzar(1.0)
	var control: ControlOrdenes = _juego.get_node("Interfaz/Control")
	var sobre_la_casa := _suelo(casa.centro())
	verificar(control.casa_en(sobre_la_casa) == casa, "la casa está bajo el cursor")
	_juego.seleccion.elegir([cohetes.id])
	_clic(sobre_la_casa, MOUSE_BUTTON_RIGHT)
	_avanzar(0.05)
	verificar(casa.estado() == Casa.Estado.ENTERA and (cohetes.dentro == casa.id
		or cohetes.tarea.tipo == Orden.Tipo.ENTRAR), "el clic normal entra y no la daña")
	var avisos: PackedStringArray = []
	control.aviso.connect(func(texto: String) -> void: avisos.append(texto))
	_juego.seleccion.elegir([fusilero.id])
	_ctrl_derecho(sobre_la_casa)
	_avanzar(0.2)
	verificar(avisos.size() == 1 and fusilero.tarea == null, "avisa que las balas no sirven")
	_juego.seleccion.elegir([fusilero.id, cohetes.id])
	_ctrl_derecho(sobre_la_casa)
	_avanzar(0.2)
	verificar_igual(cohetes.tarea.objetivo, casa.id, "va por la casa")
	verificar(fusilero.tarea == null and avisos.size() == 2, "el fusilero se queda y se avisa")
	var vista: VistaCasas = _juego.get_node("VistaMapa").casas
	verificar(vista.nodo_de(13) == null, "se ve entera")
	casa.vida = casa.vida_maxima() * 0.5
	casa.atacado_en = sim.tick
	_avanzar(0.1)
	var danada := vista.nodo_de(13)
	verificar(danada != null, "se ve dañada")
	verificar(_juego.get_node("Interfaz/BarrasVida").barras_de_edificios() > 0, "con su barra")
	casa.vida = 1.0
	for i in 40:
		_avanzar(0.5)
		if casa.vida == 0.0:
			break
	_avanzar(0.1)
	verificar(vista.nodo_de(13) != danada, "se ve el escombro")
	verificar(control.casa_en(sobre_la_casa) == null, "ya no se le puede apuntar")
	var plano: Image = _juego.get_node("Interfaz/Minimapa")._imagen
	verificar(plano.get_pixelv(casa.zona.position).is_equal_approx(PlanoMapa.COLORES[MapaSim.Celda.ESCOMBRO]),
		"y en el minimapa se ve caída")
	_juego.free()


func _ctrl_derecho(donde: Vector2) -> void:
	for pulsado: bool in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_RIGHT
		evento.position = donde
		evento.pressed = pulsado
		evento.ctrl_pressed = true
		arbol.root.push_input(evento)


func prueba_el_dron_se_manda_con_d_y_se_estrella_con_un_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var drones: VistaDrones = _juego.get_node("VistaDrones")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var panel: PanelContainer = _juego.get_node("Interfaz/PanelSeleccion")
	var operador := sim.crear_unidad(load("res://datos/unidades/operador_dron.tres"), 0, Vector2(28.5, 100.5))
	var victima := sim.crear_unidad(load("res://datos/unidades/fusilero.tres").duplicate(), 1, Vector2(20.5, 90.5))
	victima.datos.arma = victima.datos.arma.duplicate()
	victima.datos.arma.alcance = 0.1
	# Que no lo maten antes los demás.
	victima.vida = 100000.0
	_avanzar(0.5)
	_juego.seleccion.elegir([2])
	_tecla(KEY_D)
	_clic(_suelo(Vector2(24.5, 106.5)), MOUSE_BUTTON_LEFT)
	_avanzar(0.1)
	verificar(sim.drones.is_empty(), "un fusilero no tiene dron")
	_juego.seleccion.elegir([operador.id])
	_avanzar(0.1)
	verificar("Dron listo" in panel._texto.text, "la ficha lo dice: %s" % panel._texto.text)
	_tecla(KEY_D)
	_clic(_suelo(Vector2(24.5, 106.5)), MOUSE_BUTTON_LEFT)
	_avanzar(1.5)
	verificar_igual(sim.drones.size(), 1, "D y clic lo lanza")
	verificar_igual(_elegidas(), [operador.id], "sin perder la selección")
	verificar(sim.drones[0].posicion.distance_to(Vector2(24.5, 106.5)) < 1.0, "va a donde se pidió")
	verificar(drones.modelo_de(sim.drones[0].id).position.y > 5.0, "vuela alto")
	verificar_igual(String(_juego.get_node("VistaUnidades").modelo_de(operador.id).postura()), "pilotar", "lo maneja")
	victima.visto_hasta = sim.tick + 200
	_clic(_suelo(victima.posicion), MOUSE_BUTTON_RIGHT)
	_avanzar(3.0)
	verificar(sim.drones.is_empty() and operador.dron_listo_en > sim.tick + 40 * Simulacion.TICKS_POR_SEGUNDO,
		"clic derecho: se estrella contra él")
	verificar(operador.tarea == null, "y el operador no salió a pelear")
	avisos.text = ""
	_tecla(KEY_D)
	_avanzar(0.1)
	verificar("listo en" in avisos.text, "si aún no hay otro, avisa: %s" % avisos.text)
	_juego.free()


func prueba_el_ingeniero_fortifica_con_tecla_y_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaDefensas = _juego.get_node("VistaDefensas")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var panel: PanelContainer = _juego.get_node("Interfaz/PanelSeleccion")
	var ingeniero := sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(28.5, 100.5))
	sim.economia.suministros[0] = 500
	_juego.seleccion.elegir([2])
	_avanzar(0.1)
	verificar(not panel._fila.visible, "un fusilero no trae botones de defensas")
	_tecla(KEY_Z)
	_avanzar(0.1)
	verificar(not vista.silueta_visible(), "ni las coloca")
	_juego.seleccion.elegir([ingeniero.id])
	_avanzar(0.1)
	verificar_igual(panel._botones.size(), ingeniero.datos.defensas.size(), "con el ingeniero salen todas")
	verificar(panel._fila.is_visible_in_tree(), "a la vista")
	verificar_igual([panel._botones[0].nombre, panel._botones[0].costo, panel._botones[0].tecla], ["Costales", 15, "Z"], "con nombre, costo y tecla")
	_tecla(KEY_Z)
	_raton_a(_suelo(Vector2(30.5, 97.5)))
	_avanzar(0.1)
	verificar(vista.silueta_visible(), "Z muestra dónde quedaría")
	_tecla(KEY_ESCAPE)
	_avanzar(0.1)
	verificar(not vista.silueta_visible(), "Escape la quita")
	_tecla(KEY_Z)
	_tecla(KEY_R)
	_clic(_suelo(Vector2(28.5, 93.5)), MOUSE_BUTTON_LEFT)
	_avanzar(0.1)
	verificar_igual(vista.planeadas_visibles(), 1, "se ve lo planeado")
	verificar_igual(_elegidas(), [ingeniero.id], "sin perder la selección")
	_avanzar(3.5)
	verificar_igual(sim.defensas.size(), 1, "el ingeniero la empieza")
	verificar_igual(sim.defensas[0].zona.size, Vector2i(1, 4), "R la giró")
	verificar("Construyendo costales" in panel._texto.text, "la ficha lo dice: %s" % panel._texto.text)
	verificar_igual(String(_juego.get_node("VistaUnidades").modelo_de(ingeniero.id).postura()), "trabajar", "se le ve trabajar")
	_avanzar(6.0)
	verificar(sim.defensas[0].terminada() and "Defensa lista: costales." in avisos.text, "y avisa: %s" % avisos.text)
	verificar(vista.nodo_de(sim.defensas[0].id).visible, "está dibujada")
	verificar_igual(vista.planeadas_visibles(), 0, "ya no hay nada pendiente")
	_ctrl_derecho(_suelo(sim.defensas[0].centro()))
	_avanzar(6.0)
	verificar(sim.defensas.is_empty(), "Ctrl y clic derecho la quita")
	# Unas minas del rival.
	var datos: DatosDefensa = ingeniero.datos.defensas[2]
	var minas := sim.ingenieria.empezar(sim, datos, 1, Ingenieria.zona_de(datos, false, Vector2(35.5, 82.5)))
	_camara.ir_a(Vector2(33, 88))
	sim.ingenieria.terminar(sim, minas)
	_avanzar(0.2)
	verificar(not vista.nodo_de(minas.id).visible, "no se ven")
	minas.descubierta = true
	_avanzar(0.1)
	verificar(vista.nodo_de(minas.id).visible, "hasta que se descubren")
	_clic(_suelo(minas.centro()), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(ingeniero.tarea and ingeniero.tarea.tipo == Orden.Tipo.RETIRAR, "clic derecho manda quitarlas")
	_avanzar(12.0)
	verificar(sim.defensas.is_empty(), "y las quita")
	_juego.free()


func prueba_los_paracaidistas_se_piden_con_su_tecla_y_se_ven_caer() -> void:
	var sim := _con_taller()
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var vista: VistaAire = _juego.get_node("VistaAire")
	var lugar := Vector2(sim.mapa.inicio_jugador) + Vector2(14, -8)
	_camara.ir_a(lugar)
	_avanzar(1.0)
	_tecla(KEY_F12)
	_clic(_suelo(lugar))
	_avanzar(0.2)
	verificar_igual(sim.aviacion.naves.size(), 1, "sale el avión")
	verificar("Paracaidistas en camino" in avisos.text, "avisa: %s" % avisos.text)
	var antes := sim.unidades.size()
	var vistos := 0
	for i in 120:
		_avanzar(0.2)
		vistos = maxi(vistos, vista.colgados_visibles())
	verificar(vistos >= 3, "se ven caer: %d" % vistos)
	verificar_igual(vista.colgados_visibles(), 0, "y ya no cuando llegan")
	verificar_igual(sim.unidades.size() - antes, sim.aviacion.gente(0).size(), "quedan en el campo")
	_juego.free()


func prueba_arrastrar_traza_una_linea_de_trincheras() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaDefensas = _juego.get_node("VistaDefensas")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var ids: PackedInt32Array = []
	for i in 2:
		ids.append(sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(28.5 + i, 100.5)).id)
	_juego.seleccion.elegir(ids)
	_tecla(KEY_B)
	_boton(MOUSE_BUTTON_LEFT, _suelo(Vector2(24.5, 96.5)), true)
	_raton_a(_suelo(Vector2(34.5, 96.5)))
	_avanzar(0.1)
	verificar_igual(vista.siluetas_visibles(), 2, "se ven los dos tramos antes de soltar")
	verificar(sim.unidad(ids[0]).tarea == null, "y todavía no se manda nada")
	_boton(MOUSE_BUTTON_LEFT, _suelo(Vector2(34.5, 96.5)), false)
	_avanzar(0.1)
	verificar("2 tramos, 10 m, gratis" in avisos.text, "avisa cuánto: %s" % avisos.text)
	verificar_igual(vista.siluetas_visibles(), 0, "ya no se está colocando")
	verificar_igual(vista.planeadas_visibles(), 2, "quedan planeados")
	verificar(sim.unidad(ids[0]).tarea.destino != sim.unidad(ids[1]).tarea.destino, "cada ingeniero empieza por uno")
	for i in 40:
		_avanzar(1.0)
	verificar(sim.defensas.size() == 2 and sim.defensas.all(func(d: Defensa) -> bool: return d.terminada()), "y los hacen los dos")
	verificar(sim.unidad(ids[0]).pendientes.is_empty() and sim.unidad(ids[0]).tarea == null, "sin nada pendiente")
	_juego.free()


func prueba_atrincherarse_y_hacer_escuadra_con_su_tecla() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: PanelContainer = _juego.get_node("Interfaz/PanelSeleccion")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	_juego.seleccion.elegir([1, 2, 3])
	_avanzar(0.1)
	verificar(panel._cavar.visible and panel._juntar.visible, "salen sus botones")
	_tecla(KEY_PERIOD)
	_avanzar(0.1)
	verificar("Pelotón nuevo: 3" in avisos.text, "avisa: %s" % avisos.text)
	verificar(sim.unidad(1).escuadra != 0 and sim.unidad(1).escuadra == sim.unidad(3).escuadra, "van juntos")
	verificar(not panel._juntar.visible, "ya son una: no hay qué juntar")
	_tecla(KEY_COMMA)
	_avanzar(2.0)
	verificar("Cavando su pozo" in _texto_de(panel, 1), "la ficha lo dice")
	_juego.seleccion.elegir([1, 2, 3])
	_avanzar(14.0)
	verificar_igual(sim.defensas.size(), 3, "tres pozos")
	verificar(sim.defensas.all(func(d: Defensa) -> bool: return d.terminada()), "terminados")
	_juego.free()


func _texto_de(panel: PanelContainer, id: int) -> String:
	_juego.seleccion.elegir([id])
	_avanzar(0.1)
	return panel._texto.text


func prueba_clic_derecho_en_una_casa_entra_y_afuera_sale() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	# La más cercana a la base propia: ahí nadie les tira.
	var casa: Casa = sim.casas[0]
	for otra in sim.casas:
		if otra.centro().distance_to(sim.mapa.inicio_jugador) < casa.centro().distance_to(sim.mapa.inicio_jugador):
			casa = otra
	var ids: PackedInt32Array = []
	for i in 8:
		sim.unidad(i + 1).posicion = casa.fachada(casa.centro() + Vector2(0, 50)) + Vector2(i - 3.5, 2.0)
		sim.unidad(i + 1).puesto = sim.unidad(i + 1).posicion
		ids.append(i + 1)
	_camara.ir_a(casa.centro())
	_avanzar(2.0)
	_juego.seleccion.elegir(ids)
	var techo := _camara.unproject_position(Vector3(casa.centro().x, VistaCasas.altura_de(casa.zona), casa.centro().y))
	var raton := InputEventMouseMotion.new()
	raton.position = techo
	arbol.root.push_input(raton)
	_avanzar(0.1)
	var barras: Control = _juego.get_node("Interfaz/BarrasVida")
	verificar_igual(barras.letreros(), PackedStringArray(["0/%d   Entrar" % casa.cupo()]), "el letrero invita a entrar")
	_clic(techo, MOUSE_BUTTON_RIGHT)
	_avanzar(6.0)
	verificar_igual(Guarnicion.ocupantes(sim, casa).size(), casa.cupo(), "se llenó")
	_juego.seleccion.elegir([])
	_clic(techo)
	verificar_igual(_elegidas().size(), casa.cupo(), "clic en la casa elige a los de adentro")
	_clic(_suelo(casa.centro() + Vector2(0, casa.zona.size.y / 2.0 + 5.0)), MOUSE_BUTTON_RIGHT)
	_avanzar(4.0)
	verificar(Guarnicion.ocupantes(sim, casa).is_empty(), "todos salieron")
	_juego.free()


func prueba_clic_en_un_puente_lo_derriba_y_lo_repara() -> void:
	await _abrir()
	var sim: Simulacion = _juego.simulacion
	var puente := sim.puentes[0]
	for otro in sim.puentes:
		if otro.centro().distance_to(Vector2(sim.mapa.inicio_jugador)) < puente.centro().distance_to(Vector2(sim.mapa.inicio_jugador)):
			puente = otro
	_camara.ir_a(puente.centro())
	await _avanzar(1.2)
	var cohetes := sim.crear_unidad(load("res://datos/unidades/antiblindaje.tres"), 0, Vector2(sim.mapa.inicio_jugador))
	var ingeniero := sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(sim.mapa.inicio_jugador))
	_juego.seleccion.elegir([cohetes.id])
	await _ctrl_derecho(_suelo(puente.centro()))
	await _avanzar(0.2)
	verificar(cohetes.tarea != null and cohetes.tarea.tipo == Orden.Tipo.ATACAR and cohetes.tarea.objetivo == puente.id,
		"Ctrl y clic derecho lo ataca")
	puente.vida = 0.0
	sim.destrozos.tirar_puente(sim, puente)
	_juego.seleccion.elegir([cohetes.id, ingeniero.id])
	await _clic(_suelo(puente.centro()), MOUSE_BUTTON_RIGHT)
	await _avanzar(0.2)
	verificar(ingeniero.tarea != null and ingeniero.tarea.tipo == Orden.Tipo.REPARAR, "el ingeniero va a repararlo")
	verificar(cohetes.tarea != null and cohetes.tarea.tipo == Orden.Tipo.MOVER, "los demás solo caminan")
	var vista: VistaDestrozos = _juego.get_node("VistaMapa").destrozos
	verificar(vista.restos_de(sim.puentes.find(puente)) != null, "se ven los pedazos")
	_juego.free()


func prueba_lo_roto_se_ve_roto() -> void:
	await _abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaDestrozos = _juego.get_node("VistaMapa").destrozos
	var arbol := Vector2i(-1, -1)
	for y in sim.mapa.alto:
		for x in sim.mapa.ancho:
			if sim.mapa.tipo(Vector2i(x, y)) == MapaSim.Celda.ARBOL:
				arbol = Vector2i(x, y)
	sim.destrozos.golpear(sim, Vector2(arbol) + Vector2(0.5, 0.5), 500.0, 0.3, Vector2(arbol))
	await _avanzar(0.3)
	verificar_igual(vista.caidos(), sim.destrozos.rotas.filter(func(r: Dictionary) -> bool:
		return r.era == MapaSim.Celda.ARBOL).size(), "el árbol caído tiene su figura")
	verificar(not vista._en_pie.has(arbol), "y el que estaba en pie ya no se ve")
	await _avanzar(1.3)
	verificar(vista._caidos[arbol].basis.y.y < 0.2, "queda acostado")
	_juego.free()


func prueba_suben_con_clic_derecho_y_bajan_con_u() -> void:
	await _abrir()
	var sim: Simulacion = _juego.simulacion
	var cerca: Vector2 = sim.unidad(1).posicion
	var vehiculo := sim.crear_unidad(load("res://datos/unidades/transporte.tres"), 0,
		sim.destino_posible(1, cerca + Vector2(7, 0)))
	_camara.ir_a(vehiculo.posicion)
	await _avanzar(1.2)
	var suben: PackedInt32Array = [1, 2]
	_juego.seleccion.elegir(suben)
	_juego.seleccion.guardar_grupo(3)
	await _clic(_en_pantalla(vehiculo.id), MOUSE_BUTTON_RIGHT)
	await _avanzar(0.2)
	verificar_igual(sim.unidad(1).tarea.tipo, Orden.Tipo.SUBIR, "clic derecho sobre el transporte: suben")
	await _avanzar(10.0)
	verificar_igual(Transporte.pasajeros(sim, vehiculo).size(), 2, "van dentro")
	verificar_igual(_elegidas(), [vehiculo.id], "queda elegido el transporte")
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	verificar(vista.modelo_de(1) == null, "ya no se ven")
	verificar(_juego._panel_seleccion._texto.text.contains("Lleva 2 de 8"), "el panel dice a quiénes lleva")
	_juego.seleccion.elegir([])
	await _tecla(KEY_3)
	verificar_igual(_elegidas(), [vehiculo.id], "por su grupo responde el transporte")
	await _tecla(KEY_U)
	await _avanzar(4.0)
	verificar_igual(sim.a_bordo.size(), 0, "U: bajan")
	verificar(vista.modelo_de(1) != null and vista.modelo_de(2) != null, "y se ven otra vez")
	await _tecla(KEY_U)
	verificar(_juego.get_node("Interfaz/Avisos").text.contains("vacío"), "vacío, avisa en vez de callar")
	_juego.free()


func prueba_la_base_avanzada_se_coloca_con_k() -> void:
	await _abrir()
	var sim: Simulacion = _juego.simulacion
	sim.economia.suministros[0] = 1000
	var punto: PuntoSuministro = sim.economia.puntos[0]
	for otro in sim.economia.puntos:
		if otro.lugar.distance_to(Vector2(sim.mapa.inicio_jugador)) < punto.lugar.distance_to(Vector2(sim.mapa.inicio_jugador)):
			punto = otro
	var datos: DatosEdificio = sim.construibles[0][3]
	var esquina := Vector2i(-1, -1)
	punto.bando = 0
	for y in range(-14, 15):
		for x in range(-14, 15):
			var sitio := Vector2i(punto.lugar) + Vector2i(x, y)
			if esquina.x < 0 and sim.impedimento(datos, 0, sitio) == Simulacion.Impedimento.NINGUNO:
				esquina = sitio
	verificar(esquina.x >= 0, "hay lugar junto al punto")
	_camara.ir_a(punto.lugar)
	await _avanzar(1.2)
	var antes := sim.edificios.size()
	await _tecla(KEY_K)
	await _clic(_suelo(Vector2(esquina) + Vector2(datos.tamano) / 2.0))
	await _avanzar(0.3)
	verificar_igual(sim.edificios.size(), antes + 1, "K y clic la levanta")
	verificar(sim.edificios[-1].datos.avanzada, "es la base avanzada")
	_juego.free()


func prueba_llevarse_a_un_herido_con_un_clic() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	sim.crear_unidad(load("res://datos/unidades/medico.tres"), 0, Vector2(30.5, 100.5))
	var caido := sim.unidad(2)
	caido.posicion = Vector2(20.5, 113.5)
	caido.posicion_anterior = caido.posicion
	_avanzar(0.1)
	caido.vida = 0.0
	_avanzar(1.0)
	_juego.seleccion.elegir([1, 3])
	_clic(_suelo(caido.posicion), MOUSE_BUTTON_RIGHT)
	_avanzar(0.2)
	var tipos := [sim.unidad(1).tarea.tipo, sim.unidad(3).tarea.tipo]
	tipos.sort()
	verificar_igual(tipos, [Orden.Tipo.MOVER, Orden.Tipo.ARRASTRAR], "uno va por él y el otro solo camina")
	var lleva := sim.unidad(1) if sim.unidad(1).arrastra else sim.unidad(3)
	for i in 120:
		if not lleva.sujeta:
			_avanzar(0.1)
	_avanzar(0.5)
	verificar(lleva.sujeta, "lo tiene agarrado")
	verificar_igual(String(vista.modelo_de(lleva.id).postura()), "arrastrar", "se ve que tira de él")
	verificar(String(vista.modelo_de(2).postura()).begins_with("herido"), "y al otro en el suelo")
	verificar(vista.modelo_de(2).position.distance_to(Vector3(caido.posicion.x, 0, caido.posicion.y)) < 0.3, "va con él")
	_juego.free()


## A la vista de los que empiezan, pero lejos para que no vayan por él sin que se les ordene.
func _lugar_a_la_vista(sim: Simulacion) -> Vector2:
	var desde := sim.unidad(1).posicion
	for lejos: int in range(16, 24):
		for paso in 32:
			var lugar := (desde + Vector2.from_angle(TAU * paso / 32.0) * lejos).floor() + Vector2(0.5, 0.5)
			if sim.rutas.cabe(lugar) and sim.mapa.vista_libre(desde, lugar) \
					and sim.unidades.all(func(u: Unidad) -> bool: return u.posicion.distance_to(lugar) > 14.0):
				return lugar
	return desde


func prueba_rendidos_y_prisioneros_se_ven_y_se_avisan() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var vista: VistaUnidades = _juego.get_node("VistaUnidades")
	var barras: Control = _juego.get_node("Interfaz/BarrasVida")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var suyo := sim.crear_unidad(load("res://datos/unidades/fusilero_interior.tres"), 1, _lugar_a_la_vista(sim))
	suyo.listo_en = 1000000
	for unidad in sim.unidades:
		unidad.listo_en = 1000000
	_avanzar(1.0)
	suyo.vida = 20.0
	suyo.supresion = 1.0
	suyo.bajo_fuego_en = sim.tick
	_avanzar(0.6)
	verificar(sim.rendido(suyo.id) != null, "se rinde")
	verificar_igual(barras.rendidos_visibles(), 1, "con bandera blanca")
	verificar(avisos.text.contains("prisionero"), "y se explica qué hacer: %s" % avisos.text)
	verificar_igual(String(vista.modelo_de(suyo.id).postura()), "rendido", "de rodillas")
	_juego.seleccion.elegir([1])
	_clic(_suelo(suyo.posicion), MOUSE_BUTTON_RIGHT)
	for i in 100:
		if suyo.captor != 0:
			_avanzar(0.1)
	_avanzar(0.5)
	verificar_igual(suyo.captor, 0, "un clic ahí lo toma prisionero")
	verificar_igual(String(vista.modelo_de(suyo.id).postura()), "preso", "camina con las manos en la nuca")
	for i in 400:
		if sim.presos[0] == 0:
			_avanzar(0.1)
	verificar_igual(sim.presos[0], 1, "llega a la base")
	_avanzar(0.1)
	verificar(vista.modelo_de(suyo.id) == null, "y deja de verse")
	verificar(avisos.text.contains("+40"), "avisa lo que dio: %s" % avisos.text)
	_juego.free()


func prueba_el_minimapa_lleva_la_camara_y_da_ordenes() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var plano: Minimapa = _juego.get_node("Interfaz/Minimapa")
	var origen := plano.global_position
	var lejos := Vector2(100, 40)
	for giro in 4:
		verificar(plano.en_mapa(plano.en_plano(lejos)).distance_to(lejos) < 0.01, "ida y vuelta con giro %d" % giro)
		verificar(Rect2(Vector2.ZERO, plano.size).has_point(plano.en_plano(lejos)), "cabe en su esquina")
		_camara.girar(1)
		_avanzar(2.0)
	# Lo que está arriba en la pantalla está arriba en el plano.
	var adelante := _camara.punto_en_suelo(Vector2(800, 100)) - _camara.punto_en_suelo(Vector2(800, 800))
	var en_plano := plano.en_plano(lejos + adelante) - plano.en_plano(lejos)
	verificar(en_plano.normalized().distance_to(Vector2.UP) < 0.05, "apunta igual que la cámara: %s" % en_plano)
	_clic(origen + plano.en_plano(lejos))
	_avanzar(2.0)
	verificar(_camara.foco().distance_to(lejos) < 1.0, "clic lleva la cámara: %s" % _camara.foco())
	_juego.seleccion.elegir([1, 2])
	var meta := Vector2(40, 88)
	_clic(origen + plano.en_plano(meta), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar_igual(_elegidas(), [1, 2], "siguen elegidos")
	var tarea: Tarea = sim.unidad(1).tarea
	verificar(tarea != null and tarea.destino.distance_to(meta) < 4.0, "clic derecho los manda")
	verificar(_camara.foco().distance_to(lejos) < 1.0, "sin mover la cámara")
	_tecla(KEY_A)
	_clic(origen + plano.en_plano(lejos))
	_avanzar(0.1)
	verificar(sim.unidad(1).tarea.destino.distance_to(lejos) < 8.0, "A y clic avanza atacando")
	# Fuera del rombo, el clic es para el juego.
	_clic(origen + Vector2(3, 3))
	_avanzar(0.1)
	verificar(_elegidas().is_empty(), "en la esquina vacía suelta la selección")
	_juego.free()


func prueba_patrullar_con_p_y_arrastrando() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var ordenes: Node = _juego.get_node("VistaOrdenes")
	var casa: Casa = sim.casas[0]
	for otra in sim.casas:
		if otra.centro().distance_to(sim.mapa.inicio_jugador) < casa.centro().distance_to(sim.mapa.inicio_jugador):
			casa = otra
	_camara.ir_a(casa.centro())
	_avanzar(2.0)
	_juego.seleccion.elegir([1, 2, 3, 4])
	_avanzar(0.1)
	verificar(panel._patrullar.visible, "hay botón")
	_tecla(KEY_P)
	_avanzar(0.1)
	verificar(not ordenes.zona_previa.is_empty(), "enseña la zona antes de ordenar")
	_clic(_suelo(casa.centro()), MOUSE_BUTTON_RIGHT)
	_avanzar(0.1)
	verificar(ordenes.zona_previa.is_empty() and sim.patrullas.is_empty(), "clic derecho lo cancela")
	_tecla(KEY_P)
	_arrastrar(_suelo(casa.centro()), _suelo(casa.centro() + Vector2(14, 0)))
	_avanzar(0.1)
	verificar_igual(sim.patrullas.size(), 1, "patrullas")
	if sim.patrullas:
		verificar(absf(sim.patrullas[0].radio - 14.0) <= 1.0, "arrastrar da el tamaño: %s" % sim.patrullas[0].radio)
		verificar(sim.patrullas[0].centro.distance_to(casa.centro()) < 0.5, "y el clic, el centro")
	verificar("Van a registrar" in avisos.text, "lo dice: %s" % avisos.text)
	verificar_igual(_elegidas(), [1, 2, 3, 4], "siguen elegidos")
	verificar("Patrulla: 0 de" in panel._texto.text, "la ficha lleva la cuenta: %s" % panel._texto.text)
	_tecla(KEY_F4)
	_avanzar(0.5)
	_tecla(KEY_F4)
	panel._patrullar.pressed.emit()
	_clic(_suelo(casa.centro()))
	_avanzar(0.1)
	verificar_igual(sim.patrulla(sim.unidad(1).patrulla).radio, Patrullas.RADIO_NORMAL, "con un clic, el tamaño normal")
	_tecla(KEY_S)
	_avanzar(0.7)
	verificar(sim.patrullas.is_empty() and not "Patrulla:" in panel._texto.text, "S los detiene")
	_juego.free()


func _clic_en(control: Control, donde: Vector2, boton := MOUSE_BUTTON_LEFT, mayus := false) -> void:
	_clic(control.get_global_transform_with_canvas() * donde, boton, mayus)


func prueba_tarjetas_por_soldado() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var tarjetas: FichasTropa = _juego.get_node("Interfaz/PanelSeleccion").tarjetas
	_juego.seleccion.elegir([1, 2, 5])
	sim.unidad(2).vida = sim.unidad(2).datos.vida * 0.25
	sim.unidad(5).supresion = 1.0
	_juego._process(0.0)
	# El panel se acomoda al siguiente cuadro.
	await esperar_cuadros(2)
	verificar_igual(tarjetas.fichas.map(func(f: Dictionary) -> int: return f.ids[0]), [1, 2, 5], "una por elegido")
	verificar_igual(tarjetas.fichas[1].vida, 0.25, "con su vida")
	verificar_igual(tarjetas.fichas[2].texto, "Suprimido", "y lo que le pasa")
	verificar(sim.unidad(2).nombre in tarjetas._get_tooltip(tarjetas.lugar_de(1).get_center()), "al señalarla dice quién es")
	_clic_en(tarjetas, tarjetas.lugar_de(0).get_center(), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [2, 5], "Mayús + clic lo quita")
	_juego._process(0.0)
	await esperar_cuadros(2)
	var antes := _camara.foco()
	_camara.ir_a(antes + Vector2(30, -30))
	_avanzar(1.0)
	await esperar_cuadros(2)
	_clic_en(tarjetas, tarjetas.lugar_de(1).get_center(), MOUSE_BUTTON_RIGHT)
	_avanzar(1.0)
	verificar(_camara.foco().distance_to(sim.unidad(5).posicion) < 2.0, "clic derecho lleva la cámara con él")
	verificar(sim.unidad(5).tarea == null, "sin mandarlo a ningún lado")
	_clic_en(tarjetas, tarjetas.lugar_de(1).get_center())
	verificar_igual(_elegidas(), [5], "clic: queda solo él")
	_juego.free()


func prueba_con_muchos_las_tarjetas_van_por_tipo() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var ids: PackedInt32Array = []
	for i in 12:
		sim.crear_unidad(load("res://datos/unidades/medico.tres"), 0, Vector2(20 + i, 108))
	for unidad in sim.unidades:
		if unidad.bando == 0:
			ids.append(unidad.id)
	_juego.seleccion.elegir(ids)
	_juego._process(0.0)
	await esperar_cuadros(2)
	var tarjetas: FichasTropa = panel.tarjetas
	verificar_igual(tarjetas.fichas.map(func(f: Dictionary) -> int: return f.cuantos), [4, 2, 2, 12], "una por tipo, con cuántos")
	verificar("20 elegidos" in panel._texto.text, "el renglón no se alarga: %s" % panel._texto.text)
	verificar(panel.get_global_rect().size.x < 900.0, "y cabe en la pantalla")
	_clic_en(tarjetas, tarjetas.lugar_de(3).get_center())
	verificar_igual(_elegidas().size(), 12, "clic: quedan los de ese tipo")
	_juego.free()


func prueba_barra_de_grupos() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var barra: BarraGrupos = _juego.get_node("Interfaz/Grupos")
	verificar(not barra.visible, "sin grupos ni elegidos no estorba")
	_juego.seleccion.elegir([1, 2, 5])
	_juego._process(0.0)
	await esperar_cuadros(2)
	verificar_igual(barra.libre, 1, "ofrece formar el primero")
	_clic_en(barra, barra.lugar_de(0).get_center())
	verificar_igual(Array(_juego.seleccion.grupo(1)), [1, 2, 5], "el botón + lo forma")
	_juego.seleccion.elegir([3, 4])
	_tecla(KEY_4, true)
	_avanzar(0.15)
	await esperar_cuadros(2)
	verificar_igual(barra.grupos.map(func(g: Dictionary) -> int: return g.numero), [1, 4], "salen los que existen")
	verificar_igual(barra.grupos.map(func(g: Dictionary) -> bool: return g.elegido), [false, true], "se marca el elegido")
	verificar_igual(barra.libre, 2, "y ofrece el siguiente libre")
	_clic_en(barra, barra.lugar_de(0).get_center())
	verificar_igual(_elegidas(), [1, 2, 5], "clic lo llama")
	_clic_en(barra, barra.lugar_de(1).get_center(), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [1, 2, 3, 4, 5], "Mayús + clic lo suma")
	sim.unidad(1).vida = 0.0
	sim.eventos.clear()
	sim.retirar_bajas()
	_juego._atender_eventos()
	_avanzar(0.15)
	verificar_igual([barra.grupos[0].cuantos, barra.grupos[0].heridos], [2, 1], "un herido se cuenta aparte")
	_juego.free()


func prueba_botones_de_ordenes() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var destino := _suelo(sim.unidad(1).posicion + Vector2(5, 0))
	_juego.seleccion.elegir([1])
	_juego._process(0.0)
	panel._avanzar.pressed.emit()
	_juego._process(0.0)
	verificar_igual(_juego._control.modo(), &"orden_avanzar", "Avanzar espera el lugar")
	verificar(panel._avanzar.activa, "y su botón se enciende")
	_clic(destino)
	_avanzar(0.1)
	verificar(sim.unidad(1).tarea != null and sim.unidad(1).tarea.tipo == Orden.Tipo.AVANZAR, "el clic lo ordena")
	verificar_igual(_juego._control.modo(), &"", "y se apaga")
	_juego._process(0.0)
	verificar(not panel._avanzar.activa, "también el botón")
	panel._ordenes[&"orden_alto"].pressed.emit()
	_avanzar(0.1)
	verificar(sim.unidad(1).tarea == null and not sim.unidad(1).mantener, "Alto lo detiene")
	panel._ordenes[&"orden_mantener"].pressed.emit()
	_avanzar(0.1)
	verificar(sim.unidad(1).mantener, "Mantener lo deja fijo")
	verificar(not panel._dron.visible and not panel._bajar.visible and not panel._fuego.visible,
		"solo salen las órdenes que puede cumplir")
	var camion := sim.crear_unidad(load("res://datos/unidades/camion.tres"), 0, Vector2(26, 98))
	_juego.seleccion.elegir([camion.id])
	_juego._process(0.0)
	verificar(not panel._avanzar.visible, "a un camión no se le ofrece avanzar atacando")
	_juego.free()


func prueba_granada_y_humo_con_tecla_boton_y_minimapa() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	var ordenes: Node = _juego.get_node("VistaOrdenes")
	var avisos: Label = _juego.get_node("Interfaz/Avisos")
	var combate: Node = _juego.get_node("VistaCombate")
	var destino := sim.unidad(1).posicion + Vector2(9, -9)
	_juego.seleccion.elegir([1, 2, 5])
	_juego._process(0.0)
	verificar_igual([panel._lanzar[0].cantidad, panel._lanzar[0].tecla], [2, "L"], "cuántas hay y su tecla")
	_tecla(KEY_L)
	_juego._control._raton = _suelo(destino)
	_juego._process(0.0)
	verificar_igual(_juego._control.modo(), &"orden_granada", "espera el lugar")
	verificar(not ordenes.caida_previa.is_empty() and ordenes.alcances.size() == 1, "enseña lo que abarca y quién la lanza")
	_clic(_suelo(destino), MOUSE_BUTTON_LEFT, true)
	_avanzar(0.1)
	verificar_igual(ordenes.caidas_a_la_vista(), 1, "se ve dónde va a caer")
	verificar(combate.balas_visibles() >= 1, "y la granada en el aire")
	verificar_igual(_juego._control.modo(), &"orden_granada", "con Mayús sigue lista")
	_clic(_suelo(destino))
	_avanzar(0.1)
	verificar_igual(_juego._control.modo(), &"", "sin Mayús, ya no")
	verificar_igual(panel._lanzar[0].cantidad, 0, "se acabaron")
	_tecla(KEY_L)
	verificar("Todavía no" in avisos.text and _juego._control.modo() == &"", "dice cuánto falta: %s" % avisos.text)
	panel._lanzar[1].pressed.emit()
	verificar(_juego._control.pulsar_minimapa(destino, false, false), "desde el minimapa")
	_avanzar(3.0)
	verificar_igual(sim.humos.size(), 1, "hay humo")
	verificar(combate.particulas.bocanadas > 40, "y se ve espeso: %d" % combate.particulas.bocanadas)
	_juego.seleccion.elegir([5])
	_juego._process(0.0)
	verificar(not panel._lanzar[0].visible and not panel._lanzar[1].visible, "un ametrallador no lleva")
	_tecla(KEY_I)
	verificar("fusileros y médicos" in avisos.text, "y se dice quién sí: %s" % avisos.text)
	_tecla(KEY_O)
	_clic(_suelo(destino), MOUSE_BUTTON_RIGHT)
	verificar_igual(_juego._control.modo(), &"", "clic derecho cancela")
	_juego.free()


func prueba_alto_el_fuego_y_orientar_con_teclas() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var panel: Control = _juego.get_node("Interfaz/PanelSeleccion")
	_juego.seleccion.elegir([1, 2])
	sim.unidad(1).sin_fuego = true
	_tecla(KEY_Y)
	_avanzar(0.2)
	verificar(sim.unidad(1).sin_fuego and sim.unidad(2).sin_fuego, "a medias, los calla a todos")
	verificar_igual(panel._callar.nombre, "Fuego libre", "el botón ofrece lo contrario")
	verificar(panel.tarjetas.fichas.all(func(f: Dictionary) -> bool: return f.texto == "No dispara"), "sus tarjetas lo dicen")
	_tecla(KEY_Y)
	_avanzar(0.2)
	verificar(not sim.unidad(1).sin_fuego and not sim.unidad(2).sin_fuego, "otra vez y vuelven a tirar")
	var centro := (sim.unidad(1).posicion + sim.unidad(2).posicion) / 2.0
	_tecla(KEY_O)
	_juego._process(0.0)
	verificar(not _juego.get_node("VistaOrdenes").frente_previo.is_empty(), "enseña la flecha")
	_clic(_suelo(centro + Vector2(0, -8)))
	_avanzar(0.1)
	for id: int in [1, 2]:
		verificar(sim.unidad(id).frente.dot(Vector2(0, -1)) > 0.99, "el %d cuida ese lado: %s" % [id, sim.unidad(id).frente])
	_tecla(KEY_O)
	_arrastrar(_suelo(centro + Vector2(0, -8)), _suelo(centro + Vector2(6, -8)))
	_avanzar(0.1)
	verificar(sim.unidad(1).frente.dot(Vector2(1, 0)) > 0.99, "arrastrando cuenta el trazo: %s" % sim.unidad(1).frente)
	_juego.free()


func prueba_cada_unidad_y_orden_tiene_su_icono() -> void:
	var vistos: Dictionary[String, bool] = {}
	for carpeta: String in ["unidades", "edificios", "defensas", "aire"]:
		for archivo in ResourceLoader.list_directory("res://datos/" + carpeta):
			if archivo.ends_with(".tres"):
				var datos: Resource = load("res://datos/%s/%s" % [carpeta, archivo])
				if datos is DatosDefensa and datos.costo == 0:
					# Los restos de vehículos no se construyen: no salen en ningún botón.
					continue
				var icono: Texture2D = datos.icono
				verificar(icono != null, "%s: icono" % archivo)
				if icono:
					verificar(not vistos.has(icono.resource_path), "%s: es solo suyo, también entre ejércitos" % archivo)
					vistos[icono.resource_path] = true
	# Lo que comparten los dos lleva el color de cada uno.
	var interior: DatosFaccion = load("res://datos/facciones/mando_interior.tres")
	for ruta: String in ["edificios/fortin", "edificios/torre", "edificios/bunker", "defensas/foso", "defensas/costales", "defensas/alambre", "defensas/minas", "defensas/trinchera", "defensas/erizos", "defensas/red", "defensas/refugio", "aire/avion", "aire/helicoptero"]:
		var comun: Texture2D = load("res://datos/%s.tres" % ruta).icono
		verificar(interior.retrato_de(comun) != comun, "%s: el Interior tiene el suyo" % ruta)


## Con un taller terminado y dinero de sobra.
func _con_taller() -> Simulacion:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	sim.economia.suministros[0] = 2000
	var taller: Edificio = null
	for r in range(6, 40):
		for i in 24:
			if taller == null:
				taller = sim.crear_edificio(load("res://datos/edificios/taller.tres"), 0,
					Vector2i((Vector2(sim.mapa.inicio_jugador) + Vector2.from_angle(i * TAU / 24.0) * r).round()))
	verificar(taller != null and taller.terminado(), "hay taller")
	return sim


func prueba_pedir_apoyo_aereo_con_teclas_botones_y_minimapa() -> void:
	_abrir()
	_tecla(KEY_F6)
	_avanzar(0.05)
	verificar("taller" in _juego.get_node("Interfaz/Avisos").text, "sin taller dice qué falta")
	_juego.free()
	var sim := _con_taller()
	var ordenes: VistaOrdenes = _juego.get_node("VistaOrdenes")
	var panel: Control = _juego.get_node("Interfaz/PanelEconomia")
	var centro := Vector2(sim.mapa.inicio_jugador) + Vector2(8, -8)
	_camara.ir_a(centro)
	_avanzar(0.8)
	_tecla(KEY_F6)
	_juego._process(0.0)
	verificar(not ordenes.aire_previo.is_empty(), "enseña la franja")
	_clic(Vector2(800, 450), MOUSE_BUTTON_RIGHT)
	_juego._process(0.0)
	verificar(ordenes.aire_previo.is_empty() and sim.aviacion.naves.is_empty(), "clic derecho lo cancela")
	panel._apoyos[0].pressed.emit()
	_arrastrar(_suelo(centro), _suelo(centro + Vector2(0, 6)))
	_avanzar(0.1)
	verificar_igual(sim.aviacion.naves.size(), 1, "el avión viene")
	if sim.aviacion.naves.size() == 1:
		verificar(sim.aviacion.naves[0].destino.distance_to(centro) < 0.2, "donde empezó el trazo")
		verificar(sim.aviacion.naves[0].rumbo.dot(Vector2.DOWN) > 0.99, "y por donde se arrastró")
	verificar(panel._apoyos[0].nota.begins_with("1") and panel._apoyos[0].nota.ends_with(" s"), "el botón cuenta la espera: " + panel._apoyos[0].nota)
	_tecla(KEY_F7)
	_clic(_suelo(centro))
	_avanzar(0.1)
	var heli := sim.aviacion.de(0, Aviacion.HELICOPTERO)
	verificar(heli != null and heli.destino.distance_to(centro) < 0.2, "el helicóptero también")
	verificar_igual(panel._apoyos[1].nota, "Moverlo", "y se puede mover")
	_tecla(KEY_F7)
	verificar(_juego._control.pulsar_minimapa(Vector2(60, 60), false, false), "desde el minimapa")
	_avanzar(0.1)
	verificar(heli != null and heli.destino.distance_to(Vector2(60, 60)) < 0.1, "va a donde se le dijo")
	_avanzar(7.0)
	verificar(not sim.aviacion.fuegos.is_empty(), "arde")
	verificar(_juego.get_node("VistaAire").modelo_de(heli.id) != null, "se dibuja")
	_juego.free()


func prueba_derribos_se_ven_y_se_avisan() -> void:
	var sim := _con_taller()
	var aire: VistaAire = _juego.get_node("VistaAire")
	for bando in 2:
		sim.aviacion.listo_en = [[0, 0, 0], [0, 0, 0]]
		sim.ordenar(Orden.aereo(0, Aviacion.HELICOPTERO, Vector2(sim.mapa.inicio_jugador)))
		_avanzar(3.0)
		var nave := sim.aviacion.naves[0]
		nave.bando = bando
		nave.visto_hasta = sim.tick + 100
		_avanzar(0.1)
		nave.vida = 0.0
		_avanzar(0.1)
		verificar(aire.modelo_de(nave.id) == null, "deja de volar")
		verificar(["Derribaron tu", "Derribaste un"][bando] in _juego.get_node("Interfaz/Avisos").text, "y se dice")
	_juego.free()


func prueba_volar_el_dron_con_su_camara() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var piloto: PilotoDron = _juego.piloto
	_tecla(KEY_F8)
	verificar(not piloto.activo, "sin operador no")
	var operador := sim.crear_unidad(load("res://datos/unidades/operador_dron.tres"), 0, Vector2(sim.mapa.inicio_jugador) + Vector2(0, 5))
	_avanzar(0.1)
	_juego.seleccion.elegir([operador.id])
	_tecla(KEY_F8)
	_avanzar(0.3)
	verificar(piloto.activo and piloto.visible, "vuela")
	verificar(arbol.root.get_camera_3d() == piloto._camara, "se ve por su cámara")
	verificar_igual(_juego.get_node("Interfaz/PanelEconomia").modulate.a, 0.0, "sin paneles encima")
	var antes := piloto.dron().posicion
	# Hacia el centro del mapa, para que no salga de él.
	piloto._rumbo = (Vector2(sim.mapa.ancho, sim.mapa.alto) / 2.0 - antes).angle()
	Input.action_press(&"camara_arriba")
	_avanzar(2.0)
	Input.action_release(&"camara_arriba")
	verificar(piloto.dron().posicion.distance_to(antes) > 15.0, "avanza: %.1f m" % piloto.dron().posicion.distance_to(antes))
	_tecla(KEY_S)
	verificar(_juego.seleccion.ids().has(operador.id), "las teclas no llegan a la tropa")
	_tecla(KEY_ESCAPE)
	_avanzar(0.1)
	verificar(not piloto.activo and not _juego.get_node("Interfaz/Menu").visible, "Esc lo suelta sin abrir el menú")
	_juego.get_node("Interfaz/PanelSeleccion").ordenar.emit(&"volar_dron")
	_avanzar(0.1)
	verificar(piloto.activo, "y su botón lo vuelve a tomar en el aire")
	piloto._rumbo = (Vector2(sim.mapa.ancho, sim.mapa.alto) / 2.0 - piloto.dron().posicion).angle()
	# Un enemigo delante: clic y va contra él.
	var hacia := Vector2.from_angle(piloto._rumbo)
	var rival: Unidad = null
	for metros: float in [11.0, 9.0, 13.0, 7.0, 15.0]:
		for lado: float in [0.0, 0.2, -0.2, 0.35, -0.35]:
			if rival == null:
				rival = sim.crear_unidad(load("res://datos/unidades/fusilero.tres"), 1, piloto.dron().posicion + hacia.rotated(lado) * metros)
	verificar(rival != null, "cabe un enemigo delante")
	if rival:
		rival.sin_fuego = true
		_avanzar(0.6)
		_clic(piloto._camara.unproject_position(Vector3(rival.posicion.x, 0.9, rival.posicion.y)))
		_avanzar(0.1)
		verificar(piloto.dron() != null and piloto.dron().objetivo == rival.id, "se lanza contra él")
		_avanzar(3.0)
		verificar(sim.unidad(rival.id) == null, "y lo alcanza")
	verificar(not piloto.activo, "al estrellarse se sale solo")
	verificar(arbol.root.get_camera_3d() == _camara, "vuelve la cámara de siempre")
	verificar_igual(_juego.get_node("Interfaz/PanelEconomia").modulate.a, 1.0, "y los paneles")
	_juego.free()


func prueba_un_clic_elige_a_toda_la_escuadra() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	sim.agrupar([2, 3, 4])
	_clic(_en_pantalla(3))
	verificar_igual(_elegidas(), [2, 3, 4], "uno trae a los demás")
	_clic(_en_pantalla(1), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [1, 2, 3, 4], "Mayús suma")
	_clic(_en_pantalla(2), MOUSE_BUTTON_LEFT, true)
	verificar_igual(_elegidas(), [1], "y quita la escuadra entera")
	for abajo: bool in [true, false]:
		var evento := InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.position = _en_pantalla(3)
		evento.pressed = abajo
		evento.alt_pressed = true
		arbol.root.push_input(evento)
	verificar_igual(_elegidas(), [3], "con Alt, solo él")
	_juego.free()


func prueba_mejorar_y_desmontar_desde_el_panel() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	sim.economia.suministros[0] = 1000
	_juego.seleccion.elegir_edificio(-1)
	await _avanzar(0.2)
	var panel: Control = _juego._panel_edificio
	verificar_igual(panel._casillas_mejora.size(), 3, "el Puesto ofrece tres mejoras")
	verificar(panel._lado_mejoras.is_visible_in_tree() and panel._desmontar == null, "se ven, y el Puesto no se desmonta")
	panel._casillas_mejora[1].pressed.emit()
	await _avanzar(0.3)
	verificar_igual(sim.edificios[0].mejora, 1, "un clic la empieza")
	verificar(panel._casillas_mejora[1].activa and panel._casillas_mejora[1].nota.ends_with("s"), "y dice cuánto falta")
	panel._casillas_mejora[1].pressed.emit()
	await _avanzar(0.3)
	verificar_igual([sim.edificios[0].mejora, sim.economia.suministros[0] >= 1000], [-1, true], "otro clic la cancela y devuelve todo")
	panel._casillas_mejora[1].pressed.emit()
	await _avanzar(sim.edificios[0].datos.mejoras[1].duracion + 1.0)
	verificar_igual(panel._casillas_mejora[1].nota, "Lista", "terminada")
	verificar_igual(_juego._vista_edificios.modelo_de(-1)._puestas.size(), 1, "y su antena se ve junto al edificio")
	var cuartel: Edificio = sim.crear_edificio(sim.construibles[0][0], 0, Vector2i(sim.edificios[0].centro()) + Vector2i(8, 8))
	if cuartel == null:
		cuartel = sim.crear_edificio(sim.construibles[0][0], 0, Vector2i(sim.edificios[0].centro()) + Vector2i(-14, 8))
	verificar(cuartel != null, "hay lugar para un cuartel")
	_juego.seleccion.elegir_edificio(cuartel.id)
	await _avanzar(0.2)
	panel._desmontar.pressed.emit()
	await _avanzar(0.1)
	verificar(cuartel.vida > 0.0, "el primer clic solo pregunta")
	panel._desmontar.pressed.emit()
	await _avanzar(0.2)
	verificar(cuartel.vida == 0.0 and _juego.seleccion.edificio == 0, "el segundo lo quita")
	verificar(not _juego._avisos.get_children().any(func(n: Node) -> bool: return n is Label and n.text.begins_with("Destruyeron")), "sin decir que lo destruyeron")
	_juego.free()


func prueba_el_ritmo_se_cambia_en_plena_partida() -> void:
	_abrir()
	var antes: int = _juego.simulacion.tick
	await _avanzar(2.0)
	var normal: int = _juego.simulacion.tick - antes
	await _tecla(KEY_SLASH)
	await _tecla(KEY_SLASH)
	verificar_igual(Ritmo.valor, 0.5, "con - va más lento")
	antes = _juego.simulacion.tick
	await _avanzar(2.0)
	verificar(absi((_juego.simulacion.tick - antes) * 2 - normal) <= 3, "a la mitad: %d contra %d" % [_juego.simulacion.tick - antes, normal])
	for i in 5:
		_juego._panel_economia.ritmo.emit(1)
	verificar_igual(Ritmo.valor, 1.5, "con + hasta el tope")
	Ritmo.poner(1)
	verificar_igual(Ritmo.valor, 0.75, "de fábrica va a tres cuartos")
	Ritmo.valor = 1.0
	_juego.free()
