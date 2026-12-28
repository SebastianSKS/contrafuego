class_name LetrerosMapa
extends Control
## Lo que pasa, escrito donde pasa: ganancias, capturas y bajas que suben y se borran, y
## globos con lo que dicen los soldados propios. No decide nada ni toca la simulación.

const DURACION := 2.4
## Metros que sube un letrero antes de borrarse.
const SUBIDA := 2.6
const TAMANO := 17
const TAMANO_FRASE := 15
const COLOR_GANANCIA := Color(0.68, 0.78, 0.54)
const COLOR_MALO := Color(0.88, 0.4, 0.3)
const COLOR_NEUTRO := Color(0.9, 0.87, 0.78)
const COLOR_ASCENSO := Color(0.86, 0.7, 0.34)
const COLOR_GLOBO := Color(0.045, 0.045, 0.043, 0.88)
const COLOR_TEXTO := Color(0.88, 0.87, 0.82)
const DURACION_FRASE := 2.6
const FRASES_A_LA_VEZ := 3
## Segundos entre una frase y otra, y lo que calla quien acaba de hablar.
const PAUSA := 1.6
const SILENCIO := 14.0
## Segundos sin que nadie diga nada antes de que alguien platique.
const CALMA := 35.0
## Lo que tarda en contestarle el compañero.
const CONTESTA := 0.9
## Con la cámara más lejos que esto, los globos taparían el mapa.
const ZOOM_MAXIMO := 58.0
## Segundos entre un vistazo y otro a quién está en apuros.
const VISTAZO := 0.5

static var con_frases := true

## {lugar, texto, color, edad}
var _letreros: Array[Dictionary] = []
## {id, texto, edad}
var _globos: Array[Dictionary] = []
## Lo que alguien está por contestar: {id, tema, en}, en segundos de _reloj.
var _por_contestar: Array[Dictionary] = []
var _hablo_en: Dictionary[int, float] = {}
var _reloj := 0.0
var _ultima := -INF
var _falta := VISTAZO
## En qué apuro estaba cada quien en el último vistazo, para decirlo una vez y no siempre.
var _apuros: Dictionary[int, StringName] = {}
var _vistos: Dictionary[int, bool] = {}
var _camara: CamaraRts
var _simulacion: Simulacion
var _fraccion := 0.0


func preparar(simulacion: Simulacion, camara: CamaraRts) -> void:
	_simulacion = simulacion
	_camara = camara


func poner(lugar: Vector2, texto: String, color := COLOR_NEUTRO) -> void:
	# Dos en el mismo sitio y a la vez se encimarían: el nuevo empieza más abajo.
	var encima := 0
	for letrero in _letreros:
		encima += int(letrero.lugar.distance_to(lugar) < 2.0 and letrero.edad < 0.7)
	_letreros.append({lugar = lugar, texto = texto, color = color, edad = -0.45 * encima})


## Lo dice esa unidad si es propia, está a la vista y no habló hace poco. Devuelve si lo dijo.
func decir(id: int, tema: StringName) -> bool:
	var opciones: Array = Frases.TODAS[tema]
	return decir_esto(id, opciones[randi() % opciones.size()])


func decir_esto(id: int, texto: String) -> bool:
	var quien := _simulacion.unidad(id)
	if not con_frases or quien == null or quien.bando != ControlOrdenes.BANDO or quien.datos.es_vehiculo \
			or _globos.size() >= FRASES_A_LA_VEZ or _reloj - _ultima < PAUSA \
			or _reloj - _hablo_en.get(id, -INF) < SILENCIO or not _a_la_vista(quien.posicion):
		return false
	_globos.append({id = id, texto = texto, edad = 0.0})
	_hablo_en[id] = _reloj
	_ultima = _reloj
	return true


## Uno grita y otro le responde. La respuesta no espera su turno: sola no se entendería.
func _conversar(voz: Dictionary) -> void:
	var dijo := decir(voz.id, &"cubranme") if voz.clase == Voces.CUBRANME \
		else decir_esto(voz.id, Frases.contacto(voz.hacia, voz.cuantos, voz.blindado))
	if dijo and voz.contesta:
		_por_contestar.append({id = voz.contesta, tema = &"te_cubro" if voz.clase == Voces.CUBRANME else &"enterado", en = _reloj + CONTESTA})


func _contestar() -> void:
	for respuesta in _por_contestar:
		var quien := _simulacion.unidad(respuesta.id)
		if _reloj >= respuesta.en and quien and not quien.datos.es_vehiculo and _a_la_vista(quien.posicion):
			var opciones: Array = Frases.TODAS[respuesta.tema]
			_globos.append({id = respuesta.id, texto = opciones[randi() % opciones.size()], edad = 0.0})
			_hablo_en[respuesta.id] = _reloj
			_ultima = _reloj
	_por_contestar = _por_contestar.filter(func(r: Dictionary) -> bool: return _reloj < r.en)


