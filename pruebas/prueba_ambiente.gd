extends Caso
## El tono: clima, sangre, cuerpos, hoyos viejos, rescoldos y la lista de los que no volvieron.
## Todo menos la lista es dibujo: la partida no se entera.

const PASO := preload("res://datos/mapas/paso_de_varn.tres")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const TRANSPORTE := preload("res://datos/unidades/transporte.tres")
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const Final := preload("res://interfaz/pantalla_final.gd")


func _de_carpeta(carpeta: String) -> Array:
	return Array(ResourceLoader.list_directory(carpeta)).filter(func(a: String) -> bool: return a.ends_with(".tres")) \
		.map(func(a: String) -> Resource: return load(carpeta + a))


func _llano() -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(60))
	return Simulacion.new(MapaSim.desde_datos(datos), 1)


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func prueba_cada_lugar_tiene_su_clima() -> void:
	var climas := _de_carpeta("res://datos/climas/")
	verificar(climas.size() >= 5, "hay varios climas: %d" % climas.size())
	for clima: DatosClima in climas:
		verificar(clima.nombre != "", "todos tienen nombre")
		verificar(clima.saturacion <= 0.85, "%s: nada de colores vivos (%.2f)" % [clima.nombre, clima.saturacion])
		verificar(clima.exposicion > 0.5 and clima.exposicion < 1.6, "%s: ni a oscuras ni quemado" % clima.nombre)
		verificar(clima.gotas + clima.copos + clima.pavesas <= 2500, "%s: lo que cae no ahoga al equipo" % clima.nombre)
		verificar(clima.copos == 0 or clima.gotas == 0, "%s: o llueve o nieva" % clima.nombre)
	for ciudad: DatosMapa in _de_carpeta("res://datos/mapas/"):
		var suyo := Ambiente.clima_de(ciudad)
		verificar(suyo in climas, "%s usa un clima de la carpeta" % ciudad.nombre)
		verificar_igual(suyo.copos > 0, ciudad.nieve, "%s: nieva si está nevado" % ciudad.nombre)


func prueba_un_mapa_generado_conserva_su_clima_al_guardarse() -> void:
	var vistos := {}
	for numero in range(1, 13):
		vistos[GeneradorMapas.clima_de(numero)] = true
	verificar(vistos.size() >= 3, "los mapas nuevos no salen todos con el mismo cielo: %d" % vistos.size())
	var generado := GeneradorMapas.crear(7)
	verificar(generado.clima == GeneradorMapas.clima_de(7) and generado.clima != null, "trae el suyo")
	var vuelto := EstadoPartida.restaurar_mapa(EstadoPartida.guardar_mapa(generado))
	verificar(vuelto != null and vuelto.clima == generado.clima, "y al abrir la partida sigue igual")


func prueba_la_sangre_tiene_tope_y_se_puede_quitar() -> void:
	var mapa := MapaSim.desde_datos(PASO)
	var manchas := Manchas.new()
	var aqui := Vector2(mapa.inicio_jugador)
	manchas.charco(mapa, aqui, 1.0, 5.0)
	manchas.salpicar(mapa, aqui, Vector2.RIGHT)
	verificar_igual(manchas.cuantas(), 2, "un charco y una salpicadura")
	for i in Manchas.MAXIMO * 2:
		manchas.salpicar(mapa, aqui, Vector2.RIGHT)
	verificar_igual(manchas.cuantas(), Manchas.PARA_TIROS + 1, "los tiros no borran los charcos")
	for i in Manchas.MAXIMO * 2:
		manchas.charco(mapa, aqui, 1.0, 5.0)
	verificar_igual(manchas.cuantas(), Manchas.MAXIMO, "y todo tiene tope")
	manchas.arrastrar(mapa, 5, aqui)
	manchas.salpicar(mapa, Vector2(-5, -5), Vector2.RIGHT)
	manchas.actualizar(0.1)
	verificar(manchas.visible, "se ve")
	Manchas.se_ven = false
	manchas.actualizar(0.1)
	verificar(not manchas.visible, "con la opción apagada, no")
	Manchas.se_ven = true
	manchas.free()


func _caer(caidos: Caidos, mapa: MapaSim, cuantos: int) -> void:
	var modelos: Array[ModeloSoldado] = []
	for i in cuantos:
		var modelo: ModeloSoldado = FUSILERO.modelo.instantiate()
		caidos.add_child(modelo)
		modelo.pintar(LITORAL.color)
		modelo.position = Vector3(mapa.inicio_jugador.x, 0.0, mapa.inicio_jugador.y)
		modelos.append(modelo)
	for i in cuantos:
		caidos.recibir(modelos[i], mapa, Vector2(1.5, 0.0) if i % 2 else Vector2.ZERO)
		# Sin pantalla no se puede calcar la postura: se pone una figura cualquiera.
		ModeloSoldado._quietas[[modelos[i]._malla.mesh, modelos[i]._caida]] = ArrayMesh.new()
		modelos[i].quedo_quieto.emit()
	ModeloSoldado._quietas.clear()


