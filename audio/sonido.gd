class_name Sonido
extends Node3D
## Reproduce los sonidos a partir de los eventos de la simulación. Solo lee.
## Los enemigos que el jugador no ve no suenan: el oído no delata lo que la niebla esconde.
## Los archivos salen de herramientas/sonido/preparar.py.

## Un sonido empezó de verdad. No sale si no cupo o quedó muy lejos.
signal sono(nombre: StringName)

## Los cortos van en .wav, que empieza sin costo; los continuos, en .ogg.
const CARPETA := "res://arte/sonido/%s_%d.%s"
const BUS_TODO := &"Master"
const BUS_MUNDO := &"Mundo"
const BUS_INTERFAZ := &"Interfaz"
## Niveles por los que pasa la tecla de volumen.
const VOLUMENES: Array[float] = [1.0, 0.6, 0.3, 0.0]
const VOCES := 36
const VOCES_INTERFAZ := 5
## Motores, drones e incendios que se oyen a la vez: los más cercanos.
const CONTINUOS := 8
## Metros a los que un sonido pierde la mitad de su fuerza y a los que ya no se oye.
const CERCANIA := 16.0
const ALCANCE := 95.0
const TONO_AL_AZAR := 0.07
## Segundos que un motor tarda en aparecer o apagarse.
const FUNDIDO := 0.4
## Segundos antes de caer en que se oye venir una granada.
const AVISO_SILBIDO := 1.3
const PAUSA_ALARMA := 15.0
const PAUSA_OBRA := 0.75
## Lo que se oye de la guerra de los demás: segundos, al menos y a lo más, entre uno y otro, y a
## cuántos metros. No son de nadie del mapa.
const LEJOS: Dictionary[StringName, Array] = {
	&"retumbo": [9.0, 32.0, 62.0, 84.0], &"rafaga_lejos": [14.0, 55.0, 60.0, 84.0], &"crujido": [16.0, 50.0, 14.0, 34.0]}
## Velocidad con la que un motor suena a todo lo que da.
const MOTOR_A_FONDO := 7.0

## Por nombre: [decibeles, cuántos a la vez, milisegundos entre uno y otro]. Los topes
## evitan que cien soldados disparando sean un solo ruido.
## Los fuegos del suelo no tienen id: se les da uno lejos de los demás.
const ID_DE_FUEGO := -1000000
const CATALOGO: Dictionary[StringName, Array] = {
	&"fusil": [-9.0, 6, 40], &"carabina": [-8.0, 3, 40], &"ametralladora": [-10.0, 5, 45],
	&"ametralladora_pesada": [-7.0, 4, 60], &"precision": [-1.0, 3, 60], &"pistola": [-10.0, 3, 50],
	&"cohete": [-2.0, 4, 60], &"canon": [2.0, 4, 60], &"mortero": [-2.0, 4, 60], &"obus": [3.0, 3, 80],
	&"salva": [-5.0, 7, 90], &"misil": [-2.5, 3, 80],
	&"silbido": [-8.0, 3, 150], &"lanza": [-9.0, 3, 80], &"humo": [-6.0, 3, 120],
	&"explosion_chica": [-1.0, 5, 50], &"explosion": [2.0, 5, 50], &"explosion_grande": [4.0, 3, 100],
	&"derrumbe": [3.0, 3, 150], &"rotura": [-3.0, 4, 80], &"arbol": [-5.0, 3, 80],
	&"bala": [-15.0, 5, 45], &"rebote": [-15.0, 4, 60], &"caida": [-7.0, 3, 80], &"chatarra": [-5.0, 3, 80],
	&"obra": [-13.0, 3, 150], &"puerta": [-7.0, 2, 90],
	&"motor_ligero": [-14.0, CONTINUOS, 0], &"motor_pesado": [-12.0, CONTINUOS, 0],
	&"motor_oruga": [-9.0, CONTINUOS, 0], &"dron": [-17.0, CONTINUOS, 0], &"avion": [-2.0, CONTINUOS, 0], &"helicoptero": [-6.0, CONTINUOS, 0], &"fuego": [-13.0, CONTINUOS, 0],
	&"viento": [-22.0, 1, 0], &"lluvia": [-22.0, 1, 0],
	&"retumbo": [1.0, 2, 900], &"rafaga_lejos": [-9.0, 2, 500], &"crujido": [-13.0, 1, 1500],
	&"recluta": [-14.0, 1, 400], &"orden": [-13.0, 1, 70], &"eleccion": [-17.0, 1, 60], &"negado": [-14.0, 1, 250],
	&"radio_pide": [-14.0, 1, 2600], &"radio_contesta": [-16.0, 1, 2600],
	&"listo": [-13.0, 1, 300], &"captura": [-10.0, 1, 300], &"perdido": [-10.0, 1, 300],
	&"suministros": [-15.0, 1, 300], &"alarma": [-8.0, 1, 1000], &"victoria": [-6.0, 1, 0], &"derrota": [-6.0, 1, 0],
}

