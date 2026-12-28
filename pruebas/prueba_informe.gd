extends Caso
## El informe final: cada número se recuenta aparte y tiene que coincidir.

const CIUDADES: Array[DatosMapa] = [preload("res://datos/mapas/paso_de_varn.tres"),
	preload("res://datos/mapas/puerto_coral.tres")]
const LITORAL := preload("res://datos/facciones/guardia_litoral.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const TICKS_MAXIMOS := 60 * 60 * Simulacion.TICKS_POR_SEGUNDO


func _partida(ciudad: DatosMapa, semilla: int) -> Array:
	var mapa := MapaSim.desde_datos(ciudad)
	var sim := Simulacion.new(mapa, semilla)
	var bandos: Array[DatosFaccion] = [LITORAL, INTERIOR]
	for bando in 2:
		sim.crear_edificio(bandos[bando].puesto, bando, mapa.puesto_jugador if bando == 0 else mapa.puesto_enemigo)
		sim.construibles[bando] = bandos[bando].edificios
		sim.economia.empezar_con(bando, bandos[bando].suministros_iniciales)
	for lugar in ciudad.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		sim.economia.puntos.append(punto)
	for i in 10:
		var lugar := Vector2(mapa.inicio_jugador) + Vector2(i / 2, 0)
		sim.crear_unidad(bandos[i % 2].puesto.recluta[0], i % 2, lugar if i % 2 == 0 else Vector2(mapa.ancho, mapa.alto) - lugar)
	return [sim, Comandante.new(0, mapa, semilla + 200, LITORAL), Comandante.new(1, mapa, semilla + 100, INTERIOR)]


## Juega entera contando por fuera lo que se ve en cada tick. Devuelve lo que no cuadre.
func _recontar(ciudad: DatosMapa, semilla: int) -> Array[String]:
	var partida := _partida(ciudad, semilla)
	var sim: Simulacion = partida[0]
	var informe := sim.informe
	var mal: Array[String] = []
	var vistos := {}
	var fuera := {bajas = [0, 0], entregas = [0, 0], presos = [0, 0], capturas = [0, 0], terminados = [0, 0], caidos = [0, 0], botin = [0, 0]}
	while sim.desenlace.is_empty() and sim.tick < TICKS_MAXIMOS:
		partida[1].avanzar(sim)
		partida[2].avanzar(sim)
		sim.avanzar()
		for unidad: Unidad in sim.unidades:
			vistos[unidad.id] = unidad.bando
		for evento in sim.eventos:
			match evento.tipo:
				Simulacion.Evento.BAJA:
					vistos[evento.id] = evento.bando
					fuera.bajas[evento.bando] += 1
					fuera.botin[1 - evento.bando] += evento.botin
				Simulacion.Evento.ENTREGA:
					fuera.entregas[evento.bando] += evento.cantidad
				Simulacion.Evento.ENTREGADO:
					fuera.presos[evento.bando] += 1
				Simulacion.Evento.CAPTURA:
					if evento.bando >= 0:
						fuera.capturas[evento.bando] += 1
				Simulacion.Evento.OBRA_TERMINADA:
					fuera.terminados[sim.edificios[-evento.id - 1].bando] += 1
				Simulacion.Evento.DERRUMBE:
					fuera.caidos[sim.edificios[-evento.id - 1].bando] += 1
		if sim.tick % 1000 == 0 or not sim.desenlace.is_empty():
			_comparar(sim, vistos, fuera, mal)
			if not mal.is_empty():
				return mal
	if sim.desenlace.is_empty():
		mal.append("no terminó")
	elif informe.muestras[-1][0] != sim.desenlace.tick:
		mal.append("la gráfica no llega al final")
	return mal


func _comparar(sim: Simulacion, vistos: Dictionary, fuera: Dictionary, mal: Array[String]) -> void:
	var informe := sim.informe
	for bando in 2:
		var quedan := 0
		for unidad: Unidad in sim.unidades + sim.heridos + sim.a_bordo + sim.rendidos:
			quedan += int(unidad.bando == bando)
		var caja := sim.economia.iniciales[bando]
		for monto: int in sim.economia.cuentas[bando].values():
			caja += monto
		var cuentas := sim.economia.cuentas[bando]
		var pares := {
			"llegaron": [informe.total(bando, Informe.LLEGARON), vistos.values().count(bando)],
			"perdidos": [informe.total(bando, Informe.PERDIDOS), fuera.bajas[bando] + fuera.presos[bando]],
			"quedan": [informe.en_el_campo(bando), quedan],
			"caja": [caja, sim.economia.suministros[bando]],
			"camiones": [cuentas.get("camiones", 0), fuera.entregas[bando]],
			"botín": [cuentas.get("botin", 0), fuera.botin[bando]],
			"presos": [cuentas.get("presos", 0), fuera.presos[1 - bando] * Cautivos.INFORMES],
			"capturas": [informe.capturas[bando], fuera.capturas[bando]],
			"terminados": [informe.levantados[bando], fuera.terminados[bando]],
			"edificios": [informe.derrumbados[bando], fuera.caidos[bando]],
		}
		for que: String in pares:
			if pares[que][0] != pares[que][1]:
				mal.append("tick %d, bando %d, %s: dice %d y son %d" % [sim.tick, bando, que, pares[que][0], pares[que][1]])
		if informe.derribos_sin_autor(bando) < 0:
			mal.append("bando %d: más derribos que derribados" % bando)
		if informe.derribadas[bando] < sim.salvados[bando]:
			mal.append("bando %d: más salvados que derribados" % bando)


func prueba_todo_cuadra_en_partidas_completas() -> void:
	var fallas: Array[Array] = []
	fallas.resize(6)
	var grupo := WorkerThreadPool.add_group_task(func(i: int) -> void:
		fallas[i] = _recontar(CIUDADES[i % 2], i + 1), fallas.size())
	WorkerThreadPool.wait_for_group_task_completion(grupo)
	for i in fallas.size():
		verificar(fallas[i].is_empty(), "partida %d: %s" % [i + 1, "; ".join(fallas[i].slice(0, 4))])


func prueba_guardar_y_cargar_conserva_el_informe() -> void:
	var partida := _partida(CIUDADES[0], 3)
	var sim: Simulacion = partida[0]
	for i in 6000:
		partida[1].avanzar(sim)
		partida[2].avanzar(sim)
		sim.avanzar()
	var datos := EstadoPartida.guardar(sim)
	var copia := EstadoPartida.restaurar(datos, MapaSim.desde_datos(CIUDADES[0]))
	verificar_igual(copia.informe.estado(), sim.informe.estado(), "mismas cuentas")
	verificar_igual(copia.informe.muestras, sim.informe.muestras, "misma gráfica")
	verificar_igual(copia.informe.destacados(copia, 0), sim.informe.destacados(sim, 0), "mismos destacados")
	verificar_igual(copia.economia.cuentas, sim.economia.cuentas, "mismo dinero")
	# Una partida de antes del informe: cuenta desde que se carga, y también cuadra.
	datos.erase("informe")
	datos.erase("cuentas")
	datos.erase("iniciales")
	copia = EstadoPartida.restaurar(datos, MapaSim.desde_datos(CIUDADES[0]))
	verificar_igual(copia.informe.desde, sim.tick, "dice desde cuándo cuenta")
	for bando in 2:
		verificar_igual(copia.informe.en_el_campo(bando), sim.informe.en_el_campo(bando), "con los que quedaban")
		verificar_igual(Economia.INICIALES + copia.economia.cuentas[bando].antes, sim.economia.suministros[bando], "y su dinero")


func prueba_quien_murio_tambien_destaca() -> void:
	var partida := _partida(CIUDADES[0], 1)
	var sim: Simulacion = partida[0]
	var suyos := sim.unidades.filter(func(u: Unidad) -> bool: return u.bando == 0)
	for i in 4:
		suyos[i].experiencia = 10.0 * (i + 1)
	suyos[3].vida = 0.0
	suyos[3].sin_remedio = true
	suyos[0].vida = 0.0
	suyos[0].sin_remedio = true
	var nombre := Escalafon.tratamiento(suyos[3])
	sim.avanzar()
	var mejores := sim.informe.destacados(sim, 0)
	verificar_igual(mejores.size(), 3, "tres")
	verificar(mejores[0].quien == nombre and mejores[0].fin == "murió", "el primero es quien más hizo, aunque murió")
	verificar_igual(mejores[1].experiencia, 30.0, "y luego los vivos")
	verificar_igual(sim.informe.peor_racha(0), {} , "sin muestras no inventa una racha")


func prueba_la_peor_racha_y_los_momentos() -> void:
	var informe := Informe.new()
	var perdidos: PackedInt32Array = [0, 0, 1, 1, 1, 2, 5, 9, 9, 9]
	for i in perdidos.size():
		informe.muestras.append([i * Informe.TICKS_ENTRE_MUESTRAS, 10, 10, perdidos[i], 0])
	verificar_igual(informe.peor_racha(0).perdidos, 9, "suma un minuto")
	verificar_igual(informe.peor_racha(1), {}, "el otro no perdió a nadie")
	informe.momentos.assign([{tick = 400, bando = 0, edificio = ""}, {tick = 1500, bando = 1, edificio = "Cuartel"}])
	var lineas: PackedStringArray = preload("res://interfaz/pantalla_final.gd").momentos(informe)
	verificar_igual(lineas[-1], "1:15   El enemigo perdió: Cuartel", "en orden y con su minuto")
	verificar_igual(lineas.size(), 3, "primera baja, racha y edificio")