func prueba_los_cuerpos_se_quedan_y_tienen_tope() -> void:
	var mapa := MapaSim.desde_datos(PASO)
	var caidos := Caidos.new()
	caidos.manchas = Manchas.new()
	caidos.add_child(caidos.manchas)
	arbol.root.add_child(caidos)
	_caer(caidos, mapa, 6)
	verificar_igual(caidos.cuantos(), 6, "cada uno deja su cuerpo")
	verificar(caidos.manchas.cuantas() >= 6, "y su charco: %d" % caidos.manchas.cuantas())
	_caer(caidos, mapa, Caidos.TOPE)
	verificar_igual(caidos.cuantos(), Caidos.TOPE, "al llenarse se van los más viejos")
	caidos.free()


func prueba_los_hoyos_viejos_no_se_borran() -> void:
	for ciudad: DatosMapa in [PASO, load("res://datos/mapas/villa_salitre.tres")]:
		var mapa := MapaSim.desde_datos(ciudad)
		var unos := Crateres.new()
		var otros := Crateres.new()
		unos.sembrar(mapa)
		otros.sembrar(mapa)
		verificar(unos.viejos() > 15, "%s ya venía bombardeada: %d" % [ciudad.nombre, unos.viejos()])
		verificar_igual(otros.viejos(), unos.viejos(), "siempre los mismos")
		var primero := unos.multimesh.get_instance_transform(0)
		verificar(otros.multimesh.get_instance_transform(0).is_equal_approx(primero), "en el mismo lugar")
		for i in unos.viejos():
			var lugar := unos.multimesh.get_instance_transform(i).origin
			var tipo := mapa.tipo(Vector2i(floori(lugar.x), floori(lugar.z)))
			if not tipo in [MapaSim.Celda.SUELO, MapaSim.Celda.CAMINO, MapaSim.Celda.ASFALTO, MapaSim.Celda.PATIO]:
				verificar(false, "un hoyo cayó en %s" % MapaSim.Celda.find_key(tipo))
				break
		verificar_igual(unos.cuantos(), 0, "de esta partida, ninguno")
		for i in Crateres.MAXIMO + 40:
			unos.marcar(mapa, Vector2(mapa.inicio_jugador), 1.0)
		verificar_igual(unos.cuantos(), Crateres.MAXIMO, "los nuevos sí se van borrando")
		verificar(unos.multimesh.get_instance_transform(0).is_equal_approx(primero), "los viejos se quedan")
		unos.free()
		otros.free()


func prueba_los_rescoldos_se_apagan_si_ahi_ya_no_hay_nada() -> void:
	var mapa := MapaSim.desde_datos(PASO)
	var rescoldos := Rescoldos.new()
	rescoldos.particulas = Particulas.new()
	rescoldos.add_child(rescoldos.particulas)
	rescoldos.preparar(mapa, PASO)
	verificar(rescoldos.fuegos.size() >= 2, "algo sigue ardiendo: %d" % rescoldos.fuegos.size())
	var fuego := rescoldos.fuegos[0]
	for otro in rescoldos.fuegos.slice(1):
		verificar(otro.lugar.distance_to(fuego.lugar) >= Rescoldos.SEPARACION, "separados entre sí")
	var lejos := Rect2(-500, -500, 10, 10)
	rescoldos.actualizar(lejos, 1.0)
	verificar_igual(rescoldos.particulas.bocanadas, 0, "lo que no se ve no cuesta")
	var cerca := Rect2(fuego.lugar - Vector2(5, 5), Vector2(10, 10))
	rescoldos.actualizar(cerca, 1.0)
	verificar(rescoldos.particulas.bocanadas > 10, "al llegar, la columna ya está formada: %d" % rescoldos.particulas.bocanadas)
	mapa.cambiar(fuego.celda, MapaSim.Celda.ESCOMBRO)
	var antes := rescoldos.particulas.bocanadas
	rescoldos.actualizar(cerca, 1.0)
	verificar_igual(rescoldos.particulas.bocanadas, antes, "derribado el tronco, se apaga")
	rescoldos.free()