static var _grabaciones: Dictionary[StringName, Array] = {}
static var _volumenes: Dictionary[StringName, float] = {}

var _voces: Array[AudioStreamPlayer3D] = []
var _voces_interfaz: Array[AudioStreamPlayer] = []
var _continuos: Array[AudioStreamPlayer3D] = []
## Por voz: qué está tocando.
var _tocando: Dictionary[Node, StringName] = {}
## Último milisegundo en que sonó cada uno.
var _momentos: Dictionary[StringName, int] = {}
## Id de lo que suena sin parar y la voz que lo lleva.
var _fuentes: Dictionary[int, AudioStreamPlayer3D] = {}
## Granadas en el aire: {lugar, tick}.
var _por_caer: Array[Dictionary] = []
var _oido := AudioListener3D.new()
var _viento := AudioStreamPlayer.new()
var _lluvia := AudioStreamPlayer.new()
## Segundos que faltan para que se oiga cada cosa de LEJOS.
var _faltan: Dictionary[StringName, float] = {}
var _azar := RandomNumberGenerator.new()
var _pausado := false
var _ordeno := false
var _se_quejo := false
var _desde_la_alarma := PAUSA_ALARMA
var _desde_la_obra := 0.0
## El soldado propio más nuevo que ya se conoce.
var _ultimo_id := -1


func _ready() -> void:
	add_child(_oido)
	_oido.make_current()
	for i in VOCES:
		_voces.append(_crear_voz())
	for i in CONTINUOS:
		_continuos.append(_crear_voz())
	for i in VOCES_INTERFAZ:
		var voz := AudioStreamPlayer.new()
		voz.bus = BUS_INTERFAZ
		add_child(voz)
		_voces_interfaz.append(voz)
	for par: Array in [[_viento, &"viento"], [_lluvia, &"lluvia"]]:
		par[0].bus = BUS_MUNDO
		par[0].stream = grabaciones(par[1])[0]
		par[0].volume_db = CATALOGO[par[1]][0]
		add_child(par[0])
	_viento.play()
	for nombre in LEJOS:
		_faltan[nombre] = _azar.randf_range(LEJOS[nombre][0], LEJOS[nombre][1])


## Al salir se calla todo, para no dejar sonidos a medias.
func _exit_tree() -> void:
	for voz: Node in _voces + _continuos + _voces_interfaz + [_viento, _lluvia]:
		voz.stop()


func _crear_voz() -> AudioStreamPlayer3D:
	var voz := AudioStreamPlayer3D.new()
	voz.bus = BUS_MUNDO
	voz.unit_size = CERCANIA
	voz.max_distance = ALCANCE
	voz.panning_strength = 0.7
	# No hay zonas con su propio eco: que no las busque.
	voz.area_mask = 0
	# De lejos se apaga lo agudo, pero sin volverlo todo sordo.
	voz.attenuation_filter_cutoff_hz = 9000.0
	voz.attenuation_filter_db = -14.0
	add_child(voz)
	return voz


## Las variantes de un sonido. Las que suenan sin parar ya vienen con su vuelta.
static func grabaciones(nombre: StringName) -> Array:
	if not _grabaciones.has(nombre):
		var halladas := []
		var tipo := "ogg" if es_continuo(nombre) else "wav"
		while ResourceLoader.exists(CARPETA % [nombre, halladas.size() + 1, tipo]):
			var onda: AudioStream = load(CARPETA % [nombre, halladas.size() + 1, tipo])
			if onda is AudioStreamOggVorbis:
				onda.loop = true
			halladas.append(onda)
		_grabaciones[nombre] = halladas
	return _grabaciones[nombre]


