extends Caso
## Ritmo pausado (DISENO.md, "Ritmo"): balas que hieren menos, repliegue y ofensivas anunciadas.

const FUSILERO := preload("res://datos/unidades/fusilero.tres")
const AMETRALLADOR := preload("res://datos/unidades/ametrallador.tres")
const TANQUE := preload("res://datos/unidades/tanque.tres")
const CAMIONETA := preload("res://datos/unidades/camioneta.tres")
const PUESTO := preload("res://datos/edificios/puesto_de_mando.tres")
const HOSPITAL := preload("res://datos/edificios/hospital_litoral.tres")
const TALLER := preload("res://datos/edificios/taller.tres")
const INTERIOR := preload("res://datos/facciones/mando_interior.tres")
const DIFICULTADES := ["facil", "normal", "dificil"]


## 120 x 60 de suelo libre, con un Puesto por bando.
func _campo(semilla := 1) -> Simulacion:
	var datos := DatosMapa.new()
	for y in 60:
		datos.filas.append(".".repeat(120))
	var sim := Simulacion.new(MapaSim.desde_datos(datos), semilla)
	sim.crear_edificio(PUESTO, 0, Vector2i(5, 28))
	sim.crear_edificio(PUESTO, 1, Vector2i(110, 28))
	return sim


func _segundos(sim: Simulacion, cuantos: float) -> void:
	for i in roundi(cuantos * Simulacion.TICKS_POR_SEGUNDO):
		sim.avanzar()


func _peloton(sim: Simulacion, bando: int, donde: Vector2, cuantos := 5) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for i in cuantos:
		ids.append(sim.crear_unidad(FUSILERO, bando, donde + Vector2(0, i * 1.5)).id)
	sim.agrupar(ids)
	return ids


func prueba_las_balas_hieren_menos_a_la_gente_y_suprimen_igual() -> void:
	var sim := _campo()
	var tirador := sim.crear_unidad(FUSILERO, 0, Vector2(30, 20))
	var soldado := sim.crear_unidad(FUSILERO, 1, Vector2(60, 20))
	var camioneta := sim.crear_unidad(CAMIONETA, 1, Vector2(60, 40))
	var arma := FUSILERO.arma
	verificar(arma.contra_gente < 0.8, "una bala de fusil no lo tumba a la primera")
	verificar_igual(sim.combate.dano_a(tirador, soldado), arma.dano * arma.contra_gente, "a un soldado")
	verificar_igual(sim.combate.dano_a(tirador, camioneta), arma.dano, "a una camioneta, lo de siempre")
	for ruta in DirAccess.get_files_at("res://datos/armas"):
		if not ruta.ends_with(".tres"):
			continue
		var otra: DatosArma = load("res://datos/armas/" + ruta)
		var estalla := otra.radio_explosion > 0.0 or otra.velocidad_proyectil > 0.0
		if estalla or ruta.begins_with("fusil_precision") or otra.dano == 0.0:
			verificar_igual(otra.contra_gente, 1.0, "lo que estalla y el tirador matan igual: %s" % ruta)
		else:
			verificar(otra.contra_gente < 1.0, "todas las demás hieren menos: %s" % ruta)


func prueba_se_repliegan_todos_al_mismo_lugar_y_sin_tirar() -> void:
	var sim := _campo()
	var ids := _peloton(sim, 0, Vector2(60, 20))
	_peloton(sim, 1, Vector2(85, 20))
	_segundos(sim, 1.0)
	verificar(sim.unidad(ids[0]).objetivo != 0, "estaban peleando")
	for id in ids:
		sim.unidad(id).datos = FUSILERO.duplicate()
		sim.unidad(id).datos.vida = 100000.0
		sim.unidad(id).vida = 100000.0
	sim.ordenar(Orden.replegar(0, ids))
	var tiros := 0
	for i in 5 * Simulacion.TICKS_POR_SEGUNDO:
		sim.avanzar()
		if i > 5:
			tiros += sim.eventos.filter(func(e: Dictionary) -> bool: return e.tipo == Simulacion.Evento.DISPARO and ids.has(e.id)).size()
	verificar_igual(tiros, 0, "corriendo no tiran")
	verificar(Array(ids).all(func(id: int) -> bool: return Repliegue.va(sim.unidad(id))), "van todos")
	_segundos(sim, 14.0)
	for id in ids:
		var lejos := sim.nucleo(0).fachada(sim.unidad(id).posicion).distance_to(sim.unidad(id).posicion)
		verificar(lejos < 12.0 and sim.unidad(id).tarea == null, "llega a su Puesto: a %.1f m" % lejos)


