extends Caso
## Lo que se ve y se toca de la radio: el panel de llamadas, el de comandantes, las señales del
## mapa, los nombres de los pelotones y lo que se gritan los soldados. Lo que deciden los
## comandantes está en prueba_mando.gd.

const DT := 1.0 / 60.0
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const CUARTEL := preload("res://datos/edificios/cuartel.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")

var _juego: Node3D
var _camara: CamaraRts
var _avisos: PackedStringArray = []


func _abrir() -> void:
	arbol.root.size = Vector2i(1600, 900)
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	Ritmo.valor = 1.0
	_juego.simulacion.economia.convoyes.activos = false
	_juego.comandante = null
	_camara = _juego.get_node("Camara")
	_camara.bordes_activos = false
	_juego.set_process(false)
	_camara.set_process(false)
	_avisos.clear()
	_juego._control.aviso.connect(func(texto: String) -> void: _avisos.append(texto))
	_avanzar(0.1)


func _avanzar(segundos: float) -> void:
	for i in ceili(segundos / DT):
		_camara._process(DT)
		_juego._process(DT)


func _tecla(tecla: Key) -> void:
	for pulsada: bool in [true, false]:
		var evento := InputEventKey.new()
		evento.physical_keycode = tecla
		evento.pressed = pulsada
		arbol.root.push_input(evento)


func _suyos() -> Array:
	return _juego.simulacion.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)


## Una llamada del primer pelotón propio, en el lugar donde está.
func _llamar(tipo: Peticion.Tipo, estado: Peticion.Estado, motivo := &"", rama := -1) -> Peticion:
	var sim: Simulacion = _juego.simulacion
	var llama: Unidad = _suyos()[0]
	var nueva := Peticion.new()
	nueva.id = sim.nuevo_id()
	nueva.tipo = tipo
	nueva.estado = estado
	nueva.motivo = motivo
	nueva.rama = rama
	nueva.lugar = llama.posicion
	nueva.quien = llama.id
	nueva.escuadra = llama.escuadra
	nueva.desde = sim.tick
	nueva.vigente = sim.tick + 100000
	sim.mando.peticiones.append(nueva)
	return nueva


func _cuartel() -> Edificio:
	var sim: Simulacion = _juego.simulacion
	for y in range(4, sim.mapa.alto - 12, 3):
		for x in range(4, sim.mapa.ancho - 12, 3):
			var nuevo := sim.crear_edificio(CUARTEL, 0, Vector2i(x, y))
			if nuevo:
				return nuevo
	return null


func _leer() -> PackedStringArray:
	_juego._radio.actualizar(_juego.simulacion, 0)
	return _juego._radio.textos()


func prueba_se_lee_quien_llama_donde_que_pasa_y_que_le_contestan() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	verificar(_juego._radio.visible, "el jugador tiene radio")
	verificar_igual(_leer().size(), 0, "sin llamadas no hay renglones")
	var cual := _llamar(Peticion.Tipo.BLINDADO, Peticion.Estado.ABIERTA)
	var dice := _leer()[0]
	verificar(dice.begins_with("%s · Tu base" % LITORAL.indicativos[0]), "dice quién y dónde: %s" % dice)
	verificar(dice.contains("Blindado encima"), "qué le pasa: %s" % dice)
	verificar(dice.contains("falta un comandante de infantería") or dice.contains("falta un comandante de blindados"), "y a quién le falta poner: %s" % dice)
	sim.economia.suministros[0] = 1000
	var cuartel := _cuartel()
	sim.mando.designar(sim, cuartel, 0)
	cual.estado = Peticion.Estado.PROPUESTA
	cual.rama = DatosOficial.Rama.INFANTERIA
	for par: Array in [[&"mandar", "¿Les mando a la reserva?"], [&"medico", "¿Mando a un médico"], [&"avion", "Cuesta %d" % Aviacion.CATALOGO[0].costo],
			[&"retirada", "¿Que se replieguen?"]]:
		cual.motivo = par[0]
		dice = _leer()[0]
		verificar(dice.contains("Saldaña: ") and dice.contains(par[1]), "pregunta %s: %s" % [par[0], dice])
	verificar(_juego._radio._filas[0]._botones.visible, "con botones para contestarle")
	# Todo lo que puede decir un comandante tiene sus palabras.
	for motivo: StringName in Radio.MOTIVOS:
		for estado: Peticion.Estado in [Peticion.Estado.EN_CAMINO, Peticion.Estado.NEGADA, Peticion.Estado.CUMPLIDA]:
			cual.estado = estado
			cual.motivo = motivo
			dice = _leer()[0]
			verificar(not dice.contains("%") and dice.count(": ") <= 1 and dice.ends_with("."), "se lee bien: %s" % dice)
			verificar(not _juego._radio._filas[0]._botones.visible, "ya no pregunta")
	for tipo: Peticion.Tipo in Peticion.Tipo.values():
		cual.tipo = tipo
		cual.estado = Peticion.Estado.ABIERTA
		dice = _leer()[0]
		verificar(dice.split(" | ")[1].length() > 10, "cada llamada dice algo: %s" % dice)
	_juego.free()