static func es_continuo(nombre: StringName) -> bool:
	return nombre.begins_with("motor_") or nombre in [&"dron", &"fuego", &"viento", &"lluvia", &"avion", &"helicoptero"]


## El viento sopla según el clima, y llueve si hay gotas.
func poner_clima(clima: DatosClima) -> void:
	_viento.volume_db = CATALOGO[&"viento"][0] + clampf((clima.viento.length() - 0.42) * 9.0, -4.0, 5.0)
	if clima.gotas > 0 and not _lluvia.playing:
		_lluvia.play()
	elif clima.gotas == 0:
		_lluvia.stop()


# --- Volumen ---

## Entre 0 y 1: de todo, del mundo o de la interfaz.
static func volumen(bus := BUS_TODO) -> float:
	return _volumenes.get(bus, 1.0)


## Al abrir el juego: los que el jugador dejó la última vez.
static func leer_volumenes() -> void:
	for bus: StringName in [BUS_TODO, BUS_MUNDO, BUS_INTERFAZ]:
		_aplicar_volumen(bus, clampf(Ajustes.leer("sonido", _nombre_en_ajustes(bus), 1.0), 0.0, 1.0))


## Pasa al siguiente nivel y lo recuerda para la próxima vez. Devuelve el nuevo.
static func cambiar_volumen() -> float:
	# Desde uno intermedio, baja al siguiente. Desde el silencio, vuelve al máximo.
	var menores := VOLUMENES.filter(func(nivel: float) -> bool: return nivel < volumen() - 0.01)
	poner_volumen(menores[0] if menores else VOLUMENES[0])
	return volumen()


static func poner_volumen(nuevo: float, bus := BUS_TODO) -> void:
	_aplicar_volumen(bus, nuevo)
	Ajustes.poner("sonido", _nombre_en_ajustes(bus), nuevo)


static func _aplicar_volumen(bus: StringName, nuevo: float) -> void:
	_volumenes[bus] = nuevo
	var indice := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(indice, nuevo)
	AudioServer.set_bus_mute(indice, nuevo == 0.0)


static func _nombre_en_ajustes(bus: StringName) -> String:
	return "volumen" if bus == BUS_TODO else "volumen_" + bus.to_lower()


## Calla el mundo sin perder dónde iba. La interfaz sigue sonando.
func pausar(si: bool) -> void:
	_pausado = si
	for voz: AudioStreamPlayer3D in _voces + _continuos:
		voz.stream_paused = si
	_viento.stream_paused = si
	_lluvia.stream_paused = si


# --- Tocar ---

## En un lugar del mapa. Con todas las voces de ese sonido ocupadas, le quita la suya
## al más lejano, si este queda más cerca.
func tocar(nombre: StringName, lugar: Vector2, altura := 1.0) -> bool:
	var donde := Vector3(lugar.x, altura, lugar.y)
	var lejos := donde.distance_squared_to(_oido.position)
	if _pausado or lejos > ALCANCE * ALCANCE or _muy_seguido(nombre):
		return false
	var libre: AudioStreamPlayer3D
	var peor: AudioStreamPlayer3D
	var cuantos := 0
	for voz in _voces:
		if not voz.playing:
			libre = voz
			continue
		var igual: bool = _tocando.get(voz) == nombre
		cuantos += int(igual)
		if igual and (peor == null or voz.position.distance_squared_to(_oido.position)
				> peor.position.distance_squared_to(_oido.position)):
			peor = voz
	if cuantos >= CATALOGO[nombre][1] or libre == null:
		if peor == null or peor.position.distance_squared_to(_oido.position) <= lejos:
			return false
		libre = peor
	libre.position = donde
	_empezar(libre, nombre)
	return true


## Sin lugar: avisos y clics.
func tocar_interfaz(nombre: StringName) -> bool:
	if _muy_seguido(nombre):
		return false
	for voz in _voces_interfaz:
		if not voz.playing:
			_empezar(voz, nombre)
			return true
	return false


