extends Caso
## Ver las casas por dentro. Solo es vista: la simulación no se entera.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")

var _juego: Node3D
var _sim: Simulacion
var _casas: VistaCasas


func _abrir() -> void:
	arbol.root.size = Vector2i(1600, 900)
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	_juego.comandante = null
	_juego.set_process(false)
	_sim = _juego.simulacion
	_casas = _juego._vista_mapa.casas
	_juego.get_node("Interfaz/Control")._raton = Vector2(1, 1)


func _meter(bando: int, casa: Casa) -> Unidad:
	var unidad := _sim.crear_unidad(FUSILERO, bando, casa.fachada(Vector2.ZERO) - Vector2(2, 2))
	_sim.guarnicion._meter(unidad, casa, Guarnicion.ocupantes(_sim, casa))
	return unidad


func prueba_se_abre_con_elegidos_dentro_y_se_cierra_igual() -> void:
	_abrir()
	var casa := _sim.casas[0]
	var soldado := _meter(0, casa)
	_juego._process(0.05)
	verificar(not VistaCasas.esta_abierta(casa.id), "sin elegirlo sigue cerrada")
	_juego.seleccion.elegir([soldado.id])
	_juego._process(0.05)
	verificar(VistaCasas.esta_abierta(casa.id), "se abre")
	verificar(_casas._abiertas[0].get_child_count() > 3, "tiene muros, piso y muebles")
	verificar(Rect2(casa.zona).has_point(Vector2(VistaUnidades.pies_de(_sim, soldado, 1.0).x, VistaUnidades.pies_de(_sim, soldado, 1.0).z)),
		"el soldado se dibuja adentro")
	_juego.seleccion.elegir([])
	_juego._process(0.05)
	verificar(not VistaCasas.esta_abierta(casa.id), "se cierra")
	_juego.free()


func prueba_al_cerrarla_cada_pieza_tiene_su_lugar() -> void:
	_abrir()
	# Sin ventana no se puede leer dónde quedó cada copia: se revisa que salgan las mismas.
	for i in _sim.casas.size():
		var piezas := PiezasMapa.new()
		_casas._levantar(piezas, _sim.casas[i].zona, _casas._marcas_de[i], false)
		var cuentas := piezas.cuentas()
		verificar_igual(cuentas.size(), _casas._lugares[i].size(), "casa %d: las mismas piezas" % i)
		for pieza: String in _casas._lugares[i]:
			verificar_igual(cuentas.get(pieza, 0), _casas._lugares[i][pieza][1], "casa %d: %s" % [i, pieza])
	_juego.free()


func prueba_no_delata_al_enemigo_escondido() -> void:
	_abrir()
	var casa: Casa = _sim.casas[_sim.casas.size() - 1]
	var rival := _meter(1, casa)
	_juego._camara.ir_a(casa.centro())
	_juego._process(0.05)
	var control: ControlOrdenes = _juego.get_node("Interfaz/Control")
	control._raton = _juego._camara.unproject_position(Vector3(casa.centro().x, 1.0, casa.centro().y))
	_juego._process(0.05)
	verificar(not VistaCasas.esta_abierta(casa.id), "escondido: apuntarle no la abre")
	rival.visto_hasta = _sim.tick + 100
	_juego._process(0.05)
	verificar(VistaCasas.esta_abierta(casa.id), "a la vista: con el cursor se ve adentro")
	_juego.free()


func prueba_con_gente_en_la_azotea_no_se_abre() -> void:
	_abrir()
	var casa: Casa = _sim.casas.filter(func(c: Casa) -> bool: return c.con_azotea())[0]
	var abajo := _meter(0, casa)
	var arriba := _meter(0, casa)
	arriba.en_azotea = true
	_juego.seleccion.elegir([abajo.id, arriba.id])
	_juego._process(0.05)
	verificar(not VistaCasas.esta_abierta(casa.id), "los de arriba no quedan flotando")
	_juego.free()


func prueba_si_se_dana_o_cae_estando_abierta() -> void:
	_abrir()
	var casa := _sim.casas[1]
	var soldado := _meter(0, casa)
	_juego.seleccion.elegir([soldado.id])
	_juego._process(0.05)
	casa.vida = casa.vida_maxima() * 0.4
	_juego._process(0.05)
	_juego._process(0.05)
	verificar(VistaCasas.esta_abierta(casa.id) and not _casas.nodo_de(1).visible, "dañada, sigue abierta")
	casa.vida = 0.0
	_juego._process(0.05)
	verificar(not VistaCasas.esta_abierta(casa.id) and _casas.nodo_de(1).visible, "caída, se ve el escombro")
	_juego.free()


func prueba_ningun_mueble_tapa_una_ventana() -> void:
	_abrir()
	var malas := 0
	for casa in _sim.casas:
		var piezas := PiezasMapa.new()
		_casas._interior(piezas, casa, false)
		for pieza in piezas.cuentas():
			if not pieza.begins_with("mueble_") and not pieza.begins_with("bodega_"):
				continue
			for copia: Array in piezas.copias_de(pieza):
				var centro := Vector2(copia[0].origin.x, copia[0].origin.z)
				malas += int(not Rect2(casa.zona).grow(-0.5).has_point(centro))
	verificar_igual(malas, 0, "todos quedan dentro")
	_juego.free()