func prueba_primero_lo_que_espera_respuesta_y_no_mas_de_cuatro() -> void:
	_abrir()
	for i in 6:
		_llamar(Peticion.Tipo.REFUERZO, Peticion.Estado.ABIERTA)
	var urge := _llamar(Peticion.Tipo.MEDICO, Peticion.Estado.PROPUESTA, &"medico")
	verificar_igual(_leer().size(), PanelRadio.CUANTAS, "no tapa el mapa")
	verificar_igual(_juego._radio._filas[0].cual, urge.id, "lo que pregunta va arriba")
	verificar_igual(_juego._radio._mas.text, "Y 3 llamadas más.", "y cuenta las que faltan")
	_juego.free()


func prueba_se_contesta_con_teclas_aun_en_pausa() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	sim.economia.suministros[0] = 1000
	sim.mando.designar(sim, _cuartel(), 0)
	var cual := _llamar(Peticion.Tipo.REFUERZO, Peticion.Estado.PROPUESTA, &"mandar", DatosOficial.Rama.INFANTERIA)
	_tecla(KEY_SPACE)
	_avanzar(0.05)
	var tick := sim.tick
	_leer()
	_juego._radio._movidas = -PanelRadio.QUIETO
	_tecla(KEY_ENTER)
	verificar_igual(sim._ordenes.map(func(o: Orden) -> int: return o.tipo), [Orden.Tipo.CONTESTAR], "la respuesta queda pedida")
	verificar(_leer()[0].contains("Enterado."), "y se nota aunque el juego esté detenido")
	verificar(not _juego._radio._filas[0]._botones.visible, "sin poder contestar dos veces")
	_tecla(KEY_ENTER)
	verificar_igual(sim._ordenes.size(), 1, "ni con la tecla")
	verificar_igual(sim.tick, tick, "sigue en pausa")
	_tecla(KEY_SPACE)
	_avanzar(0.1)
	verificar(cual.autorizada, "al seguir, el comandante recibe el sí")
	var otra := _llamar(Peticion.Tipo.REFUERZO, Peticion.Estado.PROPUESTA, &"mandar", DatosOficial.Rama.INFANTERIA)
	_leer()
	_juego._radio._movidas = -PanelRadio.QUIETO
	_tecla(KEY_DELETE)
	sim.avanzar()
	verificar(otra.estado == Peticion.Estado.NEGADA and otra.motivo == &"no_autorizado", "y con la otra, el no")
	_juego.free()


func prueba_un_clic_que_llega_justo_al_moverse_los_renglones_no_cuenta() -> void:
	_abrir()
	var contestadas: PackedInt32Array = []
	_juego._radio.contestar.connect(func(id: int, _si: bool) -> void: contestadas.append(id))
	var cual := _llamar(Peticion.Tipo.REFUERZO, Peticion.Estado.PROPUESTA, &"mandar")
	_leer()
	_juego._radio._al_contestar(cual.id, true)
	verificar_igual(contestadas.size(), 0, "se acaba de mover")
	_juego._radio._movidas -= PanelRadio.QUIETO
	_juego._radio._al_contestar(cual.id, true)
	verificar_igual(contestadas, PackedInt32Array([cual.id]), "un momento después, sí")
	_juego.free()


