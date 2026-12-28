class_name IASoldado
extends RefCounted
## Lo que un soldado hace por iniciativa propia: ponerse a cubierto.
##
## Contrato de obediencia (DISENO.md, sección 7):
## - Con orden de mover no decide nada: camina hasta llegar.
## - Nunca se aleja más de RADIO metros del punto que le ordenaron cuidar.
##   Por un herido o por quien se rindió puede ir más lejos, y vuelve: ver Sanidad,
##   Rescate y Cautivos. También para pelear junto a otro o ponerse a salvo: ver Iniciativa.
## - Al avanzar o atacar puede cubrirse mientras dispara, y luego sigue con la orden.
## - Con orden de mantener posición no se mueve en absoluto.
##
## Elige por puntos: cuánto lo protege cada sitio de quienes ve, si desde ahí
## puede disparar y cuánto tendría que caminar al descubierto.

const RADIO := 4.0
const TICKS_ENTRE_DECISIONES := Simulacion.TICKS_POR_SEGUNDO
const PUNTOS_PROTECCION := 100.0
const PUNTOS_POR_TIRAR := 20.0
const COSTO_POR_METRO := 3.0
## Cuántos puntos mejor debe ser otro sitio para que valga la pena levantarse.
const MEJORA_MINIMA := 12.0
## Solo cuentan los enemigos visibles más próximos.
const AMENAZAS := 4
const DISTANCIA_AMENAZA := 45.0

## Sitios con cobertura alrededor de cada celda. Se calculan una vez.
var _sitios: Dictionary[Vector2i, PackedVector2Array] = {}
## Celdas donde alguien está o va a estar. Se arma solo en los ticks que hace falta.
var _apartadas: Dictionary[Vector2i, int] = {}
var _tick_apartadas := -1


func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if not unidad.recien_llegada and (sim.tick + unidad.id) % TICKS_ENTRE_DECISIONES != 0:
			continue
		if _puede_elegir(unidad):
			_elegir(sim, unidad)
		unidad.recien_llegada = false


## El mapa cambió: lo que se sabía de las coberturas ya no vale.
func olvidar_sitios() -> void:
	_sitios.clear()


func _puede_elegir(unidad: Unidad) -> bool:
	if unidad.mantener or unidad.dentro or unidad.datos.es_vehiculo or unidad.atiende or unidad.labora \
			or unidad.arrastra or unidad.va_por or unidad.iniciativa:
		return false
	var tarea := unidad.tarea
	if tarea == null:
		return not unidad.se_mueve()
	match tarea.tipo:
		Orden.Tipo.AVANZAR:
			return unidad.plantada or (tarea.desviada and not unidad.se_mueve())
		Orden.Tipo.ATACAR:
			return unidad.objetivo == tarea.objetivo and not unidad.se_mueve()
	return false


func _elegir(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.tarea and not unidad.tarea.desviada:
		# En pleno avance, el sitio que cuida es donde lo sorprendió el combate.
		unidad.ancla = unidad.donde_pisa()
	var amenazas := _amenazas(sim, unidad)
	if amenazas.is_empty():
		_elegir_sin_amenazas(sim, unidad)
		return
	# Puede ser un edificio, si es lo que le ordenaron atacar.
	var blanco := unidad.objetivo
	if sim.punto_de_mira(blanco, unidad.posicion) == Vector2.INF:
		blanco = amenazas[0].id
	var aqui := _puntos(sim, unidad, unidad.posicion, amenazas)
	if _puede_tirar(sim, unidad, unidad.posicion, blanco):
		aqui += PUNTOS_POR_TIRAR
	var opciones: Array[Array] = []
	for sitio in _libres(sim, unidad):
		opciones.append([_puntos(sim, unidad, sitio, amenazas), sitio])
	opciones.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] < b[1] if a[0] == b[0] else a[0] > b[0])
	var mejor := aqui + MEJORA_MINIMA
	var elegido := Vector2.INF
	for opcion in opciones:
		# Ordenadas de mayor a menor: ni disparando desde ahí ganaría ya ninguna.
		if opcion[0] + PUNTOS_POR_TIRAR <= mejor:
			break
		var tira := _puede_tirar(sim, unidad, opcion[1], blanco)
		# Con una orden de combate no vale esconderse donde no se puede combatir.
		if unidad.tarea and not tira:
			continue
		var total: float = opcion[0] + (PUNTOS_POR_TIRAR if tira else 0.0)
		if total > mejor:
			mejor = total
			elegido = opcion[1]
	if elegido == Vector2.INF:
		unidad.motivo = "Se queda: aquí %.0f puntos, no hay nada mejor" % aqui
	else:
		_ir(sim, unidad, elegido)
		unidad.motivo = "Se cubre: %.0f puntos contra %.0f" % [mejor, aqui]