## Lo dice el propio más próximo a ese lugar.
func decir_cerca(lugar: Vector2, tema: StringName, radio := 14.0, excepto := 0) -> bool:
	var mejor := 0
	var cerca := radio
	for unidad in _simulacion.unidades:
		var lejos := unidad.posicion.distance_to(lugar)
		if unidad.bando == ControlOrdenes.BANDO and unidad.id != excepto and not unidad.datos.es_vehiculo and lejos < cerca:
			cerca = lejos
			mejor = unidad.id
	return mejor != 0 and decir(mejor, tema)


func textos() -> PackedStringArray:
	return PackedStringArray(_letreros.map(func(l: Dictionary) -> String: return l.texto))


func frases() -> PackedStringArray:
	return PackedStringArray(_globos.map(func(g: Dictionary) -> String: return g.texto))


func atender(evento: Dictionary) -> void:
	match evento.tipo:
		Simulacion.Evento.ENTREGA:
			if evento.bando == ControlOrdenes.BANDO:
				poner(_simulacion.unidad(evento.id).posicion, "+%d" % evento.cantidad, COLOR_GANANCIA)
		Simulacion.Evento.CAPTURA:
			var lugar := _simulacion.economia.puntos[evento.punto].lugar
			if evento.bando == ControlOrdenes.BANDO:
				poner(lugar, "Tomado", COLOR_GANANCIA)
				decir_cerca(lugar, &"captura", PuntoSuministro.RADIO)
			elif evento.bando == ControlOrdenes.RIVAL:
				poner(lugar, "Lo tomó el enemigo", COLOR_MALO)
			else:
				poner(lugar, "Sin dueño")
		Simulacion.Evento.HERIDO:
			if evento.bando == ControlOrdenes.BANDO:
				poner(evento.lugar, "Herido", COLOR_MALO)
				decir_cerca(evento.lugar, &"herido", 14.0, evento.id)
			elif _se_ve(evento.lugar):
				decir_cerca(evento.lugar, &"baja_enemiga", 40.0)
		Simulacion.Evento.BAJA:
			if evento.bando == ControlOrdenes.BANDO:
				poner(evento.lugar, "Destruido" if evento.vehiculo else "Murió", COLOR_MALO)
				if not evento.vehiculo:
					decir_cerca(evento.lugar, &"muerto")
		Simulacion.Evento.SALVADO:
			if evento.bando == ControlOrdenes.BANDO:
				poner(evento.lugar, "A salvo", COLOR_GANANCIA)
				decir(evento.id, &"salvado")
		Simulacion.Evento.ASCENSO:
			var quien := _simulacion.unidad(evento.id)
			if quien and evento.bando == ControlOrdenes.BANDO:
				poner(quien.posicion, "Ascenso", COLOR_ASCENSO)
				decir(evento.id, &"ascenso")
		Simulacion.Evento.VOZ:
			if evento.bando == ControlOrdenes.BANDO:
				_conversar(evento)
		Simulacion.Evento.LANZA:
			if evento.bando == ControlOrdenes.BANDO:
				decir(evento.id, &"humo" if evento.humo else &"granada")
		Simulacion.Evento.CASA_LIMPIA:
			if evento.bando == ControlOrdenes.BANDO:
				decir_cerca(_simulacion.casa(evento.casa).centro(), &"casa", 16.0)
		Simulacion.Evento.RENDIDO:
			var rendido := _simulacion.rendido(evento.id)
			if rendido and evento.bando != ControlOrdenes.BANDO:
				decir_cerca(rendido.posicion, &"rendido", 40.0)


## Con delta 0, la partida está en pausa y nada se mueve.
func actualizar(fraccion: float, delta: float) -> void:
	_fraccion = fraccion
	var habia := not _letreros.is_empty() or not _globos.is_empty()
	if delta > 0.0:
		_reloj += delta
		for letrero in _letreros:
			letrero.edad += delta
		for globo in _globos:
			globo.edad += delta
		_letreros = _letreros.filter(func(l: Dictionary) -> bool: return l.edad < DURACION)
		_globos = _globos.filter(func(g: Dictionary) -> bool: return g.edad < DURACION_FRASE and _simulacion.unidad(g.id) != null)
		_contestar()
		_falta -= delta
		if _falta <= 0.0:
			_falta = VISTAZO
			_mirar_apuros()
	if habia or not _letreros.is_empty() or not _globos.is_empty():
		queue_redraw()