func prueba_en_el_cuartel_se_designa_se_le_da_permiso_y_se_releva() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var control: ControlOrdenes = _juego._control
	_juego._radio.abrir.emit(DatosOficial.Rama.INFANTERIA)
	verificar(_avisos[-1].contains("un Cuartel"), "sin cuartel dice qué construir: %s" % _avisos[-1])
	var cuartel := _cuartel()
	_juego.seleccion.elegir_edificio(cuartel.id)
	_avanzar(0.05)
	var panel: PanelMando = _juego._panel_edificio.mando
	verificar(panel.visible and panel._candidatos.is_empty() and _juego._panel_edificio._oferta.visible, "al elegirlo, un renglón dice que falta quien mande")
	_juego.seleccion.elegir([])
	_avanzar(0.05)
	_juego._radio.abrir.emit(DatosOficial.Rama.INFANTERIA)
	_avanzar(0.05)
	verificar_igual(_juego.seleccion.edificio, cuartel.id, "la radio lleva al cuartel")
	verificar_igual(panel._candidatos.map(func(c: Button) -> String: return c.tooltip_text.get_slice(".\u0020", 1)),
		["Irene Saldaña", "Julián Robles", "Marcos Ibarra"], "y abre a los tres de infantería")
	verificar(not _juego._panel_edificio._oferta.visible, "en lugar de los reclutas, para no crecer")
	sim.economia.suministros[0] = 10
	_avanzar(0.05)
	verificar(panel._candidatos[0].modulate != Color.WHITE, "se ve que no alcanza")
	control.designar(panel._cuales[0])
	_avanzar(0.1)
	verificar(sim.mando.oficial(0, DatosOficial.Rama.INFANTERIA) == null, "y no se designa")
	sim.economia.suministros[0] = 500
	control.designar(panel._cuales[1])
	_avanzar(0.1)
	var suyo := sim.mando.oficial(0, DatosOficial.Rama.INFANTERIA)
	verificar_igual(suyo.datos, LITORAL.oficiales[1], "manda quien se eligió")
	verificar_igual(sim.economia.suministros[0], 500 - suyo.datos.costo, "y se paga")
	verificar(panel._candidatos.is_empty() and panel._permisos[Oficial.Permiso.RESERVA].button_pressed, "empieza moviendo solo a la reserva")
	verificar_igual(_juego._radio._casillas[0].nombre, "Robles", "y sale en la radio")
	control.permitir(Oficial.Permiso.TODO)
	_avanzar(0.1)
	verificar(suyo.permiso == Oficial.Permiso.TODO and panel._permisos[Oficial.Permiso.TODO].button_pressed, "se le da permiso de todo")
	control.relevar()
	_avanzar(0.1)
	verificar(sim.mando.oficial(0, DatosOficial.Rama.INFANTERIA) == null and panel._permisos.is_empty(), "y se le quita el mando")
	_juego.free()


func prueba_la_reserva_se_pone_y_se_quita_con_su_tecla() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var ids: PackedInt32Array = []
	for unidad in _suyos():
		ids.append(unidad.id)
	var en_reserva := func() -> bool: return Array(ids).all(func(id: int) -> bool: return sim.unidad(id).de_reserva)
	verificar(en_reserva.call(), "empiezan en la reserva")
	_juego._control.elegir(ids)
	sim.ordenar(Orden.mover(0, ids, sim.unidad(ids[0]).posicion + Vector2(4, 0)))
	_avanzar(0.1)
	verificar(not en_reserva.call(), "una orden tuya los saca")
	_tecla(KEY_INSERT)
	_avanzar(0.1)
	verificar(en_reserva.call(), "con la tecla vuelven")
	_tecla(KEY_INSERT)
	_avanzar(0.1)
	verificar(not en_reserva.call(), "y con otra vez, salen")
	_juego.free()


