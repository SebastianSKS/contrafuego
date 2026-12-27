extends Caso
## Fortificar casas y subir a sus azoteas.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const INGENIERO := preload("res://datos/unidades/ingeniero.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const VARN := preload("res://datos/mapas/paso_de_varn.tres")


## Una casa de 6 x 8 en una columna donde sí, o no, le toca azotea.
func _campo(plana := true) -> Simulacion:
	var x := 37
	while Casa.techo_plano(Rect2i(x, 16, 6, 8)) != plana:
		x += 1
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append((".".repeat(x) + "BBBBBB").rpad(110, ".") if y >= 16 and y < 24 else ".".repeat(110))
	return Simulacion.new(MapaSim.desde_datos(datos))


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _dentro(sim: Simulacion, bando := 0) -> Unidad:
	var soldado := sim.crear_unidad(FUSILERO, bando, Vector2(sim.casas[0].zona.position) + Vector2(-2.5, 4.5))
	sim.ordenar(Orden.entrar(bando, [soldado.id], sim.casas[0].id))
	_segundos(sim, 4.0)
	verificar_igual(soldado.dentro, sim.casas[0].id, "entró")
	return soldado


func prueba_el_ingeniero_la_fortifica_y_se_paga_al_empezar() -> void:
	var sim := _campo()
	var casa := sim.casas[0]
	sim.economia.suministros[0] = 100
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(casa.zona.position) + Vector2(-8.5, 4.5))
	var fusilero := sim.crear_unidad(FUSILERO, 0, Vector2(casa.zona.position) + Vector2(-9.5, 6.5))
	sim.ordenar(Orden.fortificar_casa(0, [ingeniero.id, fusilero.id], casa.id))
	sim.avanzar()
	verificar_igual(sim.economia.suministros[0], 100, "en camino no se paga")
	verificar(fusilero.tarea == null, "un fusilero no sabe hacerlo")
	_segundos(sim, 18.0)
	verificar(casa.fortificada(), "terminó")
	verificar(ingeniero.tarea == null and ingeniero.labora == 0, "y quedó libre")
	verificar_igual(sim.economia.suministros[0], 100 - Casa.COSTO_OBRA, "costó una vez")


func prueba_sin_suministros_no_se_hace() -> void:
	var sim := _campo()
	sim.economia.suministros[0] = Casa.COSTO_OBRA - 1
	var ingeniero := sim.crear_unidad(INGENIERO, 0, Vector2(sim.casas[0].zona.position) + Vector2(-3.5, 4.5))
	sim.ordenar(Orden.fortificar_casa(0, [ingeniero.id], sim.casas[0].id))
	_segundos(sim, 5.0)
	verificar(sim.casas[0].obra == 0.0 and ingeniero.tarea == null, "renuncia")


func prueba_fortificada_protege_mas_y_aguanta_mas() -> void:
	var sim := _campo()
	var casa := sim.casas[0]
	var soldado := _dentro(sim)
	var lejos := casa.centro() + Vector2(-25, 0)
	var pegado := Vector2(casa.zona.position.x - 0.8, casa.centro().y)
	verificar_igual([Guarnicion.proteccion(sim, soldado, lejos), Guarnicion.proteccion(sim, soldado, pegado)], [0.8, 0.0], "sin costales")
	var antes := casa.vida
	sim.combate._sim = sim
	sim.combate._danar(casa, 100.0)
	verificar(absf(antes - casa.vida - 100.0) < 0.01, "daño entero")
	casa.obra = Casa.TICKS_OBRA
	verificar_igual([Guarnicion.proteccion(sim, soldado, lejos), Guarnicion.proteccion(sim, soldado, pegado)], [0.9, 0.5], "con costales")
	antes = casa.vida
	sim.combate._danar(casa, 100.0)
	verificar(absf(antes - casa.vida - 60.0) < 0.01, "le entra menos")
	sim.combate._sim = null


func prueba_desde_la_azotea_alcanza_mas_y_no_se_esconde() -> void:
	var sim := _campo()
	var soldado := _dentro(sim)
	verificar(Combate.escondida(sim, soldado), "en la ventana está oculto")
	sim.ordenar(Orden.azotea(0, [soldado.id], true))
	sim.avanzar()
	verificar(soldado.en_azotea, "subió")
	verificar(absf(soldado.alcance() - FUSILERO.arma.alcance * 1.2) < 0.01, "tira más lejos")
	verificar(not Combate.escondida(sim, soldado), "y todos lo ven")
	verificar_igual(Guarnicion.proteccion(sim, soldado, Vector2(5, 20)), Guarnicion.PROTECCION_AZOTEA, "protegido solo por el pretil")
	var rival := sim.crear_unidad(FUSILERO, 1, soldado.posicion + Vector2(-FUSILERO.arma.alcance * 1.1, 0))
	sim.ordenar(Orden.mantener(1, [rival.id]))
	_segundos(sim, 6.0)
	verificar(rival.vida < FUSILERO.vida or rival.supresion > 0.0 or sim.unidad(rival.id) == null, "le tira a quien no lo alcanza")
	sim.ordenar(Orden.azotea(0, [soldado.id], false))
	sim.avanzar()
	verificar(not soldado.en_azotea and soldado.dentro != 0, "baja y sigue dentro")


