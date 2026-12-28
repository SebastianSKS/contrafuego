extends Caso
## Que cada cosa importante suene, que nada delate a quien no se ve, y que los
## edificios golpeados se vean golpeados.

const DT := 1.0 / 60.0
## Eventos que ya suenan de otra forma: el aviso de "no se pudo", la zona completa y quien se va sin que lo vean. Lo que se gritan entre ellos se lee. La cortina suena con su nube (HUMO).
const CALLADOS: Array[Simulacion.Evento] = [Simulacion.Evento.DEFENSA_IMPEDIDA, Simulacion.Evento.CASA_LIMPIA,
	Simulacion.Evento.SE_FUE, Simulacion.Evento.CORTINA, Simulacion.Evento.VOZ]

var _juego: Node3D
var _sonido: Sonido
var _oidos: Array[StringName] = []


func _abrir() -> void:
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	_juego.comandante = null
	_juego.set_process(false)
	_juego.get_node("Camara").set_process(false)
	_sonido = _juego.get_node("Sonido")
	_sonido.sono.connect(func(nombre: StringName) -> void: _oidos.append(nombre))
	_avanzar(0.1)
	_olvidar()


func _cerrar() -> void:
	_juego.free()


func _avanzar(segundos: float) -> void:
	for i in ceili(segundos / DT):
		_juego.get_node("Camara")._process(DT)
		_juego._process(DT)


func _olvidar() -> void:
	_oidos.clear()
	_sonido._momentos.clear()
	for voz: Node in _sonido._voces + _sonido._voces_interfaz:
		voz.stop()


func _atender(evento: Dictionary) -> void:
	_olvidar()
	_sonido.atender(evento, _juego.simulacion, _juego.get_node("VistaUnidades"), _juego.get_node("VistaDrones"))


func _archivos(carpeta: String, extension: String) -> PackedStringArray:
	return PackedStringArray(Array(DirAccess.get_files_at(carpeta)).filter(
		func(a: String) -> bool: return a.ends_with(extension)))


func _crear(tipo: String, bando: int, lugar: Vector2) -> Unidad:
	return _juego.simulacion.crear_unidad(load("res://datos/unidades/%s.tres" % tipo), bando, lugar)


func prueba_cada_sonido_tiene_su_archivo_y_ninguno_sobra() -> void:
	var usados := 0
	for nombre in Sonido.CATALOGO:
		var variantes := Sonido.grabaciones(nombre)
		verificar(not variantes.is_empty(), "%s no tiene archivo" % nombre)
		usados += variantes.size()
		for onda: AudioStream in variantes:
			verificar_igual(onda is AudioStreamOggVorbis and onda.loop, Sonido.es_continuo(nombre), "%s: si se repite" % nombre)
			verificar(onda.get_length() > 0.1 and onda.get_length() < 10.0, "%s dura %.1f s" % [nombre, onda.get_length()])
	verificar_igual(_archivos("res://arte/sonido", ".ogg").size() + _archivos("res://arte/sonido", ".wav").size(), usados, "archivos en la carpeta")


func prueba_cada_arma_y_cada_vehiculo_dicen_como_suenan() -> void:
	for archivo in _archivos("res://datos/armas", ".tres"):
		var arma: DatosArma = load("res://datos/armas/" + archivo)
		verificar(archivo == "sin_arma.tres" or Sonido.CATALOGO.has(arma.sonido), "%s no suena" % archivo)
	for archivo in _archivos("res://datos/unidades", ".tres"):
		var datos: DatosUnidad = load("res://datos/unidades/" + archivo)
		verificar_igual(Sonido.CATALOGO.has(datos.motor), datos.es_vehiculo, "%s: motor" % archivo)


func prueba_cada_accion_importante_se_oye() -> void:
	_abrir()
	var sim: Simulacion = _juego.simulacion
	var foco: Vector2 = _juego.get_node("Camara").foco()
	var mio := _crear("fusilero", 0, foco)
	var dron := Dron.new()
	_avanzar(0.05)
	var puesto := sim.nucleo(0)
	var comun := {id = mio.id, clase = Mando.Clase.PIDE, rama = 0, lugar = foco, bando = 0, vehiculo = false, desde = foco, hasta = foco, humo = false,
		blanco = 0, velocidad = 0.0, proyectil = true, radio = 3.0, en_cobertura = false, acierta = false,
		era = MapaSim.Celda.ARBOL, celda = Vector2i(foco), a_la_vista = true, punto = 0}
	for tipo: Simulacion.Evento in Simulacion.Evento.values():
		if tipo in CALLADOS:
			continue
		var evento := comun.duplicate()
		evento.tipo = tipo
		match tipo:
			Simulacion.Evento.DERRUMBE, Simulacion.Evento.OBRA, Simulacion.Evento.OBRA_TERMINADA, Simulacion.Evento.FORTIN_VACIO:
				evento.id = puesto.id
			Simulacion.Evento.DERRUMBE_CASA:
				evento.id = sim.casas[0].id
				_sonido._oido.position = Vector3(sim.casas[0].centro().x, 5, sim.casas[0].centro().y)
			Simulacion.Evento.DERRUMBE_PUENTE:
				evento.id = sim.puentes[0].id
				_sonido._oido.position = Vector3(sim.puentes[0].centro().x, 5, sim.puentes[0].centro().y)
		_atender(evento)
		verificar(not _oidos.is_empty(), "%s no se oye" % Simulacion.Evento.find_key(tipo))
		_sonido._oido.position = Vector3(foco.x, 10, foco.y)
	_cerrar()


