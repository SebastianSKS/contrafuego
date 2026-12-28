extends Caso
## Modo por puntos: cómo se suma, quién gana, cómo se guarda y que el rival lo juegue.

const Principal := preload("res://principal.gd")
const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")


## Los Puestos en las puntas y una bandera en cada lugar de "xs".
func _campo(xs: Array, conquista := true) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(120))
	var sim := Simulacion.new(MapaSim.desde_datos(datos))
	sim.crear_edificio(PUESTO, 0, Vector2i(4, 17))
	sim.crear_edificio(PUESTO, 1, Vector2i(120 - 4 - PUESTO.tamano.x, 17))
	for x: float in xs:
		var punto := PuntoSuministro.new()
		punto.lugar = Vector2(x, 20)
		sim.economia.puntos.append(punto)
	if conquista:
		sim.conquista.empezar(sim)
	return sim


func _dar(sim: Simulacion, punto: int, bando: int) -> void:
	sim.economia.puntos[punto].bando = bando
	sim.economia.puntos[punto].dominio = 1.0 if bando == 0 else -1.0


func _ticks(sim: Simulacion, cuantos: int) -> void:
	for i in cuantos:
		sim.avanzar()


func prueba_la_central_es_la_de_en_medio() -> void:
	verificar_igual(Array(_campo([30, 60, 90]).conquista.centrales), [1], "con una en medio")
	verificar_igual(Array(_campo([20, 45, 75, 100]).conquista.centrales), [1, 2], "sin ella, las dos más parejas")


func prueba_cada_bandera_suma_y_la_central_el_triple() -> void:
	var sim := _campo([30, 60, 90])
	_ticks(sim, Conquista.TICKS_POR_CUENTA)
	verificar_igual(Array(sim.conquista.tanteo), [0, 0], "sin dueño no suman")
	_dar(sim, 0, 0)
	_dar(sim, 1, 1)
	_ticks(sim, Conquista.TICKS_POR_CUENTA)
	verificar_igual(Array(sim.conquista.tanteo), [1, 3], "una orilla contra el centro")


func prueba_gana_quien_llega_a_la_meta() -> void:
	var sim := _campo([30, 60, 90])
	_dar(sim, 1, 1)
	_dar(sim, 0, 0)
	sim.conquista.tanteo = [sim.conquista.meta - 2, sim.conquista.meta - 2]
	verificar_igual(sim.conquista.le_falta(sim, 1), 4.0, "al rival le falta una cuenta")
	_ticks(sim, Conquista.TICKS_POR_CUENTA)
	verificar_igual([sim.desenlace.get("ganador"), sim.desenlace.get("por_puntos")], [1, true], "gana el que llegó")
	var parejos := _campo([30, 60, 90])
	_dar(parejos, 0, 0)
	_dar(parejos, 2, 1)
	parejos.conquista.tanteo = [parejos.conquista.meta - 1, parejos.conquista.meta - 1]
	_ticks(parejos, Conquista.TICKS_POR_CUENTA)
	verificar(parejos.desenlace.is_empty() and parejos.conquista.desempate(), "si llegan juntos, sigue")
	verificar_igual(parejos.conquista.le_falta(parejos, 0), INF, "sumando lo mismo nadie está por ganar")
	_dar(parejos, 1, 0)
	verificar_igual([parejos.conquista.le_falta(parejos, 0), parejos.conquista.le_falta(parejos, 1)], [4.0, INF],
		"con otra bandera se adelanta en una cuenta")
	_ticks(parejos, Conquista.TICKS_POR_CUENTA)
	verificar_igual(parejos.desenlace.get("ganador"), 0, "y gana")


func prueba_perder_el_puesto_sigue_siendo_perder() -> void:
	var sim := _campo([60])
	sim.conquista.tanteo = [0, 100]
	sim.nucleo(1).vida = 0.0
	_ticks(sim, 1)
	verificar_igual(sim.desenlace.get("ganador"), 0, "aunque fuera ganando por puntos")


func prueba_sin_el_modo_no_se_cuenta_nada() -> void:
	var sim := _campo([60], false)
	_dar(sim, 0, 0)
	_ticks(sim, Conquista.TICKS_POR_CUENTA * 3)
	verificar_igual(Array(sim.conquista.tanteo), [0, 0], "en destrucción no hay tanteo")


func prueba_se_guarda_y_sigue_igual() -> void:
	var sim := _campo([30, 60, 90])
	_dar(sim, 1, 0)
	_ticks(sim, 200)
	var datos := EstadoPartida.guardar(sim)
	var otra := EstadoPartida.restaurar(datos, MapaSim.desde_datos(_mapa_vacio()))
	verificar_igual(otra.huella(), sim.huella(), "vuelve igual")
	verificar_igual([otra.conquista.meta, Array(otra.conquista.centrales)], [sim.conquista.meta, [1]], "con su meta y su centro")
	_ticks(sim, 200)
	_ticks(otra, 200)
	verificar_igual(otra.conquista.tanteo, sim.conquista.tanteo, "y suma lo mismo")
	datos.erase("conquista")
	verificar(not EstadoPartida.restaurar(datos, MapaSim.desde_datos(_mapa_vacio())).conquista.activa,
		"una partida vieja sigue en destrucción")


func _mapa_vacio() -> DatosMapa:
	var datos := DatosMapa.new()
	for y in 40:
		datos.filas.append(".".repeat(120))
	return datos


func prueba_el_rival_va_por_la_bandera_que_mas_vale() -> void:
	var sim := _campo([30, 60, 90])
	var jefe := Comandante.new(1, sim.mapa, 5)
	for i in 4:
		sim.crear_unidad(FUSILERO, 1, Vector2(105, 12 + i * 4))
	jefe.avanzar(sim)
	sim.avanzar()
	verificar(sim.unidades.any(func(u: Unidad) -> bool: return u.tarea and u.tarea.destino.distance_to(Vector2(60, 20)) < 5.0),
		"manda a la central aunque tenga otra más cerca")
	_dar(sim, 1, 1)
	_dar(sim, 2, 1)
	_dar(sim, 0, 0)
	verificar_igual(jefe._a_donde(sim, sim.nucleo(1), sim.nucleo(0)), Vector2(30, 20), "su asalto va por la bandera del jugador")
	_dar(sim, 0, 1)
	verificar_igual(jefe._a_donde(sim, sim.nucleo(1), sim.nucleo(0)), sim.nucleo(0).centro(), "con todas, va por el Puesto")


func prueba_se_elige_se_ve_y_termina_en_pantalla() -> void:
	arbol.root.size = Vector2i(1600, 900)
	Principal.por_puntos = true
	var juego: Node3D = load("res://principal.tscn").instantiate()
	arbol.root.add_child(juego)
	juego.comandante = null
	juego.set_process(false)
	juego._process(0.05)
	var sim: Simulacion = juego.simulacion
	var marcador: Marcador = juego.get_node("Interfaz/Marcador")
	verificar(marcador.visible and marcador.texto.begins_with("Captura"), "el marcador dice qué hacer")
	_dar(sim, 0, 0)
	juego._process(0.05)
	verificar(marcador.texto.begins_with("Ganas en"), "y quién va ganando: %s" % marcador.texto)
	sim.conquista.tanteo[0] = sim.conquista.meta - 1
	for i in 60 * 8:
		juego._process(1.0 / 60.0)
	verificar(juego.get_node("Interfaz/Final").visible, "termina")
	verificar("meta" in juego.get_node("Interfaz/Final/Columna/Motivo").text, "y dice por qué")
	juego.free()
	Principal.por_puntos = false
