class_name Granadas
extends RefCounted
## Granadas de mano y de humo (DISENO.md, "Órdenes de combate"). Pasan por encima de
## muros y árboles, pero no de una casa. A una casa se le meten por la ventana.
## El vuelo y la explosión son los de cualquier proyectil: ver Combate.

enum { FRAGMENTACION, HUMO }

## Cada cuántos metros revisa que no haya una casa en medio.
const PASO := 0.5
## Segundos que pasa sin disparar mientras la lanza.
const AL_LANZAR := 0.8


static func de(datos: DatosUnidad, cual: int) -> DatosGranada:
	return datos.humo if cual == HUMO else datos.granada


static func lista(sim: Simulacion, unidad: Unidad, cual: int) -> bool:
	return de(unidad.datos, cual) != null and sim.tick >= unidad.lanza_en[cual] and not unidad.sujeta


## Si llega a ese punto desde donde está.
static func alcanza(sim: Simulacion, unidad: Unidad, cual: int, punto: Vector2) -> bool:
	var hasta := _donde_cae(sim, unidad.posicion, punto)
	var lejos := unidad.posicion.distance_to(hasta)
	if lejos > de(unidad.datos, cual).alcance:
		return false
	for i in range(1, ceili(lejos / PASO)):
		if sim.mapa.tipo(Vector2i(unidad.posicion.move_toward(hasta, i * PASO).floor())) == MapaSim.Celda.EDIFICIO:
			return false
	return true


## Hacia una casa o un edificio cae en su fachada: la casa se atraviesa por la ventana.
static func _donde_cae(sim: Simulacion, desde: Vector2, punto: Vector2) -> Vector2:
	var casa := sim.casa_en(punto)
	if casa:
		return casa.fachada(desde)
	for edificio in sim.edificios:
		if edificio.vida > 0.0 and edificio.alcanzada_en(punto):
			return edificio.fachada(desde)
	return punto


## A quién le toca: de los que la tienen lista, a uno que ya llegue y, si no, al más cercano.
static func quien(sim: Simulacion, unidades: Array[Unidad], cual: int, punto: Vector2) -> Unidad:
	var mejor: Unidad = null
	var cerca := INF
	for unidad in unidades:
		if not lista(sim, unidad, cual) or _ya_va(unidad, cual):
			continue
		var lejos := unidad.posicion.distance_to(punto) + (0.0 if alcanza(sim, unidad, cual, punto) else 1000.0)
		if lejos < cerca:
			cerca = lejos
			mejor = unidad
	return mejor


static func _ya_va(unidad: Unidad, cual: int) -> bool:
	return ([unidad.tarea] + unidad.pendientes).any(func(t: Tarea) -> bool:
		return t != null and t.tipo == Orden.Tipo.LANZAR and t.objetivo == cual)


## Una por orden. Quien ya llega la lanza sin dejar lo que hacía; si no, se acerca,
## la lanza y luego sigue con lo suyo.
func mandar(sim: Simulacion, unidades: Array[Unidad], cual: int, punto: Vector2, encadenar: bool) -> void:
	var elegido := quien(sim, unidades, cual, punto)
	if elegido == null:
		return
	if encadenar and elegido.tarea:
		sim.asignar(elegido, Tarea.new(Orden.Tipo.LANZAR, punto, cual), true)
		return
	if alcanza(sim, elegido, cual, punto):
		_lanzar(sim, elegido, cual, punto)
		return
	elegido.patrulla = 0
	var seguir: Array[Tarea] = []
	if elegido.tarea:
		elegido.tarea.desviada = false
		elegido.tarea.buscando = false
		seguir.append(elegido.tarea)
	seguir.append_array(elegido.pendientes)
	var ida := Tarea.new(Orden.Tipo.LANZAR, punto, cual)
	ida.frente = elegido.frente
	sim.asignar(elegido, ida, false)
	elegido.pendientes = seguir


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.tarea == null or unidad.tarea.tipo != Orden.Tipo.LANZAR:
			continue
		var tarea := unidad.tarea
		if alcanza(sim, unidad, tarea.objetivo, tarea.destino):
			if lista(sim, unidad, tarea.objetivo):
				_lanzar(sim, unidad, tarea.objetivo, tarea.destino)
			_terminar(sim, unidad)
		elif not unidad.se_mueve():
			if tarea.buscando:
				# Ya lo intentó: no hay por dónde acercarse más.
				_terminar(sim, unidad)
				continue
			tarea.buscando = true
			sim.acercar(unidad, tarea.destino)
	if not sim.humos.is_empty() and sim.humos.any(func(h: Dictionary) -> bool: return h.hasta <= sim.tick):
		sim.humos = sim.humos.filter(func(h: Dictionary) -> bool: return h.hasta > sim.tick)
		tapar(sim)


func _terminar(sim: Simulacion, unidad: Unidad) -> void:
	sim.movimiento.detener(unidad)
	unidad.tarea.destino = unidad.posicion
	sim.terminar_tarea(unidad)


func _lanzar(sim: Simulacion, unidad: Unidad, cual: int, punto: Vector2) -> void:
	var datos := de(unidad.datos, cual)
	unidad.lanza_en[cual] = sim.tick + roundi(datos.recarga * Simulacion.TICKS_POR_SEGUNDO)
	unidad.listo_en = maxi(unidad.listo_en, sim.tick + roundi(AL_LANZAR * Simulacion.TICKS_POR_SEGUNDO))
	var hasta := _donde_cae(sim, unidad.posicion, punto)
	var casa := sim.casa_en(punto)
	var llega := sim.tick + ceili((unidad.posicion.distance_to(hasta) / datos.velocidad + datos.mecha)
		* Simulacion.TICKS_POR_SEGUNDO)
	sim.anotar({tipo = Simulacion.Evento.LANZA, id = unidad.id, bando = unidad.bando, desde = unidad.posicion,
		hasta = hasta, llega = llega, radio = datos.radio, humo = datos.humo > 0.0})
	sim.combate.lanzar_a_mano({objetivo = 0, dano = 0.0, dano_casa = datos.dano * datos.contra_casas, acierta = false,
		hasta = hasta, en_cobertura = false, autor = unidad.id, bando = unidad.bando, supresion = datos.supresion,
		proyectil = true, llega = llega, humo = datos.humo, radio_humo = datos.radio,
		explosion = {radio = datos.radio, dano = datos.dano, contra_vehiculos = datos.contra_vehiculos,
			contra_casas = datos.contra_casas, contra_edificios = datos.contra_edificios, de_arriba = true,
			desde = unidad.posicion, dentro = casa.id if casa else 0, a_mano = true}})


## Cayó una de humo.
func soltar(sim: Simulacion, lugar: Vector2, radio: float, segundos: float) -> void:
	sim.humos.append({lugar = lugar, radio = radio, desde = sim.tick,
		hasta = sim.tick + roundi(segundos * Simulacion.TICKS_POR_SEGUNDO)})
	sim.anotar({tipo = Simulacion.Evento.HUMO, lugar = lugar})
	tapar(sim)


## Le dice al mapa por dónde no se ve.
static func tapar(sim: Simulacion) -> void:
	var nubes: PackedVector3Array = []
	for humo in sim.humos:
		nubes.append(Vector3(humo.lugar.x, humo.lugar.y, humo.radio))
	sim.mapa.humos = nubes
