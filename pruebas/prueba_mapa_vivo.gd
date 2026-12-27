extends Caso
## El mapa cuenta lo que pasa: de quién es el terreno, por qué no se dispara y lo que
## dicen los soldados. Todo es dibujo: ninguna de estas cosas toca la simulación.

var _juego: Node3D
var _sim: Simulacion


func _abrir() -> void:
	arbol.root.size = Vector2i(1600, 900)
	LetrerosMapa.con_frases = true
	_juego = load("res://principal.tscn").instantiate()
	arbol.root.add_child(_juego)
	Ritmo.valor = 1.0
	_juego.comandante = null
	_juego.get_node("Camara").bordes_activos = false
	_juego.set_process(false)
	_sim = _juego.simulacion
	_pasar(0.1)


func _pasar(segundos: float) -> void:
	for i in ceili(segundos * 60.0):
		_juego.get_node("Camara")._process(1.0 / 60.0)
		_juego._process(1.0 / 60.0)


func prueba_el_frente_sigue_a_las_banderas() -> void:
	_abrir()
	var frente: Frente = _juego._frente
	var punto := _sim.economia.puntos[1]
	verificar(frente.dominio_en(_sim.nucleo(0).centro()) == 1.0, "junto al Puesto propio es tierra propia")
	verificar(frente.dominio_en(_sim.nucleo(1).centro()) == -1.0, "junto al rival es suya")
	verificar_igual(frente.dominio_en(punto.lugar), 0.0, "una bandera sin dueño no es de nadie")
	punto.bando = 1
	punto.dominio = -1.0
	_pasar(0.7)
	verificar(frente.dominio_en(punto.lugar) == -1.0, "al tomarla, el terreno cambia")
	verificar(not frente.actualizar(_sim, 1.0), "sin cambios no se vuelve a pintar")
	_juego.free()


func prueba_no_delata_una_base_avanzada_que_no_se_ha_visto() -> void:
	_abrir()
	var antes := _juego._frente.textura.get_image().get_data() as PackedByteArray
	var avanzada: DatosEdificio = load("res://datos/edificios/base_avanzada_interior.tres")
	var obra: Edificio = null
	for x in range(50, 80, 3):
		obra = obra if obra else _sim.crear_edificio(avanzada, 1, Vector2i(x, 60))
	verificar(obra != null and not obra.descubierto, "la base existe y no se ha visto")
	_juego._frente.actualizar(_sim, 1.0)
	verificar(antes == _juego._frente.textura.get_image().get_data(), "el terreno pintado no la delata")
	_juego.free()


func _sola(tipo: String, bando: int, lugar: Vector2) -> Unidad:
	return _sim.crear_unidad(load("res://datos/unidades/%s.tres" % tipo), bando, lugar)


func prueba_dice_por_que_no_dispara() -> void:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(120))
	_sim = Simulacion.new(MapaSim.desde_datos(datos))
	var yo := _sola("fusilero", 0, Vector2(10, 20))
	var otro := _sola("fusilero", 1, Vector2(30, 20))
	verificar_igual(MotivoFuego.entre(_sim, yo, otro), "", "cerca y a la vista le puede tirar")
	verificar_igual(MotivoFuego.resumen(_sim, [yo], otro), "A tiro", "y así se dice")
	yo.sin_fuego = true
	verificar_igual(MotivoFuego.entre(_sim, yo, otro), "Alto el fuego", "callado")
	yo.sin_fuego = false
	_sim.granadas.soltar(_sim, Vector2(20, 20), 5.0, 10.0)
	verificar_igual(MotivoFuego.entre(_sim, yo, otro), "El humo lo tapa", "con humo en medio")
	_sim.humos.clear()
	_sim.mapa.humos.clear()
	var lejos := _sola("fusilero", 1, Vector2(100, 20))
	verificar(MotivoFuego.entre(_sim, yo, lejos).begins_with("Lejos: faltan"), "lejos dice cuánto falta")
	var blindado := _sola("blindado", 1, Vector2(28, 30))
	verificar_igual(MotivoFuego.entre(_sim, yo, blindado), "Sus balas no le hacen nada", "contra un blindado")
	var mortero := _sola("morterista", 0, Vector2(20, 26))
	verificar_igual(MotivoFuego.entre(_sim, mortero, blindado), "Demasiado cerca", "mortero encima del blanco")
	mortero.listo_en = _sim.tick + 100
	verificar_igual(EstadoTropa.de(_sim, mortero).texto, "Recarga: 5 s", "la tarjeta dice cuánto falta")
	verificar_igual(MotivoFuego.resumen(_sim, [yo, mortero], blindado).get_slice(":", 0).is_empty(), false, "varios motivos dan un renglón")


func prueba_lo_que_pasa_se_escribe_en_su_lugar() -> void:
	_abrir()
	var letreros: LetrerosMapa = _juego.get_node("Interfaz/Letreros")
	var huella := _sim.huella()
	var mio: Unidad = _sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)[0]
	letreros.atender({tipo = Simulacion.Evento.CAPTURA, punto = 0, bando = 0})
	verificar("¡Capturado!" in letreros.textos(), "la captura se escribe: %s" % letreros.textos())
	letreros.atender({tipo = Simulacion.Evento.LANZA, bando = 0, id = mio.id, humo = true})
	verificar_igual(letreros.frases().size(), 1, "quien lanza humo avisa")
	verificar(letreros.frases()[0] in Frases.TODAS[&"humo"], "con una frase de humo")
	verificar(not letreros.decir(mio.id, &"calma"), "y no habla dos veces seguidas")
	verificar_igual(_sim.huella(), huella, "nada de esto cambia la partida")
	_pasar(3.0)
	verificar(letreros.textos().is_empty() and letreros.frases().is_empty(), "los letreros se borran solos")
	LetrerosMapa.con_frases = false
	letreros._hablo_en.clear()
	verificar(not letreros.decir(mio.id, &"calma"), "apagadas en opciones, nadie habla")
	LetrerosMapa.con_frases = true
	var rival: Unidad = _sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 1)[0]
	verificar(not letreros.decir(rival.id, &"calma"), "el rival nunca habla: delataría dónde está")
	_juego.free()


func prueba_capturando_se_lee_en_la_tarjeta() -> void:
	_abrir()
	var mio: Unidad = _sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)[0]
	mio.posicion = _sim.economia.puntos[0].lugar
	verificar_igual(EstadoTropa.de(_sim, mio).texto, "Captura", "junto a una bandera ajena")
	_juego.free()