func _muy_seguido(nombre: StringName) -> bool:
	return Time.get_ticks_msec() - _momentos.get(nombre, -100000) < CATALOGO[nombre][2]


func _empezar(voz: Node, nombre: StringName) -> void:
	var opciones := grabaciones(nombre)
	voz.stream = opciones[_azar.randi() % opciones.size()]
	voz.volume_db = CATALOGO[nombre][0]
	voz.pitch_scale = 1.0 if voz is AudioStreamPlayer else _azar.randf_range(1.0 - TONO_AL_AZAR, 1.0 + TONO_AL_AZAR)
	voz.play()
	_tocando[voz] = nombre
	_momentos[nombre] = Time.get_ticks_msec()
	sono.emit(nombre)


## Cuántas voces lleva ocupadas ese sonido.
func sonando(nombre: StringName) -> int:
	return _tocando.keys().filter(func(voz: Node) -> bool: return voz.playing and _tocando[voz] == nombre).size()


# --- Lo que hace el jugador ---

func al_ordenar() -> void:
	_ordeno = true


## Un aviso del control: si no acompaña a una orden, es que algo no se pudo.
func al_quejarse(_texto: String) -> void:
	_se_quejo = true


func al_elegir() -> void:
	tocar_interfaz(&"eleccion")


# --- Lo que pasa en la partida ---