func prueba_mover_lo_saca_aunque_este_arriba() -> void:
	var sim := _campo()
	var soldado := _dentro(sim)
	sim.ordenar(Orden.azotea(0, [soldado.id], true))
	sim.avanzar()
	sim.ordenar(Orden.mover(0, [soldado.id], Vector2(10.5, 10.5)))
	_segundos(sim, 14.0)
	verificar(not soldado.en_azotea and soldado.dentro == 0, "salió")
	verificar(soldado.posicion.distance_to(Vector2(10.5, 10.5)) < 1.5, "y llegó")


func prueba_sin_techo_plano_o_danada_no_hay_azotea() -> void:
	var teja := _campo(false)
	var soldado := _dentro(teja)
	teja.ordenar(Orden.azotea(0, [soldado.id], true))
	teja.avanzar()
	verificar(not soldado.en_azotea, "la de teja no tiene")
	var sim := _campo()
	soldado = _dentro(sim)
	sim.ordenar(Orden.azotea(0, [soldado.id], true))
	sim.avanzar()
	sim.casas[0].vida = sim.casas[0].vida_maxima() * 0.5
	sim.avanzar()
	verificar(not soldado.en_azotea and soldado.dentro != 0, "al dañarse, baja a una ventana")


func prueba_se_guarda() -> void:
	var sim := _campo()
	var soldado := _dentro(sim)
	sim.ordenar(Orden.azotea(0, [soldado.id], true))
	sim.casas[0].obra = 70.0
	sim.avanzar()
	var filas := DatosMapa.new()
	for y in 40:
		filas.filas.append((".".repeat(sim.casas[0].zona.position.x) + "BBBBBB").rpad(110, ".") if y >= 16 and y < 24 else ".".repeat(110))
	var otra := EstadoPartida.restaurar(EstadoPartida.guardar(sim), MapaSim.desde_datos(filas))
	verificar_igual(otra.huella(), sim.huella(), "igual")
	verificar(otra.unidad(soldado.id).en_azotea and otra.casas[0].obra == 70.0, "arriba y con su obra a medias")


func prueba_la_computadora_fortifica_y_sube() -> void:
	var sim := _campo()
	var casa := sim.casas[0]
	sim.crear_edificio(PUESTO, 0, Vector2i(3, 3))
	sim.crear_edificio(PUESTO, 1, Vector2i(98, 30))
	sim.economia.suministros[1] = 300
	var soldado := _dentro(sim, 1)
	var ingeniero := sim.crear_unidad(INGENIERO, 1, casa.centro() + Vector2(9, 0))
	var jefe := Comandante.new(1, sim.mapa, 3)
	var tropas: Array[Unidad] = [soldado, ingeniero]
	jefe._usar_azoteas(sim, tropas)
	jefe._fortificar(sim, sim.nucleo(1), sim.nucleo(0), tropas)
	_segundos(sim, 16.0)
	verificar(soldado.en_azotea, "vigila desde arriba")
	verificar(casa.fortificada(), "y llena de costales su casa")
	soldado.supresion = 0.9
	jefe._usar_azoteas(sim, tropas)
	sim.avanzar()
	verificar(not soldado.en_azotea, "clavado por el fuego, baja")


func prueba_en_el_mapa_hay_de_las_dos() -> void:
	var casas := MapaSim.desde_datos(VARN).casas
	var planas := casas.filter(func(z: Rect2i) -> bool: return Casa.techo_plano(z)).size()
	verificar(planas > 0 and planas < casas.size(), "%d de %d con azotea" % [planas, casas.size()])


func prueba_se_ve_y_se_ordena_con_el_raton() -> void:
	arbol.root.size = Vector2i(1600, 900)
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	juego.comandante = null
	juego.set_process(false)
	var sim: Simulacion = juego.simulacion
	var control: ControlOrdenes = juego.get_node("Interfaz/Control")
	var i := sim.casas.find_custom(func(c: Casa) -> bool: return c.con_azotea())
	var casa := sim.casas[i]
	var soldado: Unidad = sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)[0]
	sim.guarnicion._meter(soldado, casa, [])
	juego.seleccion.elegir([soldado.id])
	juego._camara.ir_a(casa.centro())
	juego._process(0.05)
	var en: Vector2 = juego._camara.unproject_position(Vector3(casa.centro().x, 1.5, casa.centro().y))
	control._raton = en
	juego._process(0.05)
	verificar_igual(control.que_hara_en_casa(), "Subir a la azotea", "lo dice el letrero")
	control._ordenar_en(en, Orden.Tipo.MOVER, false)
	sim.avanzar()
	verificar(soldado.en_azotea, "clic derecho en su casa: sube")
	verificar(VistaUnidades.pies_de(sim, soldado, 1.0).y > 3.0, "y se dibuja arriba")
	casa.obra = Casa.TICKS_OBRA
	juego._process(0.05)
	verificar(juego._vista_mapa.casas.refuerzo_de(i) != null, "los costales se ven")
	control._ordenar_en(en, Orden.Tipo.MOVER, false)
	sim.avanzar()
	verificar(not soldado.en_azotea, "otro clic: baja")
	var ingeniero := sim.crear_unidad(INGENIERO, 0, casa.fachada(Vector2.ZERO) + Vector2(-2, -2))
	juego.seleccion.elegir([ingeniero.id])
	casa.obra = 0.0
	control.pedir_casa()
	verificar_igual(control.modo(), ControlOrdenes.TECLA_CASA, "espera la casa")
	control._fortificar_casa_en(en, false)
	sim.avanzar()
	verificar(ingeniero.tarea != null and ingeniero.tarea.tipo == Orden.Tipo.FORTIFICAR_CASA, "y el ingeniero va")
	juego.free()