## Recién llegado y sin enemigos a la vista: se cubre mirando hacia donde iba.
func _elegir_sin_amenazas(sim: Simulacion, unidad: Unidad) -> void:
	if not unidad.recien_llegada:
		return
	# Si le ordenaron cuidar un lado, o le avisaron que vienen por ahí, no le basta cualquier muro.
	var avisado := sim.tick < unidad.alerta_hasta
	var hacia := unidad.frente
	if hacia == Vector2.ZERO:
		hacia = unidad.alerta if avisado else unidad.mirando
	var mejor := 0.0
	if unidad.frente != Vector2.ZERO or avisado:
		mejor = abrigo(sim.mapa, Vector2i(unidad.posicion.floor()), hacia) * PUNTOS_PROTECCION
	elif sim.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())):
		unidad.motivo = "Se queda: ya está junto a una cobertura"
		return
	var elegido := Vector2.INF
	for sitio in _libres(sim, unidad):
		var total := abrigo(sim.mapa, Vector2i(sitio), hacia) * PUNTOS_PROTECCION \
			- COSTO_POR_METRO * unidad.posicion.distance_to(sitio)
		if total > mejor:
			mejor = total
			elegido = sitio
	if elegido == Vector2.INF:
		unidad.motivo = "Se queda: no hay cobertura a menos de %.0f m" % RADIO
	else:
		_ir(sim, unidad, elegido)
		unidad.motivo = "Se cubre por si acaso: %.0f puntos" % mejor


## Lo que tapa ese sitio de quien venga por ese lado. Lo que tapa otros vale la mitad.
static func abrigo(mapa: MapaSim, celda: Vector2i, hacia: Vector2) -> float:
	var protege := 0.0
	for lado in 4:
		var nivel := MapaSim.PROTECCION[mapa.cobertura(celda, lado)]
		protege = maxf(protege, nivel if hacia.dot(MapaSim.LADOS[lado]) >= MapaSim.ANGULO_CUBIERTO else nivel / 2.0)
	return protege


func _ir(sim: Simulacion, unidad: Unidad, sitio: Vector2) -> void:
	_apartadas[Vector2i(sitio)] = unidad.id
	unidad.plantada = false
	if unidad.tarea:
		unidad.tarea.desviada = true
	sim.movimiento.ir_a(unidad, sitio)


func _puntos(sim: Simulacion, unidad: Unidad, sitio: Vector2, amenazas: Array[Unidad]) -> float:
	var suma := 0.0
	var pesos := 0.0
	for amenaza in amenazas:
		# Preocupa más el que está cerca y el que le apunta a él.
		var peso := 1.0 / (5.0 + unidad.posicion.distance_to(amenaza.posicion))
		if amenaza.objetivo == unidad.id:
			peso *= 2.0
		suma += peso * sim.mapa.proteccion(sitio, amenaza.posicion)
		pesos += peso
	return PUNTOS_PROTECCION * suma / pesos \
		- COSTO_POR_METRO * unidad.posicion.distance_to(sitio)