## Hay que llamarla antes de que la vista atienda el evento: las bajas quitan su modelo.
func atender(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades, drones: VistaDrones) -> void:
	var mio: bool = evento.get("bando", -1) == ControlOrdenes.BANDO
	match evento.tipo:
		Simulacion.Evento.DISPARO:
			var tirador := simulacion.unidad(evento.id)
			if tirador and tirador.datos.arma.sonido and VistaUnidades.la_ve_el_jugador(simulacion, tirador):
				tocar(tirador.datos.arma.sonido, evento.desde)
			var nave := simulacion.aviacion.nave(evento.id)
			if nave and VistaAire.la_ve_el_jugador(simulacion, nave):
				tocar(nave.datos.arma.sonido, evento.desde)
			var fortin := simulacion.edificio(evento.id)
			if fortin and VistaEdificios.lo_conoce_el_jugador(fortin):
				tocar(fortin.datos.arma.sonido, evento.desde)
			if evento.has("llega"):
				_por_caer.append({lugar = evento.hasta,
					tick = evento.llega - roundi(AVISO_SILBIDO * Simulacion.TICKS_POR_SEGUNDO)})
		Simulacion.Evento.LANZA:
			if _se_ve(unidades.modelo_de(evento.id)):
				tocar(&"lanza", evento.desde)
		Simulacion.Evento.HUMO:
			tocar(&"humo", evento.lugar)
		Simulacion.Evento.IMPACTO:
			if evento.proyectil:
				tocar(&"explosion_chica" if evento.radio < 2.0 else &"explosion", evento.lugar)
			else:
				tocar(&"rebote" if evento.en_cobertura else &"bala", evento.lugar)
		Simulacion.Evento.BAJA:
			if _se_ve(unidades.modelo_de(evento.id)):
				if evento.vehiculo:
					tocar(&"explosion_grande", evento.lugar)
					tocar(&"chatarra", evento.lugar)
				else:
					tocar(&"caida", evento.lugar)
		Simulacion.Evento.HERIDO:
			if _se_ve(unidades.modelo_de(evento.id)):
				tocar(&"caida", evento.lugar)
		Simulacion.Evento.SUBE:
			var modelo := unidades.modelo_de(evento.id)
			if _se_ve(modelo):
				tocar(&"puerta", Vector2(modelo.position.x, modelo.position.z))
		Simulacion.Evento.SALVADO, Simulacion.Evento.ASCENSO, Simulacion.Evento.ZONA_LIMPIA, \
				Simulacion.Evento.DEFENSA_LISTA, Simulacion.Evento.PUENTE_LISTO, Simulacion.Evento.REFUERZO, Simulacion.Evento.OLEADA_CAE, \
				Simulacion.Evento.CHATARRA:
			if mio:
				tocar_interfaz(&"listo")
		Simulacion.Evento.RENDIDO, Simulacion.Evento.PRESO:
			if mio:
				tocar_interfaz(&"perdido")
			elif evento.tipo == Simulacion.Evento.PRESO:
				tocar_interfaz(&"listo")
		Simulacion.Evento.ENTREGADO:
			tocar_interfaz(&"perdido" if mio else &"suministros")
		Simulacion.Evento.LIBRE:
			if mio:
				tocar_interfaz(&"listo")
		Simulacion.Evento.DERRUMBE when evento.has("desmontado"):
			tocar_interfaz(&"listo")
		Simulacion.Evento.MEJORA_LISTA:
			if evento.bando == ControlOrdenes.BANDO:
				tocar_interfaz(&"listo")
		Simulacion.Evento.DERRUMBE:
			var edificio: Edificio = simulacion.edificios[-evento.id - 1]
			if VistaEdificios.lo_conoce_el_jugador(edificio):
				tocar(&"explosion_grande", edificio.centro())
				tocar(&"derrumbe", edificio.centro())
			if edificio.bando == ControlOrdenes.BANDO and not edificio.datos.es_nucleo:
				tocar_interfaz(&"perdido")
		Simulacion.Evento.DERRUMBE_CASA:
			tocar(&"derrumbe", simulacion.casa(evento.id).centro())
		Simulacion.Evento.DERRUMBE_PUENTE:
			tocar(&"derrumbe", simulacion.puente(evento.id).centro())
		Simulacion.Evento.ROTURA:
			tocar(&"arbol" if evento.era == MapaSim.Celda.ARBOL else &"rotura", evento.lugar)
		Simulacion.Evento.DEFENSA_CAE:
			if evento.a_la_vista:
				tocar(&"rotura", evento.lugar)
		Simulacion.Evento.OBRA:
			var obra: Edificio = simulacion.edificios[-evento.id - 1]
			if VistaEdificios.lo_conoce_el_jugador(obra):
				tocar(&"obra", obra.centro())
		Simulacion.Evento.OBRA_TERMINADA:
			var obra := simulacion.edificio(evento.id)
			if obra and obra.bando == ControlOrdenes.BANDO:
				tocar_interfaz(&"listo")
		Simulacion.Evento.DRON_CAE:
			if _se_ve(drones.modelo_de(evento.id)):
				tocar(&"chatarra", evento.lugar, VistaDrones.ALTURA)
			if mio:
				tocar_interfaz(&"perdido")
		Simulacion.Evento.DRON_SIN_SENAL:
			if mio:
				tocar_interfaz(&"perdido")
		Simulacion.Evento.AIRE_VIENE:
			tocar_interfaz(&"orden" if mio else &"alarma")
		Simulacion.Evento.AIRE_CAE:
			tocar(&"chatarra", evento.lugar, 12.0)
			tocar_interfaz(&"perdido" if mio else &"listo")
		Simulacion.Evento.BOMBA:
			tocar(&"explosion_grande", evento.lugar)
		Simulacion.Evento.DRON_ESTALLA, Simulacion.Evento.MINA:
			tocar(&"explosion", evento.lugar)
		Simulacion.Evento.FORTIN_VACIO:
			var vacio := simulacion.edificio(evento.id)
			if vacio and VistaEdificios.lo_conoce_el_jugador(vacio):
				tocar_interfaz(&"perdido" if mio else &"listo")
		Simulacion.Evento.CADENA_CORTADA:
			if mio:
				tocar_interfaz(&"perdido")
		Simulacion.Evento.FORTIN_TOMADO:
			tocar_interfaz(&"captura" if mio else &"perdido")
		Simulacion.Evento.ENTREGA:
			if mio:
				tocar_interfaz(&"suministros")
		Simulacion.Evento.ZONA_TOMADA:
			tocar_interfaz(&"captura")
		Simulacion.Evento.ZONA_PERDIDA, Simulacion.Evento.ZONA_REINICIA:
			tocar_interfaz(&"perdido")
		Simulacion.Evento.ZONA_SIN_DEFENSORES:
			tocar_interfaz(&"listo")
		Simulacion.Evento.ZONA_ABIERTA, Simulacion.Evento.OLEADA_VIENE, Simulacion.Evento.CONTRAATAQUE:
			tocar_interfaz(&"alarma")
		Simulacion.Evento.RADIO:
			if mio:
				tocar_interfaz({Mando.Clase.PIDE: &"radio_pide", Mando.Clase.PROPONE: &"radio_pide", Mando.Clase.SE_PERDIO: &"perdido",
					Mando.Clase.CAIDO: &"perdido", Mando.Clase.DESIGNADO: &"listo"}.get(evento.clase, &"radio_contesta"))
		Simulacion.Evento.CAPTURA:
			if mio:
				tocar_interfaz(&"captura")
			elif evento.bando == ControlOrdenes.RIVAL:
				tocar_interfaz(&"perdido")