func prueba_quien_no_se_ve_no_se_oye() -> void:
	_abrir()
	var foco: Vector2 = _juego.get_node("Camara").foco()
	var rival := _crear("fusilero", 1, Vector2(_juego.mapa.ancho, _juego.mapa.alto) - Vector2(_juego.mapa.inicio_jugador))
	var tanque := _crear("tanque", 1, rival.posicion + Vector2(4, 0))
	_avanzar(0.1)
	verificar(not _juego.simulacion.es_visible(rival), "el rival está escondido")
	# El oído junto a ellos: aun así no deben sonar.
	_sonido._oido.position = Vector3(rival.posicion.x, 5, rival.posicion.y)
	_atender({tipo = Simulacion.Evento.DISPARO, id = rival.id, desde = rival.posicion, hasta = foco, blanco = 0, velocidad = 0.0})
	verificar_igual(_oidos, [] as Array[StringName], "su disparo")
	_atender({tipo = Simulacion.Evento.BAJA, id = rival.id, lugar = rival.posicion, bando = 1, vehiculo = false})
	verificar_igual(_oidos, [] as Array[StringName], "su muerte")
	verificar(not _sonido._por_oir(_juego.simulacion).any(func(f: Array) -> bool: return f[1] == tanque.id), "su motor")
	_cerrar()


func prueba_hay_un_tope_y_gana_el_mas_cercano() -> void:
	_abrir()
	var oido := Vector2(_sonido._oido.position.x, _sonido._oido.position.z)
	var tope: int = Sonido.CATALOGO[&"canon"][1]
	for i in tope:
		_sonido._momentos.clear()
		verificar(_sonido.tocar(&"canon", oido + Vector2(30 + i, 0)), "cabe el %d" % i)
	_sonido._momentos.clear()
	verificar(not _sonido.tocar(&"canon", oido + Vector2(60, 0)), "uno más lejano no entra")
	verificar(_sonido.tocar(&"canon", oido + Vector2(5, 0)), "uno más cercano sí")
	verificar_igual(_sonido.sonando(&"canon"), tope, "voces de cañón")
	verificar(not _sonido.tocar(&"canon", oido), "dos en el mismo instante son uno")
	verificar(not _sonido.tocar(&"obus", oido + Vector2(Sonido.ALCANCE + 1, 0)), "lo muy lejano no se oye")
	_cerrar()


func prueba_la_pausa_calla_el_mundo_pero_no_la_interfaz() -> void:
	_abrir()
	var foco: Vector2 = _juego.get_node("Camara").foco()
	_sonido.tocar(&"explosion", foco)
	# Las voces con lugar arrancan en el siguiente cuadro de física.
	await arbol.physics_frame
	await arbol.physics_frame
	_juego._pausar(true)
	verificar(_sonido._voces.any(func(v: AudioStreamPlayer3D) -> bool: return v.stream_paused), "se detiene lo que sonaba")
	verificar(not _sonido.tocar(&"fusil", foco), "no empieza nada")
	_olvidar()
	_sonido.al_ordenar()
	_avanzar(0.05)
	verificar(&"orden" in _oidos, "se puede ordenar en pausa y se oye")
	_juego._pausar(false)
	verificar(_sonido.tocar(&"fusil", foco), "al seguir, vuelve")
	_cerrar()


func prueba_ordenar_elegir_y_fallar_suenan_distinto() -> void:
	_abrir()
	var mio := _crear("fusilero", 0, _juego.get_node("Camara").foco())
	_avanzar(0.1)
	_olvidar()
	_juego.seleccion.elegir([mio.id])
	verificar_igual(_oidos, [&"eleccion"] as Array[StringName], "al elegir")
	_olvidar()
	var control: ControlOrdenes = _juego.get_node("Interfaz/Control")
	control._mandar(Orden.alto(0, [mio.id]))
	control.aviso.emit("Van para allá.")
	_avanzar(DT)
	verificar(&"orden" in _oidos and &"negado" not in _oidos, "una orden con aviso es una orden: %s" % [_oidos])
	_olvidar()
	control.aviso.emit("Faltan suministros.")
	_avanzar(DT)
	verificar(&"negado" in _oidos and &"orden" not in _oidos, "lo que no se pudo: %s" % [_oidos])
	_cerrar()