## Lo que no llega como evento: a quién clavaron, por dónde les tiran y lo que acaban de ver.
func _mirar_apuros() -> void:
	var ahora: Dictionary[int, StringName] = {}
	for unidad in _simulacion.unidades:
		if unidad.bando != ControlOrdenes.BANDO:
			if unidad.datos.blindado and not _vistos.has(unidad.id) and _simulacion.es_visible(unidad):
				_vistos[unidad.id] = decir_cerca(unidad.posicion, &"blindado", 45.0)
			continue
		var apuro := &""
		if Repliegue.va(unidad):
			apuro = &"repliegue"
		elif unidad.esta_suprimida():
			apuro = &"suprimido"
		elif unidad.flanqueada_hasta >= _simulacion.tick:
			apuro = &"flanqueado"
		if apuro:
			ahora[unidad.id] = apuro
			if _apuros.get(unidad.id, &"") != apuro:
				decir(unidad.id, apuro)
	_apuros = ahora
	for dron in _simulacion.drones:
		if dron.bando != ControlOrdenes.BANDO and not _vistos.has(dron.id) and VistaDrones.lo_ve_el_jugador(_simulacion, dron):
			_vistos[dron.id] = decir_cerca(dron.posicion, &"dron", 45.0)
	for nave in _simulacion.aviacion.naves:
		if nave.bando != ControlOrdenes.BANDO and not _vistos.has(nave.id) and VistaAire.la_ve_el_jugador(_simulacion, nave):
			_vistos[nave.id] = decir_cerca(nave.posicion, &"aire", 60.0)
	if _reloj - maxf(_ultima, 0.0) > CALMA:
		var quietos := _simulacion.unidades.filter(func(u: Unidad) -> bool:
			return u.bando == ControlOrdenes.BANDO and not u.camina() and u.objetivo == 0 and not u.datos.es_vehiculo \
				and not EstadoTropa.le_tiran(_simulacion, u) and _a_la_vista(u.posicion))
		if not quietos.is_empty():
			decir(quietos[randi() % quietos.size()].id, &"calma")


func _se_ve(lugar: Vector2) -> bool:
	return _simulacion.unidades.any(func(u: Unidad) -> bool:
		return u.bando == ControlOrdenes.BANDO and u.posicion.distance_to(lugar) <= u.datos.vision)


func _a_la_vista(lugar: Vector2) -> bool:
	return _camara.size <= ZOOM_MAXIMO and get_viewport_rect().has_point(_camara.unproject_position(Vector3(lugar.x, 1.0, lugar.y)))


func _draw() -> void:
	var letra := get_theme_default_font()
	for letrero in _letreros:
		if letrero.edad < 0.0:
			continue
		var avance: float = letrero.edad / DURACION
		var alto := 3.0 + SUBIDA * ease(avance, 0.5)
		var donde := _camara.unproject_position(Vector3(letrero.lugar.x, alto, letrero.lugar.y))
		var ancho := letra.get_string_size(letrero.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO).x
		var ve := 1.0 - smoothstep(0.65, 1.0, avance)
		var esquina := (donde - Vector2(ancho / 2.0, 0.0)).round()
		draw_string_outline(letra, esquina, letrero.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO, 6, Color(0, 0, 0, 0.85 * ve))
		draw_string(letra, esquina, letrero.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO, Color(letrero.color, ve))
	if _camara and _camara.size > ZOOM_MAXIMO:
		return
	for globo in _globos:
		var quien := _simulacion.unidad(globo.id)
		if quien == null:
			continue
		var pies := VistaUnidades.pies_de(_simulacion, quien, _fraccion)
		# Arriba de su barra y sus galones.
		var punta := (_camara.unproject_position(pies + Vector3.UP * (quien.datos.altura + 0.4)) - Vector2(0.0, 22.0)).round()
		var ancho := letra.get_string_size(globo.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FRASE).x
		var ve := minf(smoothstep(0.0, 0.12, globo.edad), 1.0 - smoothstep(DURACION_FRASE - 0.4, DURACION_FRASE, globo.edad))
		var marco := Rect2(punta - Vector2(ancho / 2.0 + 9.0, 31.0), Vector2(ancho + 18.0, 25.0))
		var fondo := Color(COLOR_GLOBO, COLOR_GLOBO.a * ve)
		draw_rect(marco, fondo)
		draw_colored_polygon([punta - Vector2(6.0, 6.0), punta + Vector2(6.0, -6.0), punta], fondo)
		draw_string(letra, marco.position + Vector2(9.0, 18.0), globo.texto, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_FRASE, Color(COLOR_TEXTO, ve))