func _se_ve(modelo: Node3D) -> bool:
	return modelo != null and modelo.visible


## Una vez por cuadro. El oído está sobre el centro de la pantalla: al alejar la cámara
## se oye más bajo y más parejo.
func actualizar(simulacion: Simulacion, camara: CamaraRts, delta: float) -> void:
	var foco := camara.foco()
	_oido.position = Vector3(foco.x, camara.size * 0.45, foco.y)
	_oido.rotation.y = camara.giro()
	if _ordeno:
		tocar_interfaz(&"orden")
	elif _se_quejo:
		tocar_interfaz(&"negado")
	_ordeno = false
	_se_quejo = false
	_anunciar_reclutas(simulacion)
	if _pausado:
		return
	_dejar_caer(simulacion.tick)
	_martillar(simulacion, delta)
	_oir_a_lo_lejos(delta)
	_desde_la_alarma += delta
	var puesto := simulacion.nucleo(ControlOrdenes.BANDO)
	if puesto and simulacion.tick - puesto.atacado_en <= 1 and _desde_la_alarma >= PAUSA_ALARMA:
		_desde_la_alarma = 0.0
		tocar_interfaz(&"alarma")
	_mantener(_por_oir(simulacion), delta)


## Cañones y ráfagas de otro frente, y lámina que rechina entre las casas.
func _oir_a_lo_lejos(delta: float) -> void:
	for nombre in LEJOS:
		_faltan[nombre] -= delta
		if _faltan[nombre] <= 0.0:
			var datos := LEJOS[nombre]
			_faltan[nombre] = _azar.randf_range(datos[0], datos[1])
			tocar(nombre, Vector2(_oido.position.x, _oido.position.z) + Vector2.from_angle(_azar.randf() * TAU) * _azar.randf_range(datos[2], datos[3]))


## El final de la partida.
func terminar(ganador: int) -> void:
	tocar_interfaz(&"victoria" if ganador == ControlOrdenes.BANDO else &"derrota")


func _anunciar_reclutas(simulacion: Simulacion) -> void:
	var mayor := _ultimo_id
	for unidad in simulacion.unidades:
		if unidad.bando == ControlOrdenes.BANDO:
			mayor = maxi(mayor, unidad.id)
	if mayor > _ultimo_id and _ultimo_id >= 0:
		tocar_interfaz(&"recluta")
	_ultimo_id = maxi(mayor, 0)


func _dejar_caer(tick: int) -> void:
	for i in range(_por_caer.size() - 1, -1, -1):
		if tick >= _por_caer[i].tick:
			tocar(&"silbido", _por_caer[i].lugar, 6.0)
			_por_caer.remove_at(i)


## Martillazos donde alguien construye, fortifica o repara.
func _martillar(simulacion: Simulacion, delta: float) -> void:
	_desde_la_obra += delta
	if _desde_la_obra < PAUSA_OBRA:
		return
	_desde_la_obra = 0.0
	var sitios: PackedVector2Array = []
	for edificio in simulacion.edificios:
		if edificio.vida > 0.0 and not edificio.terminado() and VistaEdificios.lo_conoce_el_jugador(edificio):
			sitios.append(edificio.centro())
	for unidad in simulacion.unidades:
		if VistaUnidades.trabaja(simulacion, unidad) and VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			sitios.append(unidad.posicion)
	if not sitios.is_empty():
		tocar(&"obra", _mas_cerca(sitios))


func _mas_cerca(sitios: PackedVector2Array) -> Vector2:
	var oido := Vector2(_oido.position.x, _oido.position.z)
	var mejor := sitios[0]
	for sitio in sitios:
		if sitio.distance_squared_to(oido) < mejor.distance_squared_to(oido):
			mejor = sitio
	return mejor