func _puede_tirar(sim: Simulacion, unidad: Unidad, sitio: Vector2, blanco: int) -> bool:
	var punto := sim.punto_de_mira(blanco, sitio)
	return Combate.a_distancia(unidad, sitio, punto) \
		and (unidad.datos.arma.indirecta or sim.mapa.vista_libre(sitio, punto))


## Los enemigos visibles más cercanos, del más próximo al más lejano.
func _amenazas(sim: Simulacion, unidad: Unidad) -> Array[Unidad]:
	var orden: PackedInt64Array = []
	for i in sim.unidades.size():
		var otra := sim.unidades[i]
		# De lo que cae de arriba no protege ningún muro.
		if otra.bando == unidad.bando or not sim.es_visible(otra) or otra.datos.arma.indirecta:
			continue
		var distancia := unidad.posicion.distance_to(otra.posicion)
		# De un tirador también se cubren cuando los alcanza desde más lejos.
		if distancia <= maxf(DISTANCIA_AMENAZA, otra.datos.arma.alcance):
			orden.append((int(distancia * 1000000.0) << 16) | i)
	orden.sort()
	var cercanas: Array[Unidad] = []
	for numero in orden.slice(0, AMENAZAS):
		cercanas.append(sim.unidades[numero & 0xFFFF])
	return cercanas


## Sitios con cobertura a su alcance que nadie ocupa ni va a ocupar.
func _libres(sim: Simulacion, unidad: Unidad) -> PackedVector2Array:
	if _tick_apartadas != sim.tick:
		_tick_apartadas = sim.tick
		_apartadas.clear()
		for otra in sim.unidades:
			if otra.dentro:
				continue
			_apartadas[Vector2i(otra.posicion.floor())] = otra.id
			_apartadas[Vector2i(otra.destino_final().floor())] = otra.id
			if otra.datos.es_vehiculo:
				var bajo_el: Dictionary[Vector2i, bool] = {}
				Formacion.reservar(otra.destino_final(), bajo_el, otra.datos.radio)
				for celda_ocupada in bajo_el:
					_apartadas[celda_ocupada] = otra.id
		# Nadie se queda parado sobre los costales ni en el alambre.
		for defensa in sim.defensas:
			if defensa.datos.freno < 1.0:
				for celda_ocupada in defensa.celdas():
					_apartadas[celda_ocupada] = 0
	var celda := Vector2i(unidad.ancla.floor())
	if not _sitios.has(celda):
		_sitios[celda] = _buscar_sitios(sim.mapa, celda)
	var libres: PackedVector2Array = []
	# Si lo mandaron a un punto de suministro, cubrirse no debe sacarlo de él.
	var punto := sim.economia.punto_en(unidad.ancla)
	for sitio in _sitios[celda]:
		if sitio.distance_to(unidad.ancla) <= RADIO and (punto == null or punto.contiene(sitio)) \
				and _apartadas.get(Vector2i(sitio), unidad.id) == unidad.id:
			libres.append(sitio)
	return libres


## Avanza de celda en celda sin salirse del radio: un sitio al otro lado de un
## muro, al que solo se llega dando un rodeo largo, no cuenta como cercano.
func _buscar_sitios(mapa: MapaSim, centro: Vector2i) -> PackedVector2Array:
	var hallados: PackedVector2Array = []
	var vistas: Dictionary[Vector2i, bool] = {centro: true}
	var cola: Array[Vector2i] = [centro]
	while not cola.is_empty():
		var celda: Vector2i = cola.pop_front()
		if mapa.mejor_cobertura(celda):
			hallados.append(Vector2(celda) + Vector2(0.5, 0.5))
		for lado in MapaSim.LADOS:
			var vecina := celda + lado
			if not vistas.has(vecina) and mapa.es_transitable(vecina) \
					and Vector2(vecina - centro).length() <= RADIO + 1.0:
				vistas[vecina] = true
				cola.append(vecina)
	return hallados