func prueba_cada_peloton_tiene_su_nombre_y_no_lo_pierde_al_guardar() -> void:
	verificar_igual([LITORAL.indicativo(0), LITORAL.indicativo(1), LITORAL.indicativo(LITORAL.indicativos.size())],
		["Faro", "Marea", "Faro 2"], "al acabarse la lista vuelve a empezar")
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var mapa: MapaSim = _juego.mapa
	var primero: int = _suyos()[0].escuadra
	verificar_igual(Radio.peloton(sim, primero), "Faro", "el primero en salir")
	var ids: PackedInt32Array = []
	for i in 3:
		ids.append(sim.crear_unidad(FUSILERO, 0, Vector2(mapa.inicio_jugador) + Vector2(i, 6)).id)
	sim.agrupar(ids)
	var segundo := sim.unidad(ids[0]).escuadra
	verificar_igual(Radio.peloton(sim, segundo), "Marea", "el que sigue")
	for id in ids:
		sim.unidad(id).vida = 0.0
	sim.avanzar()
	var otros: PackedInt32Array = [sim.crear_unidad(FUSILERO, 0, Vector2(mapa.inicio_jugador) + Vector2(0, 9)).id,
		sim.crear_unidad(FUSILERO, 0, Vector2(mapa.inicio_jugador) + Vector2(2, 9)).id]
	sim.agrupar(otros)
	var tercero := sim.unidad(otros[0]).escuadra
	verificar_igual(Radio.peloton(sim, tercero), "Ancla", "el nombre de los muertos no se reparte")
	var datos := EstadoPartida.guardar(sim)
	var copia := EstadoPartida.restaurar(datos, MapaSim.desde_datos(_juego.datos_mapa))
	verificar_igual([Radio.peloton(copia, primero), Radio.peloton(copia, tercero)], ["Faro", "Ancla"], "guardada y cargada, iguales")
	datos.erase("turnos")
	copia = EstadoPartida.restaurar(datos, MapaSim.desde_datos(_juego.datos_mapa))
	verificar(Radio.peloton(copia, primero) != "" and Radio.peloton(copia, primero) != Radio.peloton(copia, tercero), "las viejas reciben nombres al cargarse")
	_juego.free()


func prueba_se_dice_el_lugar_por_su_nombre_y_su_rumbo() -> void:
	Radio.lugares = {"El molino": Vector2(100, 100), "La presa": Vector2(300, 100)}
	verificar_igual(Radio.donde(Vector2(105, 110)), "El molino", "cerca, solo el nombre")
	verificar_igual(Radio.donde(Vector2(100, 60)), "El molino, al norte", "arriba del mapa es el norte")
	verificar_igual(Radio.donde(Vector2(250, 100)), "La presa, al oeste", "el más próximo")
	verificar_igual(Radio.donde(Vector2(130, 130)), "El molino, al sureste", "en diagonal")


func prueba_los_gritos_se_leen_y_otro_responde() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var letreros: LetrerosMapa = _juego._letreros
	var suyos := _suyos()
	_camara.ir_a(suyos[0].posicion)
	_avanzar(1.5)
	letreros._globos.clear()
	letreros._hablo_en.clear()
	letreros._ultima = -INF
	letreros._conversar({clase = Voces.CONTACTO, id = suyos[0].id, bando = 0, lugar = suyos[0].posicion + Vector2(30, 0),
		hacia = Vector2.RIGHT, cuantos = 4, blindado = false, contesta = suyos[1].id})
	verificar_igual(letreros._globos.size(), 1, "uno lo grita")
	verificar(letreros._globos[0].texto.contains("este"), "por dónde vienen: %s" % letreros._globos[0].texto)
	_avanzar(LetrerosMapa.CONTESTA + 0.2)
	verificar(letreros._globos.any(func(g: Dictionary) -> bool: return g.id == suyos[1].id), "y su compañero le responde")
	_juego.free()


func prueba_las_senales_no_se_enciman_ni_se_van_bajo_los_paneles() -> void:
	_abrir()
	for i in 3:
		_llamar(Peticion.Tipo.REFUERZO, Peticion.Estado.ABIERTA)
	var senales: SenalesRadio = _juego._senales_radio
	verificar_igual(SenalesRadio.abiertas(_juego.simulacion).size(), 3, "una por llamada abierta")
	verificar(senales.visible, "se ven")
	await arbol.process_frame
	await arbol.process_frame
	verificar_igual(senales._puestas.size(), 3, "tres señales")
	for i in 3:
		for j in i:
			verificar(not senales._puestas[i].intersects(senales._puestas[j]), "sin encimarse")
	_juego.free()