## Lo que debería sonar sin parar ahora mismo: [distancia, id, nombre, lugar, tono, fuerza].
func _por_oir(simulacion: Simulacion) -> Array[Array]:
	var lista: Array[Array] = []
	if not simulacion.desenlace.is_empty():
		return lista
	for unidad in simulacion.unidades:
		if unidad.datos.motor and VistaUnidades.la_ve_el_jugador(simulacion, unidad):
			var marcha := clampf(unidad.posicion.distance_to(unidad.posicion_anterior)
				* Simulacion.TICKS_POR_SEGUNDO / MOTOR_A_FONDO, 0.0, 1.0)
			_ofrecer(lista, unidad.id, unidad.datos.motor, unidad.posicion, 1.0, 0.8 + 0.45 * marcha, 0.3 + 0.7 * marcha)
	for dron in simulacion.drones:
		if VistaDrones.lo_ve_el_jugador(simulacion, dron):
			_ofrecer(lista, dron.id, &"dron", dron.posicion, VistaDrones.ALTURA, 1.15 if dron.objetivo else 1.0, 1.0)
	for nave in simulacion.aviacion.naves:
		# Se oye venir aunque no se vea.
		_ofrecer(lista, nave.id, &"avion" if not nave.datos.es_helicoptero() else &"helicoptero", nave.posicion, nave.datos.altura, 1.0, 1.0)
	for i in range(0, simulacion.aviacion.fuegos.size(), 3):
		var fuego := simulacion.aviacion.fuegos[i]
		_ofrecer(lista, ID_DE_FUEGO - hash(fuego.lugar) % 9973, &"fuego", fuego.lugar, 0.5, 0.9, 1.6)
	for edificio in simulacion.edificios:
		if edificio.vida > 0.0 and VistaEdificios.lo_conoce_el_jugador(edificio) \
				and VistaEdificios.dano_de(edificio) >= VistaEdificios.DANO_FUEGO:
			_ofrecer(lista, edificio.id, &"fuego", edificio.centro(), edificio.datos.altura, 1.0, 1.0)
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return lista.slice(0, CONTINUOS)


func _ofrecer(lista: Array[Array], id: int, nombre: StringName, lugar: Vector2, altura: float, tono: float, fuerza: float) -> void:
	var donde := Vector3(lugar.x, altura, lugar.y)
	var lejos := donde.distance_squared_to(_oido.position)
	if lejos < ALCANCE * ALCANCE:
		lista.append([lejos, id, nombre, donde, tono, fuerza])


## Reparte las voces continuas. Aparecen y se van poco a poco para que no truenen.
func _mantener(lista: Array[Array], delta: float) -> void:
	var siguen: Dictionary[int, bool] = {}
	for fuente in lista:
		var id: int = fuente[1]
		siguen[id] = true
		var voz: AudioStreamPlayer3D = _fuentes.get(id)
		if voz == null:
			for libre in _continuos:
				if not libre.playing:
					voz = libre
					break
			if voz == null:
				continue
			_fuentes[id] = voz
			voz.position = fuente[3]
			_empezar(voz, fuente[2])
			voz.volume_linear = 0.0
			# Cada uno por un lado: dos motores iguales a la vez suenan a uno solo raro.
			voz.seek(_azar.randf() * voz.stream.get_length())
		voz.position = fuente[3]
		voz.pitch_scale = lerpf(voz.pitch_scale, fuente[4], 1.0 - exp(-4.0 * delta))
		var meta: float = db_to_linear(CATALOGO[fuente[2]][0]) * fuente[5]
		voz.volume_linear = move_toward(voz.volume_linear, meta, db_to_linear(CATALOGO[fuente[2]][0]) * delta / FUNDIDO)
	for id: int in _fuentes.keys():
		if siguen.has(id):
			continue
		var voz := _fuentes[id]
		voz.volume_linear = move_toward(voz.volume_linear, 0.0, db_to_linear(CATALOGO[_tocando[voz]][0]) * delta / FUNDIDO)
		if voz.volume_linear <= 0.0:
			voz.stop()
			_fuentes.erase(id)