func prueba_los_motores_siguen_a_su_vehiculo_y_se_apagan() -> void:
	_abrir()
	var foco: Vector2 = _juego.get_node("Camara").foco()
	var carro := _crear("camioneta", 0, foco)
	_avanzar(0.6)
	var voz: AudioStreamPlayer3D = _sonido._fuentes.get(carro.id)
	verificar(voz != null and voz.playing, "el motor suena")
	verificar(voz.volume_linear > 0.0, "y se oye")
	verificar(Vector2(voz.position.x, voz.position.z).distance_to(carro.posicion) < 0.5, "desde donde está")
	_juego.simulacion.unidades.erase(carro)
	_avanzar(0.6)
	verificar(not _sonido._fuentes.has(carro.id), "sin él, se apaga")
	_cerrar()


func prueba_el_volumen_da_la_vuelta_y_se_recuerda() -> void:
	_abrir()
	var visto: Array[float] = []
	Sonido.poner_volumen(1.0)
	for i in Sonido.VOLUMENES.size():
		visto.append(Sonido.cambiar_volumen())
		verificar_igual(AudioServer.is_bus_mute(0), visto[-1] == 0.0, "callado con %s" % visto[-1])
		verificar_igual(Ajustes.leer("sonido", "volumen", -1.0), visto[-1], "lo guardado")
	verificar_igual(visto, [0.6, 0.3, 0.0, 1.0] as Array[float], "niveles")
	_cerrar()


func prueba_en_un_combate_se_oyen_los_disparos_y_los_golpes() -> void:
	_abrir()
	var foco: Vector2 = _juego.get_node("Camara").foco()
	for i in 3:
		_crear("fusilero", 0, foco + Vector2(i, 0))
		_crear("fusilero", 1, foco + Vector2(i, -9))
	_avanzar(4.0)
	verificar(&"fusil" in _oidos, "disparos")
	verificar(&"bala" in _oidos or &"rebote" in _oidos, "balas que pegan")
	_cerrar()


func prueba_un_edificio_golpeado_se_ve_golpeado() -> void:
	_abrir()
	var efectos: VistaCombate = _juego.get_node("VistaCombate")
	var puesto: Edificio = _juego.simulacion.nucleo(0)
	var modelo: ModeloEdificio = _juego.get_node("VistaEdificios").modelo_de(puesto.id)
	_avanzar(1.0)
	verificar_igual(efectos.particulas.bocanadas, 0, "sano no echa humo")
	verificar_igual(modelo._dano, 0.0, "ni trae hollín")
	puesto.datos = puesto.datos.duplicate()
	puesto.datos.repara = false
	puesto.vida = puesto.datos.vida * 0.65
	_avanzar(1.0)
	var poco := efectos.particulas.bocanadas
	verificar(poco > 0, "dañado echa humo")
	verificar(absf(modelo._dano - 0.35) < 0.01, "y enseña su daño: %s" % modelo._dano)
	verificar(not _sonido._fuentes.has(puesto.id), "todavía no arde")
	puesto.vida = puesto.datos.vida * 0.2
	_avanzar(1.0)
	verificar(efectos.particulas.bocanadas > poco * 3, "casi en ruinas echa mucho más")
	verificar(_sonido._fuentes.has(puesto.id), "y se oye el fuego")
	puesto.vida = puesto.datos.vida
	_avanzar(0.1)
	var antes := efectos.particulas.bocanadas
	efectos.humear(_juego.simulacion.edificios, 1.0)
	verificar_igual(efectos.particulas.bocanadas, antes, "reparado deja de humear")
	verificar_igual(modelo._dano, 0.0, "y se limpia")
	_cerrar()


func prueba_una_obra_no_parece_danada_y_el_rival_oculto_no_humea() -> void:
	_abrir()
	var obra := Edificio.new()
	obra.datos = load("res://datos/edificios/cuartel.tres")
	obra.avance = 0.5
	obra.vida = obra.datos.vida * lerpf(Economia.VIDA_DE_OBRA, 1.0, 0.5)
	verificar(VistaEdificios.dano_de(obra) < 0.001, "una obra sana: %s" % VistaEdificios.dano_de(obra))
	var ajeno: Edificio = _juego.simulacion.nucleo(1)
	# El Puesto se conoce desde el principio; aquí se finge uno sin descubrir.
	ajeno.descubierto = false
	ajeno.vida = ajeno.datos.vida * 0.2
	_avanzar(1.0)
	verificar(not VistaEdificios.lo_conoce_el_jugador(ajeno), "sigue sin descubrir")
	verificar_igual(_juego.get_node("VistaCombate").particulas.bocanadas, 0, "el rival sin descubrir")
	_cerrar()