func prueba_corre_mas_y_cuesta_darle() -> void:
	var sim := _campo()
	var uno := sim.crear_unidad(FUSILERO, 0, Vector2(80, 15))
	var otro := sim.crear_unidad(FUSILERO, 0, Vector2(80, 45))
	sim.ordenar(Orden.replegar(0, [uno.id]))
	sim.ordenar(Orden.mover(0, [otro.id], Vector2(15, 45)))
	_segundos(sim, 8.0)
	verificar(80.0 - uno.posicion.x > (80.0 - otro.posicion.x) * 1.15, "le saca ventaja: %.0f contra %.0f m" % [80.0 - uno.posicion.x, 80.0 - otro.posicion.x])
	sim.combate._sim = sim
	verificar_igual(sim.combate.cubierta_contra(uno, Vector2(110, 15)), Repliegue.ESQUIVA, "corriendo en zigzag")
	verificar_igual(sim.combate.cubierta_contra(otro, Vector2(110, 45)), 0.0, "quien solo camina, no")
	sim.combate._sim = null
	uno.supresion = 1.0
	verificar(uno.velocidad() > FUSILERO.velocidad, "ni clavado se detiene")


func prueba_prefieren_donde_los_curan_y_cada_quien_a_lo_suyo() -> void:
	var sim := _campo()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(60, 30))
	var tanque := sim.crear_unidad(TANQUE, 0, Vector2(60, 36))
	verificar_igual(Repliegue.refugio(sim, soldado), sim.nucleo(0), "sin hospital, al Puesto")
	var hospital := sim.crear_edificio(HOSPITAL, 0, Vector2i(8, 8))
	var taller := sim.crear_edificio(TALLER, 0, Vector2i(8, 48))
	verificar_igual(Repliegue.refugio(sim, soldado), hospital, "con hospital, ahí aunque quede más lejos")
	verificar_igual(Repliegue.refugio(sim, tanque), taller, "el tanque, al taller")
	hospital.vida = 0.0
	verificar_igual(Repliegue.refugio(sim, soldado), sim.nucleo(0), "si lo tiraron, ya no")
	sim.nucleo(0).vida = 0.0
	verificar(Repliegue.refugio(sim, soldado) == null, "sin nada, a ningún lado")
	sim.ordenar(Orden.replegar(0, [soldado.id]))
	sim.avanzar()
	verificar(soldado.tarea == null, "y se queda donde está")


func prueba_cualquier_orden_corta_el_repliegue() -> void:
	var sim := _campo()
	var soldado := sim.crear_unidad(FUSILERO, 0, Vector2(80, 30))
	sim.ordenar(Orden.replegar(0, [soldado.id]))
	_segundos(sim, 1.0)
	verificar(Repliegue.va(soldado), "va de regreso")
	var copia := EstadoPartida.restaurar(bytes_to_var(var_to_bytes(EstadoPartida.guardar(sim))), sim.mapa)
	verificar(Repliegue.va(copia.unidad(soldado.id)) and copia.huella() == sim.huella(), "guardada, sigue de regreso")
	sim.ordenar(Orden.avanzar(0, [soldado.id], Vector2(90, 30)))
	_segundos(sim, 1.0)
	verificar(not Repliegue.va(soldado) and soldado.tarea.tipo == Orden.Tipo.AVANZAR, "la última orden manda")


func prueba_el_comandante_avisa_antes_de_atacar() -> void:
	for cual in DIFICULTADES:
		var dificultad: DatosDificultad = load("res://datos/dificultades/%s.tres" % cual)
		var sim := _campo()
		sim.economia.suministros = [0, 0]
		for i in 16:
			sim.crear_unidad(FUSILERO, 1, Vector2(100, 8 + i * 2.5))
		var comandante := Comandante.new(1, sim.mapa, 1, INTERIOR, dificultad)
		comandante._proximo_asalto = 0
		comandante.avanzar(sim)
		verificar_igual(comandante.fase, Comandante.Fase.REUNION, "%s: se juntan" % cual)
		var parte := comandante.parte(sim)
		verificar(parte.lugar != Vector2.INF and parte.faltan == dificultad.segundos_de_aviso, "%s: se sabe dónde y cuánto falta: %d" % [cual, parte.faltan])
		var salen := -1
		for i in 120 * Simulacion.TICKS_POR_SEGUNDO:
			sim.avanzar()
			comandante.avanzar(sim)
			if comandante.fase == Comandante.Fase.ASALTO:
				salen = sim.tick / Simulacion.TICKS_POR_SEGUNDO
				break
		verificar(salen >= dificultad.segundos_de_aviso and salen <= dificultad.segundos_de_aviso + 8, "%s: salen a los %d s" % [cual, salen])
		verificar_igual(comandante.parte(sim).lugar, sim.nucleo(0).centro(), "%s: y se sabe a dónde van" % cual)