func prueba_la_lista_dice_quien_y_como() -> void:
	var sim := _llano()
	var desangrado := sim.crear_unidad(FUSILERO, 0, Vector2(10, 10))
	var reventado := sim.crear_unidad(FUSILERO, 0, Vector2(20, 10))
	var salvado := sim.crear_unidad(FUSILERO, 0, Vector2(30, 10))
	var adentro := sim.crear_unidad(FUSILERO, 0, Vector2(40.5, 14))
	var carro := sim.crear_unidad(TRANSPORTE, 0, Vector2(44, 14))
	var ajeno := sim.crear_unidad(FUSILERO, 1, Vector2(55, 35))
	verificar_igual(sim.informe.caidos, [[], []] as Array[Array], "empieza vacía")
	verificar_igual(Final.cuantos_murieron(sim.informe), "Nadie murió hoy.", "y así se dice")
	var orden := Orden.new()
	orden.tipo = Orden.Tipo.SUBIR
	orden.unidades = [adentro.id]
	orden.objetivo = carro.id
	sim.ordenar(orden)
	_segundos(sim, 6.0)
	verificar(adentro.transporte == carro.id, "uno va a bordo")
	var nombres := [Escalafon.tratamiento(desangrado), Escalafon.tratamiento(reventado), Escalafon.tratamiento(adentro)]
	desangrado.vida = 0.0
	reventado.vida = 0.0
	reventado.sin_remedio = true
	carro.vida = 0.0
	ajeno.vida = 0.0
	ajeno.sin_remedio = true
	_segundos(sim, 1.0)
	var mios: Array = sim.informe.caidos[0]
	verificar_igual(mios.map(func(c: Dictionary) -> String: return c.como), ["estallido", "a bordo"], "los que mueren en el acto")
	verificar_igual(mios[0].quien, nombres[1], "con su nombre")
	verificar_igual(mios[1].quien, nombres[2], "también quien iba adentro")
	_segundos(sim, Sanidad.TICKS_DE_VIDA / float(Simulacion.TICKS_POR_SEGUNDO) + 1.0)
	verificar_igual(mios.size(), 3, "a quien nadie atendió, también")
	verificar_igual([mios[2].quien, mios[2].como], [nombres[0], "sangre"], "se desangró")
	verificar(sim.unidad(salvado.id) != null, "quien sigue en pie no sale")
	verificar_igual(sim.informe.caidos[1].size(), 1, "la del otro bando va aparte")
	verificar_igual(Final.cuantos_murieron(sim.informe), "Murieron 3 de los tuyos. De ellos, 1.", "y al final se cuenta")
	for caido: Dictionary in mios:
		verificar(Final.como_murio(caido) in Final.FINALES[caido.como], "se dice cómo murió")
		verificar_igual(Final.como_murio(caido), Final.como_murio(caido), "y siempre igual")
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), MapaSim.desde_datos(_mapa_llano()))
	verificar_igual(copia.informe.caidos, sim.informe.caidos, "se guarda con la partida")
	verificar_igual(copia.huella(), sim.huella(), "y cuenta en la huella")


func _mapa_llano() -> DatosMapa:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(60))
	return datos


func prueba_las_opciones_de_sangre_y_cuerpos_se_recuerdan() -> void:
	var antes := Ajustes.ruta
	Ajustes.ruta = "user://prueba_tono.cfg"
	var panel := PanelOpciones.new()
	arbol.root.add_child(panel)
	for par: Array in [["Sangre", func() -> bool: return Manchas.se_ven, "sangre"], ["Los cuerpos se quedan", func() -> bool: return Caidos.se_quedan, "cuerpos"]]:
		var boton: CheckButton = panel.find_child(par[0], true, false)
		verificar(boton != null and boton.button_pressed == par[1].call(), "%s: está en las opciones" % par[0])
		boton.button_pressed = false
		verificar(not par[1].call() and Ajustes.leer("pantalla", par[2], true) == false, "%s: se apaga y se guarda" % par[0])
		boton.button_pressed = true
		verificar(par[1].call(), "%s: y se vuelve a prender" % par[0])
	panel.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ajustes.ruta))
	Ajustes.ruta = antes


func prueba_la_portada_es_la_del_ejercito_elegido() -> void:
	var inicio: Control = load("res://inicio.tscn").instantiate()
	arbol.root.add_child(inicio)
	await esperar_cuadros(2)
	var fondo: TextureRect = inicio.get_node("Fondo")
	verificar_igual(fondo.texture.resource_path, "res://arte/portada/litoral.webp", "la del Litoral")
	load("res://principal.gd").lado = 1
	inicio._vestir()
	verificar_igual(fondo.texture.resource_path, "res://arte/portada/interior.webp", "la del Interior")
	load("res://principal.gd").lado = 0
	inicio.free()


func prueba_se_oye_la_guerra_de_los_demas() -> void:
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	juego.comandante = null
	juego.set_process(false)
	var sonido: Sonido = juego.get_node("Sonido")
	var oidos: Array[StringName] = []
	sonido.sono.connect(func(nombre: StringName) -> void: oidos.append(nombre))
	juego.simulacion.unidades.clear()
	for nombre in Sonido.LEJOS:
		sonido._faltan[nombre] = 0.0
	sonido.actualizar(juego.simulacion, juego.get_node("Camara"), 0.05)
	for nombre in Sonido.LEJOS:
		verificar(nombre in oidos, "se oye %s" % nombre)
		verificar(sonido._faltan[nombre] >= Sonido.LEJOS[nombre][0], "%s: y luego se calla un rato" % nombre)
	oidos.clear()
	sonido.pausar(true)
	for nombre in Sonido.LEJOS:
		sonido._faltan[nombre] = 0.0
	sonido.actualizar(juego.simulacion, juego.get_node("Camara"), 0.05)
	verificar(oidos.is_empty(), "en pausa, nada: %s" % [oidos])
	sonido.poner_clima(load("res://datos/climas/llovizna.tres"))
	verificar(sonido._lluvia.playing, "con llovizna se oye llover")
	sonido.poner_clima(Ambiente.NUBLADO)
	verificar(not sonido._lluvia.playing, "sin gotas, no")
	juego.free()