func prueba_cada_dificultad_deja_menos_tiempo() -> void:
	var antes: DatosDificultad
	for cual in DIFICULTADES:
		var dificultad: DatosDificultad = load("res://datos/dificultades/%s.tres" % cual)
		if antes:
			for campo in ["segundos_primer_asalto", "segundos_de_descanso", "segundos_de_aviso", "segundos_de_respiro"]:
				verificar(dificultad.get(campo) < antes.get(campo), "%s: %s" % [cual, campo])
		antes = dificultad
		var desde: int = dificultad.segundos_primer_asalto + dificultad.segundos_de_aviso
		if dificultad.descripcion.contains("Primer asalto"):
			verificar(dificultad.descripcion.contains("minuto %d:%02d" % [desde / 60, desde % 60]), "%s: dice cuándo empieza" % cual)


func prueba_el_comandante_no_pierde_a_los_que_puede_salvar() -> void:
	var sim := _campo()
	sim.economia.suministros = [0, 0]
	sim.crear_edificio(HOSPITAL, 1, Vector2i(108, 6))
	sim.crear_edificio(TALLER, 1, Vector2i(108, 48))
	var deshecho := _peloton(sim, 1, Vector2(50, 10))
	var entero := _peloton(sim, 1, Vector2(50, 24))
	var tanque := sim.crear_unidad(TANQUE, 1, Vector2(50, 40))
	for i in range(2, 5):
		sim.unidad(deshecho[i]).vida = 0.0
		sim.unidad(deshecho[i]).sin_remedio = true
	sim.avanzar()
	tanque.vida = TANQUE.vida * 0.2
	for id: int in [deshecho[0], deshecho[1], entero[0], tanque.id]:
		sim.unidad(id).bajo_fuego_en = sim.tick
	for salva: bool in [false, true]:
		var comandante := Comandante.new(1, sim.mapa, 1, INTERIOR, load("res://datos/dificultades/normal.tres").duplicate())
		comandante.dificultad.salva = salva
		comandante.fase = Comandante.Fase.ASALTO
		comandante._blanco = sim.nucleo(0).centro()
		comandante._grupo = deshecho.slice(0, 2) + entero + PackedInt32Array([tanque.id])
		comandante._tamano_inicial = comandante._grupo.size()
		sim.tick -= sim.tick % (2 * Simulacion.TICKS_POR_SEGUNDO)
		comandante.avanzar(sim)
		sim.avanzar()
		verificar_igual([Repliegue.va(sim.unidad(deshecho[0])), Repliegue.va(sim.unidad(deshecho[1])), Repliegue.va(tanque)], [salva, salva, salva], "salva: %s" % salva)
		verificar(not Repliegue.va(sim.unidad(entero[0])), "el que está entero sigue peleando")
		verificar_igual(comandante._grupo.has(tanque.id), not salva, "y ya no cuenta para el asalto")


func prueba_el_parte_dice_en_que_anda_el_enemigo() -> void:
	var sim := _campo()
	var parte := ParteFrente.new()
	arbol.root.add_child(parte)
	var avisos: PackedStringArray = []
	parte.aviso.connect(func(texto: String, _urge: bool) -> void: avisos.append(texto))
	parte.actualizar(sim, null)
	verificar(not parte.visible, "sin comandante no hay parte")
	var comandante := Comandante.new(1, sim.mapa, 1, INTERIOR, load("res://datos/dificultades/normal.tres"))
	parte.actualizar(sim, comandante)
	verificar(parte.visible and parte.titulo.text == "FRENTE EN CALMA" and parte.detalle.text.contains("7:00"), parte.detalle.text)
	verificar_igual(parte.donde(), Vector2.INF, "todavía no hay nada que ver")
	sim.tick = comandante._proximo_asalto - 100
	parte.actualizar(sim, comandante)
	verificar(parte.detalle.text.contains("0:30"), "se redondea: %s" % parte.detalle.text)
	sim.tick = comandante._proximo_asalto
	parte.actualizar(sim, comandante)
	verificar_igual(parte.titulo.text, "SE PREPARAN", "ya les toca y todavía juntan gente")
	verificar(avisos.is_empty(), "mientras no salgan, no interrumpe")
	comandante._cambiar_fase(sim, Comandante.Fase.REUNION)
	for i in 3:
		parte.actualizar(sim, comandante)
	verificar_igual([parte.titulo.text, avisos.size()], ["SE CONCENTRAN", 1], "avisa una vez")
	verificar(parte.donde() != Vector2.INF, "y lleva a donde se juntan")
	comandante._cambiar_fase(sim, Comandante.Fase.ASALTO)
	comandante._blanco = sim.nucleo(0).centro()
	comandante._grupo = [1, 2, 3, 4, 5, 6, 7, 8, 9]
	parte.actualizar(sim, comandante)
	verificar(parte.titulo.text == "OFENSIVA ENEMIGA" and parte.detalle.text.contains("unos 10"), parte.detalle.text)
	comandante.asaltos = 1
	comandante._descansar(sim)
	parte.actualizar(sim, comandante)
	verificar_igual([parte.titulo.text, avisos.size()], ["SE RETIRARON", 3], "se acabó")
	verificar(parte.detalle.text.contains("2:30"), "cuánto queda para la otra: %s" % parte.detalle.text)
	parte.free()
