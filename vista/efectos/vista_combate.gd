class_name VistaCombate
extends Node3D
## Balas, fogonazos, polvo y explosiones a partir de los eventos de la simulación. Lo que se
## queda flotando o salta lo mueve Particulas; aquí solo se decide qué soltar y dónde.

## Algo tronó en ese lugar, con esa fuerza: 1 es un cohete. Lo usa la cámara para sacudirse.
signal retumba(lugar: Vector2, fuerza: float)

const VELOCIDAD_BALA := 160.0
const LARGO_BALA := 2.2
const COLOR_BALA := Color(0.62, 0.55, 0.42, 0.5)
const COLOR_COHETE := Color(1.0, 0.7, 0.4, 1.0)
const COLOR_ESQUIRLA := Color(0.68, 0.62, 0.52, 0.55)
const COLOR_HERIDA := Color(0.36, 0.06, 0.05, 0.5)
const COLOR_GOTA := Color(0.24, 0.02, 0.02)
## Qué parte de los tiros que hieren deja mancha en el suelo.
const DEJA_MANCHA := 0.6
const COLOR_POLVAREDA := Color(0.64, 0.57, 0.46, 0.8)
const COLOR_HUMO := Color(0.29, 0.27, 0.25, 0.9)
const COLOR_HUMO_CLARO := Color(0.55, 0.53, 0.5, 0.6)
const COLOR_MADERA := Color(0.42, 0.29, 0.17)
const COLOR_LAMINA := Color(0.16, 0.15, 0.14)
const COLOR_PIEDRA := Color(0.55, 0.51, 0.45)
const COLOR_LADRILLO := Color(0.5, 0.27, 0.2)
const COLOR_LUZ := Color(1.0, 0.62, 0.28)
## De qué color es el polvo de cada terreno y lo que salta de él. Del agua no salta nada.
const TIERRAS: Dictionary[MapaSim.Celda, Array] = {
	MapaSim.Celda.SUELO: [Color(0.48, 0.38, 0.25, 0.85), Color(0.30, 0.22, 0.14)],
	MapaSim.Celda.CAMINO: [Color(0.62, 0.52, 0.37, 0.85), Color(0.42, 0.33, 0.22)],
	MapaSim.Celda.PATIO: [Color(0.64, 0.59, 0.51, 0.8), Color(0.6, 0.56, 0.5)],
	MapaSim.Celda.ASFALTO: [Color(0.48, 0.46, 0.43, 0.8), Color(0.24, 0.24, 0.24)],
	MapaSim.Celda.ESCOMBRO: [Color(0.64, 0.57, 0.48, 0.85), Color(0.52, 0.4, 0.33)],
	MapaSim.Celda.AGUA: [Color(0.84, 0.89, 0.92, 0.7)],
	MapaSim.Celda.VADO: [Color(0.84, 0.89, 0.92, 0.7)],
	MapaSim.Celda.HIELO: [Color(0.88, 0.93, 0.98, 0.8), Color(0.75, 0.86, 0.93)],
}
const DE_NIEVE := [Color(0.90, 0.94, 0.98, 0.85), Color(0.87, 0.91, 0.96)]
## Segundos entre una bocanada y otra de un edificio dañado.
const PAUSA_HUMO := 0.3
## Metros por segundo a los que sube el humo negro.
const SUBIDA := 1.5
## Segundos que tarda en apagarse un vehículo destruido.
const SE_APAGA := 110.0
## Segundos entre una chispa y otra de quien suelda, y los que suelda y descansa.
const PAUSA_TALLER := 0.09
const SUELDA := 1.5
const DESCANSA := 1.9
const ALTURA_BLANCO := 1.1
## A qué altura le pega una bala según cómo está. En otra postura, a ALTURA_BLANCO.
const ALTURA_HERIDA: Dictionary[StringName, float] = {&"pecho_tierra": 0.28, &"herido": 0.25, &"herido_de_lado": 0.25, &"agachado": 0.7, &"agazapado": 0.8, &"rendido": 0.7}
const COLOR_HUMAREDA := Color(0.82, 0.83, 0.82, 0.95)
## Segundos entre una tanda y otra de una granada de humo, cuántas bocanadas trae y
## cuánto dura cada una. Deja de echar poco antes de acabarse, para irse abriendo.
const PAUSA_HUMAREDA := 0.3
const BOCANADAS := 7
const DURA_BOCANADA := 3.6
## Segundos entre una llamarada y otra de lo que quema un avión, y cuántas trae.
const PAUSA_FUEGO := 0.12
const LLAMAS := 5
const COLOR_GRANADA := Color(0.75, 0.42, 0.16, 0.9)
## Metros que sube una granada por cada metro que recorre.
const CURVA := 0.35
## Metros que avanza un cohete entre una bocanada de su estela y otra.
const ESTELA := 0.9
## Un cohete de salva solo humea mientras le dura el motor: esta parte de su camino.
const MOTOR := 0.42
const ESTELA_DE_SALVA := 1.7
## A cuánto del centro de la batería sale cada cohete, a lo ancho y a lo alto.
const TUBOS := Vector2(0.6, 0.26)
## Metros que avienta una explosión a quien le cae encima.
const AVIENTA := 3.4
## Cuántas luces de explosión hay a la vez. Al faltar, la más apagada deja su lugar.
const LUCES := 6

## De aquí salen los disparos de los fortines.
var edificios: VistaEdificios
var manchas: Manchas
## Y de aquí los de los helicópteros.
var aire: VistaAire
var particulas := Particulas.new()
var crateres := Crateres.new()
## El color de cada ejército: así son sus trazadoras.
var colores: Array[Color] = [Color.WHITE, Color.WHITE]
## Las explosiones de este tick, {lugar, radio}: avientan a quien muere en ellas.
var explosiones: Array[Dictionary] = []
## {desde, hasta, edad, dura, color, largo, grosor, sube}. "sube" es la altura de su curva.
var _balas: Array[Dictionary] = []
var _grupo_balas: MultiMesh
var _luces: Array[OmniLight3D] = []
## Lo que le queda a cada luz y lo que duraba.
var _brillos: Array[Vector2] = []
## Desde dónde salió y a qué le tiraba la última bala, para saber de qué lado pega y cuándo.
var _ultima := {}
var _cuenta := 0
var _desde_el_humo := 0.0
var _desde_la_humareda := 0.0
var _desde_los_restos := 0.0
var _desde_el_fuego := 0.0
var _desde_el_taller := 0.0
var _reloj_taller := 0.0
## Nubes que ya se empezaron a dibujar, por el tick en que salieron y su lugar.
var _nubes: Dictionary[Array, bool] = {}


func _ready() -> void:
	add_child(crateres)
	add_child(particulas)
	_grupo_balas = _crear_grupo(BoxMesh.new(), _material_bala())
	for i in LUCES:
		var luz := OmniLight3D.new()
		luz.light_color = COLOR_LUZ
		luz.shadow_enabled = false
		luz.omni_attenuation = 1.4
		luz.hide()
		add_child(luz)
		_luces.append(luz)
		_brillos.append(Vector2(0.0, 1.0))


func mostrar(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	match evento.tipo:
		Simulacion.Evento.DISPARO when evento.id < 0:
			_ultima = evento
			_disparo_de_fortin(evento, simulacion)
		Simulacion.Evento.DISPARO when simulacion.aviacion.nave(evento.id) != null:
			_ultima = evento
			if aire.modelo_de(evento.id) and aire.modelo_de(evento.id).visible:
				_bala_recta(aire.boca(evento.id), evento, simulacion, simulacion.aviacion.nave(evento.id).bando)
		Simulacion.Evento.DISPARO:
			_ultima = evento
			_disparo(evento, simulacion, unidades)
		Simulacion.Evento.LANZA:
			_lanzamiento(evento, simulacion, unidades)
		Simulacion.Evento.IMPACTO when evento.proyectil:
			# La nube llena más o menos lo que dañó.
			var tamano := maxf(evento.radio * 0.5, 1.0)
			_estallido(simulacion.mapa, evento.lugar, tamano, _hay_vehiculo(simulacion, evento.lugar))
			crateres.marcar(simulacion.mapa, evento.lugar, 1.1 * lerpf(1.0, tamano, 0.6))
			explosiones.append({lugar = evento.lugar, radio = maxf(evento.radio, 1.5)})
		Simulacion.Evento.IMPACTO:
			_impacto_de_bala(evento, simulacion, unidades)


## Se llama antes de los eventos de cada tick.
func empezar_tick() -> void:
	explosiones.clear()


## Los metros que sale aventado quien muere ahí en este tick. Cero si no lo mató una explosión.
func empuje_en(lugar: Vector2, mapa: MapaSim) -> Vector2:
	var fuerte := Vector2.ZERO
	for explosion in explosiones:
		var lejos: float = lugar.distance_to(explosion.lugar)
		var cuanto: float = (1.0 - lejos / (explosion.radio * 1.4)) * AVIENTA
		if cuanto > fuerte.length():
			fuerte = (Vector2.from_angle(randf() * TAU) if lejos < 0.1 else explosion.lugar.direction_to(lugar)) * cuanto
	# No atraviesa paredes ni queda metido en ellas.
	while fuerte != Vector2.ZERO and not (mapa.es_transitable(Vector2i((lugar + fuerte).floor())) and mapa.vista_libre(lugar, lugar + fuerte)):
		fuerte = fuerte * 0.5 if fuerte.length() > 0.5 else Vector2.ZERO
	return fuerte


## Una dirección cualquiera hacia arriba, con esa rapidez. Con "abre" en 0 sale derecho; en 1,
## también casi al ras.
static func _salta(abre: float, desde: float, hasta: float) -> Vector3:
	var giro := randf() * TAU
	var lado := sqrt(randf()) * abre * 1.6
	return Vector3(cos(giro) * lado, 1.0, sin(giro) * lado).normalized() * randf_range(desde, hasta)


## De qué color es el polvo de ahí y qué salta: uno o dos colores.
static func _tierra(mapa: MapaSim, lugar: Vector2) -> Array:
	var celda := Vector2i(lugar.floor())
	var tipo := mapa.tipo(celda) if mapa.contiene(celda) else MapaSim.Celda.SUELO
	if mapa.nieve and tipo in [MapaSim.Celda.SUELO, MapaSim.Celda.CAMINO, MapaSim.Celda.ARBOL]:
		return DE_NIEVE
	return TIERRAS.get(tipo, TIERRAS[MapaSim.Celda.PATIO if tipo in [MapaSim.Celda.EDIFICIO, MapaSim.Celda.MURO_ALTO,
		MapaSim.Celda.MURO_BAJO, MapaSim.Celda.PUENTE] else MapaSim.Celda.SUELO])


static func _hay_vehiculo(simulacion: Simulacion, lugar: Vector2) -> bool:
	return simulacion.unidades.any(func(u: Unidad) -> bool:
		return u.datos.es_vehiculo and u.posicion.distance_to(lugar) < 2.6)


## Un destello, la bola de fuego que se enfría, lo que salta del suelo, el polvo que corre al
## ras y el humo que se queda. "tamano" 1 es un cohete.
func _estallido(mapa: MapaSim, donde: Vector2, tamano: float, metal := false) -> void:
	var lugar := Vector3(donde.x, 0.1, donde.y)
	var tierra := _tierra(mapa, donde)
	var polvo: Color = tierra[0]
	particulas.bocanada(lugar + Vector3.UP * 0.6 * tamano, 0.1, Color.WHITE, 0.5 * tamano, 1.05 * tamano, 0.0, 1.7)
	_alumbrar(lugar + Vector3.UP * (0.8 + tamano * 0.6), 6.0 + 5.0 * tamano, 3.0 + 1.6 * tamano, 0.32 + 0.1 * tamano)
	for i in 9:
		particulas.bocanada(lugar + (Vector3(randf() - 0.5, 0.4 + randf() * 0.5, randf() - 0.5) * 0.7) * tamano, randf_range(0.8, 1.5), COLOR_HUMO,
			0.35 * tamano, randf_range(0.65, 1.2) * tamano, 0.8, randf_range(0.72, 1.0), _salta(0.8, 1.2, 5.0) * tamano, 4.5)
	for i in roundi(5.0 * tamano):
		particulas.chispa(lugar + Vector3.UP * 0.4, _salta(0.8, 4.0, 11.0) * sqrt(tamano), randf_range(0.4, 1.0), 0.026, Color(2.6, 1.0, 0.25))
	for i in 7:
		particulas.bocanada(lugar, randf_range(0.7, 1.3), polvo, 0.2 * tamano, randf_range(0.55, 0.95) * tamano, 0.0,
			0.0, _salta(0.45, 4.0, 9.0) * sqrt(tamano), 3.2)
	for i in 8:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, (i + randf()) * TAU / 8.0)
		particulas.bocanada(lugar + (lado * 0.4 + Vector3.UP * 0.2) * tamano, randf_range(0.7, 1.3), Color(polvo, 0.45),
			0.25 * tamano, 0.8 * tamano, 0.1, 0.0, lado * randf_range(3.5, 6.0) * tamano, 3.4)
	if tierra.size() > 1:
		for i in roundi(9.0 + 6.0 * tamano):
			particulas.pedazo(lugar + Vector3.UP * 0.1, _salta(0.8, 4.0, 10.0) * sqrt(tamano), randf_range(0.07, 0.19),
				(tierra[1] as Color).darkened(randf() * 0.35), randf_range(1.6, 3.0), randf_range(1.0, 1.8))
	if metal:
		for i in 14:
			particulas.chispa(lugar + Vector3.UP, _salta(1.0, 5.0, 14.0), randf_range(0.25, 0.7))
	for i in 3:
		particulas.bocanada(lugar + Vector3.UP * (0.7 + 0.6 * i) * tamano, 1.8 + 0.6 * i, Color(COLOR_HUMO, 0.7),
			0.5 * tamano, (1.15 + 0.25 * i) * tamano, SUBIDA, 0.0, Vector3(randf() - 0.5, 0.0, randf() - 0.5) * tamano)
	retumba.emit(donde, tamano)


## Una bala que llega: de qué está hecho lo que toca dice qué salta. Sale cuando la trazadora
## alcanza el lugar, no cuando se decidió.
func _impacto_de_bala(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	var lugar := Vector3(evento.lugar.x, 0.1, evento.lugar.y)
	var viene := Vector3.ZERO
	var blanco := 0
	if _ultima and _ultima.hasta == evento.lugar:
		var trayecto: Vector2 = _ultima.desde - evento.lugar
		viene = Vector3(trayecto.x, 0.0, trayecto.y).normalized()
		particulas.espera = trayecto.length() / VELOCIDAD_BALA
		blanco = _ultima.blanco
	if evento.acierta and unidades.modelo_de(blanco) is ModeloVehiculo:
		# Rebota en la lámina.
		lugar += viene * 1.1 + Vector3(randf() - 0.5, 1.0 + randf() * 0.7, randf() - 0.5)
		for i in 3:
			particulas.chispa(lugar, (viene + Vector3(randf() - 0.5, randf() * 0.8, randf() - 0.5) * 1.6) * randf_range(3.0, 8.0),
				randf_range(0.12, 0.3), 0.022)
		particulas.bocanada(lugar, 0.09, Color.WHITE, 0.08, 0.2, 0.0, 1.4)
	elif evento.acierta and simulacion.construccion(blanco) != null:
		lugar += viene * 0.4 + Vector3.UP * randf_range(0.8, 2.0)
		_descascarar(lugar, viene)
	elif evento.acierta:
		_salpicar(lugar + Vector3.UP * _altura_de_herida(unidades.modelo_de(blanco)), -viene, 3)
		if viene != Vector3.ZERO and randf() < DEJA_MANCHA:
			manchas.salpicar(simulacion.mapa, evento.lugar, -Vector2(viene.x, viene.z))
	elif evento.en_cobertura:
		# Pega en lo que lo tapa, del lado de quien tira.
		_descascarar(lugar + viene * 0.7 + Vector3.UP * randf_range(0.5, 0.9), viene)
	else:
		var tierra := _tierra(simulacion.mapa, evento.lugar)
		particulas.bocanada(lugar, randf_range(0.45, 0.75), tierra[0], 0.07, randf_range(0.28, 0.48), 0.0, 0.0,
			Vector3.UP * randf_range(1.8, 3.6) + viene * 0.6, 3.4)
		if tierra.size() > 1:
			for i in 2:
				particulas.pedazo(lugar, _salta(0.6, 2.0, 5.0), randf_range(0.03, 0.07), tierra[1], randf_range(0.7, 1.2))
	particulas.espera = 0.0


static func _altura_de_herida(modelo: ModeloUnidad) -> float:
	return modelo.position.y + ALTURA_HERIDA.get(modelo.postura(), ALTURA_BLANCO) if modelo else ALTURA_BLANCO


## Sangre que sale por el otro lado de donde vino el tiro: una nube que apenas se ve y gotas. Con
## la sangre apagada, solo polvo de la ropa.
func _salpicar(lugar: Vector3, hacia: Vector3, gotas: int) -> void:
	if not Manchas.se_ven:
		particulas.bocanada(lugar, randf_range(0.25, 0.4), COLOR_ESQUIRLA, 0.04, 0.2, 0.0, 0.0, hacia * 2.6, 6.0)
		return
	particulas.bocanada(lugar, randf_range(0.25, 0.4), COLOR_HERIDA, 0.04, 0.2, 0.0, 0.0, hacia * 2.6, 6.0)
	for i in gotas:
		particulas.pedazo(lugar, hacia * randf_range(1.0, 4.0) + Vector3(randf() - 0.5, randf() * 1.4, randf() - 0.5) * 1.5,
			randf_range(0.02, 0.05), COLOR_GOTA, randf_range(0.5, 1.1), randf_range(1.0, 2.2))


## Astillas y polvo de una pared, hacia el lado de donde vino el tiro.
func _descascarar(lugar: Vector3, viene: Vector3) -> void:
	particulas.bocanada(lugar, randf_range(0.4, 0.7), COLOR_ESQUIRLA, 0.05, 0.3, 0.2, 0.0, viene * 2.4, 4.0)
	for i in 3:
		particulas.pedazo(lugar, (viene + Vector3(randf() - 0.5, randf() * 0.9, randf() - 0.5) * 1.4) * randf_range(1.5, 4.0),
			randf_range(0.03, 0.08), COLOR_PIEDRA.darkened(randf() * 0.3), randf_range(0.6, 1.2))


## Prende una luz que se apaga sola en ese tiempo.
func _alumbrar(lugar: Vector3, alcance: float, fuerza: float, dura: float) -> void:
	var cual := 0
	for i in _luces.size():
		if _brillos[i].x / _brillos[i].y < _brillos[cual].x / _brillos[cual].y:
			cual = i
	_luces[cual].position = lugar
	_luces[cual].omni_range = alcance
	_luces[cual].set_meta(&"fuerza", fuerza)
	_brillos[cual] = Vector2(dura, dura)


## Una bomba de fuego que cae: bola grande, chorros hacia los lados y suelo quemado.
func incendiar(evento: Dictionary, mapa: MapaSim) -> void:
	var lugar := Vector3(evento.lugar.x, 0.4, evento.lugar.y)
	var radio: float = evento.radio
	particulas.bocanada(lugar + Vector3.UP * 0.6, 0.2, Color.WHITE, 0.3 * radio, 0.8 * radio, 0.0, 1.7)
	_alumbrar(lugar + Vector3.UP * 2.0, radio * 4.0, 7.0, 0.9)
	for i in 12:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12.0 + randf())
		particulas.bocanada(lugar, randf_range(1.0, 1.9), COLOR_HUMO, 0.12 * radio, randf_range(0.28, 0.42) * radio, 1.6,
			randf_range(0.95, 1.3), lado * randf_range(0.6, 2.4) * radio + Vector3.UP * randf_range(1.0, 5.0), 3.2)
	for i in 3:
		particulas.bocanada(lugar + Vector3.UP * (1.4 + 1.1 * i), 2.6 + 0.6 * i, COLOR_HUMO, 0.8, (0.45 + 0.1 * i) * radio, SUBIDA * 1.5)
	crateres.marcar(mapa, evento.lugar, radio * 0.8)
	explosiones.append({lugar = evento.lugar, radio = radio * 0.6})
	retumba.emit(evento.lugar, radio * 0.45)


## Lo que sigue ardiendo. Se va apagando al final.
func arder(fuegos: Array[Dictionary], tick: int, delta: float) -> void:
	_desde_el_fuego += delta
	if fuegos.is_empty() or delta <= 0.0 or _desde_el_fuego < PAUSA_FUEGO:
		return
	_desde_el_fuego = 0.0
	for fuego in fuegos:
		var queda := clampf(float(fuego.hasta - tick) / (fuego.hasta - fuego.desde) * 2.0, 0.35, 1.0)
		for i in LLAMAS:
			_cuenta += 1
			var orilla: float = sqrt(fposmod(_cuenta * 0.7549, 1.0)) * (fuego.radio - 0.5)
			var lugar: Vector2 = fuego.lugar + Vector2.from_angle(_cuenta * 2.4) * orilla
			particulas.llama(Vector3(lugar.x, 0.05, lugar.y), randf_range(0.6, 1.0), randf_range(1.3, 2.6) * queda)
		if _cuenta % 3 == 0:
			particulas.bocanada(Vector3(fuego.lugar.x + sin(_cuenta), 1.6, fuego.lugar.y + cos(_cuenta)), 2.6, Color(COLOR_HUMO, 0.75), 0.5, 1.7 * queda, SUBIDA * 1.4)


## Un dron que se estrelló o una mina.
func estallar(lugar: Vector2, mapa: MapaSim) -> void:
	_estallido(mapa, lugar, 1.25)
	crateres.marcar(mapa, lugar, 1.4)
	explosiones.append({lugar = lugar, radio = 2.4})


## Costales o alambre que se deshacen.
func deshacer(lugar: Vector2) -> void:
	for i in 5:
		var sitio := Vector3(lugar.x + sin(i * 2.4), 0.3, lugar.y + cos(i * 2.4))
		particulas.bocanada(sitio, 0.8 + 0.1 * i, COLOR_POLVAREDA, 0.25, 1.0, 0.2, 0.0, _salta(0.9, 0.5, 2.0), 3.0)
		for k in 2:
			particulas.pedazo(sitio, _salta(0.9, 2.0, 5.0), randf_range(0.06, 0.16), COLOR_POLVAREDA.darkened(randf() * 0.4), 1.6)


## Un muro que se abre o un árbol que se troza.
func romper(lugar: Vector2, es_arbol: bool) -> void:
	for i in 4 if es_arbol else 7:
		var alto := 0.3 + (i % 3) * (0.3 if es_arbol else 0.7)
		particulas.bocanada(Vector3(lugar.x + sin(i * 2.4) * 0.5, alto, lugar.y + cos(i * 2.4) * 0.5), 0.8 + 0.12 * i,
			Color(COLOR_POLVAREDA, 0.5) if es_arbol else COLOR_POLVAREDA, 0.25, 1.1, 0.2, 0.0, _salta(1.0, 0.5, 2.2), 2.6)
	for i in 10 if es_arbol else 16:
		particulas.pedazo(Vector3(lugar.x, randf_range(0.3, 1.6), lugar.y), _salta(1.0, 2.0, 6.5), randf_range(0.05, 0.12) if es_arbol else randf_range(0.08, 0.26),
			(COLOR_MADERA if es_arbol else [COLOR_PIEDRA, COLOR_LADRILLO].pick_random() as Color).darkened(randf() * 0.3), randf_range(1.8, 3.2),
			randf_range(3.0, 6.0) if es_arbol else randf_range(1.0, 1.6))


## Un puente que se hunde.
func derrumbe_puente(puente: Puente) -> void:
	for i in puente.celdas.size():
		var celda := puente.celdas[i]
		var suerte := absi(hash(celda)) % 100 / 100.0
		var lugar := Vector3(celda.x + 0.5, 0.3 + suerte, celda.y + 0.5)
		particulas.bocanada(lugar, 1.2 + suerte * 1.2, COLOR_POLVAREDA, 0.4, 1.4 + suerte, 0.3, 0.0, _salta(0.9, 0.5, 2.5), 2.6)
		particulas.pedazo(lugar, _salta(0.8, 2.0, 6.0), randf_range(0.12, 0.34), COLOR_PIEDRA.darkened(suerte * 0.3), 2.4)
	retumba.emit(puente.centro(), 2.2)


## El humo de un dron derribado, en el aire.
func averia(lugar: Vector2, altura := VistaDrones.ALTURA) -> void:
	var alto := Vector3(lugar.x, altura, lugar.y)
	particulas.bocanada(alto, 0.5, COLOR_HUMO, 0.2, 0.7, 0.0, 1.3)
	particulas.bocanada(alto, 1.5, COLOR_HUMO, 0.3, 1.0, SUBIDA)
	for i in 6:
		particulas.chispa(alto, _salta(1.4, 2.0, 7.0), randf_range(0.3, 0.7))
		particulas.pedazo(alto, _salta(1.4, 1.0, 4.0), randf_range(0.05, 0.12), COLOR_LAMINA, 2.6, 2.0)


## Explosiones repartidas por todo el edificio que cae.
func derrumbe(edificio: Edificio) -> void:
	var centro := Vector3(edificio.centro().x, 0.8, edificio.centro().y)
	_alumbrar(centro + Vector3.UP * 3.0, 22.0, 7.0, 0.9)
	for i in 9:
		particulas.espera = i * 0.07
		var lugar := centro + Vector3(i % 3 - 1, i % 2 * 0.8, i / 3 - 1) * 1.7
		particulas.bocanada(lugar, 0.18, Color.WHITE, 0.5, 1.6, 0.0, 1.6)
		for k in 2:
			particulas.bocanada(lugar, randf_range(1.0, 1.8), COLOR_HUMO, 0.5, randf_range(1.5, 2.3), 1.0, randf_range(0.9, 1.2), _salta(1.0, 2.0, 6.0), 3.4)
		particulas.bocanada(lugar + Vector3.UP * 1.5, 3.2 + 0.3 * i, COLOR_HUMO, 0.9, 3.0, SUBIDA)
		for k in 7:
			particulas.pedazo(lugar, _salta(1.0, 4.0, 12.0), randf_range(0.1, 0.36), [COLOR_PIEDRA, COLOR_LAMINA, COLOR_LADRILLO].pick_random(), randf_range(2.2, 4.0), randf_range(1.0, 2.4))
	particulas.espera = 0.0
	explosiones.append({lugar = edificio.centro(), radio = 5.0})
	retumba.emit(edificio.centro(), 3.4)


## La polvareda de una casa que se viene abajo: sale por los cuatro costados.
func derrumbe_casa(zona: Rect2i, altura: float) -> void:
	var medio := Rect2(zona).get_center()
	for celda in BuscadorRutas.contorno(zona):
		var suerte := absi(hash(celda)) % 100 / 100.0
		var lugar := Vector3(celda.x + 0.5, 0.4 + suerte * 0.8, celda.y + 0.5)
		var afuera := medio.direction_to(Vector2(lugar.x, lugar.z))
		var sale := Vector3(afuera.x, 0.0, afuera.y)
		particulas.bocanada(lugar, 1.6 + suerte * 1.8, COLOR_POLVAREDA, 0.5, 1.7 + suerte * 1.3, 0.35, 0.0, sale * randf_range(2.0, 5.5), 2.0)
		if suerte > 0.6:
			particulas.bocanada(lugar + Vector3.UP * altura * 0.6, 1.2 + suerte, COLOR_POLVAREDA, 0.6, 2.4, 0.2)
		particulas.pedazo(lugar + Vector3.UP * suerte * altura * 0.7, (sale + Vector3(randf() - 0.5, randf(), randf() - 0.5)) * randf_range(2.0, 5.0),
			randf_range(0.1, 0.32), [COLOR_PIEDRA, COLOR_LADRILLO].pick_random(), randf_range(2.0, 3.6), randf_range(1.0, 1.9))
	explosiones.append({lugar = medio, radio = Vector2(zona.size).length() * 0.6})
	retumba.emit(medio, 2.4)


## El humo de los edificios dañados que el jugador conoce, y las llamas de los que están
## por caer. Con delta 0, en pausa, no sale nada.
func humear(todos: Array[Edificio], delta: float) -> void:
	_desde_el_humo += delta
	if delta <= 0.0 or _desde_el_humo < PAUSA_HUMO:
		return
	_desde_el_humo = 0.0
	for edificio in todos:
		if edificio.vida <= 0.0 or not VistaEdificios.lo_conoce_el_jugador(edificio):
			continue
		var dano := VistaEdificios.dano_de(edificio)
		if dano < VistaEdificios.DANO_HUMO:
			continue
		var arde := dano >= VistaEdificios.DANO_FUEGO
		for i in focos_de(dano):
			var foco := _foco(edificio, i)
			particulas.bocanada(foco, lerpf(2.2, 3.8, dano), COLOR_HUMO if arde else COLOR_HUMO_CLARO, 0.35, lerpf(1.0, 2.1, dano), SUBIDA)
			if arde:
				_fogata(foco, 0.5, 1.6)


## Los vehículos destruidos arden un rato, echan humo negro y al final solo humean.
func consumir(defensas: Array[Defensa], tick: int, delta: float) -> void:
	_desde_los_restos += delta
	if delta <= 0.0 or _desde_los_restos < PAUSA_HUMO:
		return
	_desde_los_restos = 0.0
	for restos in defensas:
		if not restos.es_resto():
			continue
		var hace := float(tick - restos.desde) / Simulacion.TICKS_POR_SEGUNDO
		if hace > SE_APAGA:
			continue
		var queda := 1.0 - hace / SE_APAGA
		_cuenta += 1
		var foco := Vector3(restos.lugar.x, 0.9, restos.lugar.y) + Vector3(restos.rumbo.x, 0.0, restos.rumbo.y) * 0.8 * sin(_cuenta * 1.3)
		particulas.bocanada(foco + Vector3.UP * 0.5, 3.0 + 1.8 * queda, Color(COLOR_HUMO, 0.7) if queda > 0.45 else Color(COLOR_HUMO_CLARO, 0.45),
			0.3, 0.7 + 1.0 * queda, SUBIDA * 1.35)
		if queda > 0.6:
			_fogata(foco - Vector3.UP * 0.2, 0.7, 2.1 * queda)


## Un par de llamas alrededor de ese punto.
func _fogata(foco: Vector3, radio: float, alto: float) -> void:
	for i in 2:
		var lado := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * radio
		particulas.llama(foco + Vector3(lado.x, 0.0, lado.y), randf_range(0.6, 1.0), alto * randf_range(0.55, 1.0))


## Los edificios que preparan algo: humo por la chimenea y chispas de quien suelda.
func fabricar(delta: float) -> void:
	_desde_el_taller += delta
	if delta <= 0.0 or _desde_el_taller < PAUSA_TALLER:
		return
	_reloj_taller += _desde_el_taller
	_desde_el_taller = 0.0
	for modelo in edificios.trabajando():
		if _cuenta % 4 == 0:
			for lugar in modelo.marcas("chimenea"):
				particulas.bocanada(lugar, 2.4, Color(COLOR_HUMO_CLARO, 0.45), 0.14, 0.62, SUBIDA * 0.7)
		var suelda := fmod(_reloj_taller + modelo.position.x, SUELDA + DESCANSA) < SUELDA
		for lugar in modelo.marcas("soldadura") if suelda else PackedVector3Array():
			particulas.bocanada(lugar, 0.1, Color.WHITE, 0.12, 0.05, 0.0, 1.7)
			for i in 2:
				particulas.chispa(lugar, _salta(1.6, 0.8, 3.0), randf_range(0.2, 0.45), 0.016)
		_cuenta += 1


## El polvo de empezar una obra o de quitarle los andamios.
func levantar_polvo(zona: Rect2i) -> void:
	for celda in BuscadorRutas.contorno(zona.grow(1)):
		var suerte := absi(hash(celda)) % 100 / 100.0
		particulas.bocanada(Vector3(celda.x + 0.5, 0.2, celda.y + 0.5), 0.8 + suerte * 0.6, Color(COLOR_POLVAREDA, 0.5), 0.3, 1.0 + suerte * 0.5)


## Las granadas de humo. Al cargar una partida, la nube aparece ya formada aunque esté en pausa.
func nublar(humos: Array[Dictionary], tick: int, delta: float) -> void:
	_desde_la_humareda += delta
	var toca := delta > 0.0 and _desde_la_humareda >= PAUSA_HUMAREDA
	if toca:
		_desde_la_humareda = 0.0
	if humos.is_empty():
		_nubes.clear()
		return
	for humo in humos:
		var cual := [humo.desde, humo.lugar]
		if _nubes.has(cual) and (not toca or humo.hasta - tick < DURA_BOCANADA * 0.6 * Simulacion.TICKS_POR_SEGUNDO):
			continue
		var nueva := not _nubes.has(cual)
		_nubes[cual] = true
		for i in BOCANADAS * 5 if nueva else BOCANADAS:
			# Repartidas parejo por todo el círculo que tapa.
			_cuenta += 1
			var orilla: float = sqrt(fposmod(_cuenta * 0.7549, 1.0)) * (humo.radio - 0.6)
			var lugar: Vector2 = humo.lugar + Vector2.from_angle(_cuenta * 2.4) * orilla
			particulas.bocanada(Vector3(lugar.x, 0.8 + fposmod(_cuenta * 0.37, 1.0) * 1.2, lugar.y),
				DURA_BOCANADA * (0.7 + 0.3 * fposmod(_cuenta * 0.71, 1.0)), COLOR_HUMAREDA, 1.0, 2.6, 0.15, 0.0, Vector3.ZERO, 2.5,
				randf() * 0.4 if nueva else 0.0)


## De cuántos lugares sale el humo.
static func focos_de(dano: float) -> int:
	return 0 if dano < VistaEdificios.DANO_HUMO else 1 + int(dano >= 0.45) + int(dano >= VistaEdificios.DANO_FUEGO)


## Siempre los mismos en cada edificio, repartidos por su azotea.
static func _foco(edificio: Edificio, cual: int) -> Vector3:
	var suerte := absi(hash([edificio.id, cual]))
	var parte := Vector2(suerte % 100, suerte / 100 % 100) / 100.0 - Vector2.ONE * 0.5
	var lugar := edificio.centro() + parte * Vector2(edificio.zona.size) * 0.65
	return Vector3(lugar.x, edificio.datos.altura * 0.75 * edificio.avance, lugar.y)


## Un vehículo que estalla. Lo que traía adentro sigue tronando un momento.
func explotar(lugar: Vector2, mapa: MapaSim) -> void:
	crateres.marcar(mapa, lugar, 2.3)
	_estallido(mapa, lugar, 1.7, true)
	var centro := Vector3(lugar.x, 1.0, lugar.y)
	for i in 12:
		particulas.pedazo(centro, _salta(1.0, 4.0, 12.0), randf_range(0.08, 0.26), COLOR_LAMINA.lightened(randf() * 0.12), randf_range(2.4, 4.0), randf_range(1.4, 3.0))
	for i in 4:
		particulas.espera = 0.25 + i * 0.28 + randf() * 0.2
		var parte := centro + Vector3(randf() - 0.5, 0.2, randf() - 0.5) * 1.6
		particulas.bocanada(parte, 0.12, Color.WHITE, 0.25, 0.7, 0.0, 1.7)
		particulas.bocanada(parte, randf_range(0.8, 1.4), COLOR_HUMO, 0.3, randf_range(0.7, 1.1), 1.2, 1.1, _salta(0.5, 2.0, 5.0), 3.4)
		for k in 5:
			particulas.chispa(parte, _salta(0.9, 5.0, 13.0), randf_range(0.3, 0.8))
	particulas.espera = 0.0
	explosiones.append({lugar = lugar, radio = 2.6})


func balas_visibles() -> int:
	return _balas.size()


func actualizar(delta: float) -> void:
	particulas.actualizar(delta)
	_apagar_luces(delta)
	var sitios: Array[Array] = []
	for bala in _balas:
		bala.edad += delta
	_balas = _balas.filter(func(b: Dictionary) -> bool: return b.edad < b.dura)
	for bala in _balas:
		if bala.edad < 0.0:
			# La granada todavía va en la mano.
			continue
		var trayecto: Vector3 = bala.hasta - bala.desde
		var largo := minf(bala.largo, trayecto.length())
		var punta: Vector3 = bala.desde + trayecto * (bala.edad / bala.dura)
		if bala.sube > 0.0:
			var avance: float = bala.edad / bala.dura
			while delta > 0.0 and bala.get("estela", INF) < minf(avance, MOTOR) * trayecto.length():
				var parte: float = bala.estela / trayecto.length()
				particulas.bocanada(bala.desde + trayecto * parte + Vector3.UP * bala.sube * 4.0 * parte * (1.0 - parte),
					randf_range(1.6, 2.6), Color(COLOR_HUMO_CLARO, 0.42), 0.16, 0.75, 0.3)
				bala.estela += ESTELA_DE_SALVA
			punta.y += bala.sube * 4.0 * avance * (1.0 - avance)
			trayecto.y += bala.sube * 4.0 * (1.0 - 2.0 * avance)
		elif bala.has("estela") and delta > 0.0:
			while bala.estela < bala.edad / bala.dura * trayecto.length():
				particulas.bocanada(bala.desde + trayecto.normalized() * bala.estela, randf_range(0.8, 1.4), Color(COLOR_HUMO_CLARO, 0.4), 0.08, 0.34, 0.2)
				bala.estela += ESTELA
		var forma := Basis.looking_at(trayecto) \
			* Basis.from_scale(Vector3(bala.grosor, bala.grosor, largo))
		sitios.append([Transform3D(forma, punta), bala.color])
	_volcar(_grupo_balas, sitios)


func _apagar_luces(delta: float) -> void:
	for i in _luces.size():
		if _brillos[i].x <= 0.0:
			continue
		_brillos[i].x -= delta
		var queda := maxf(_brillos[i].x / _brillos[i].y, 0.0)
		_luces[i].visible = queda > 0.0
		_luces[i].light_energy = _luces[i].get_meta(&"fuerza") * queda * queda


func _disparo(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	var tirador := simulacion.unidad(evento.id)
	var modelo := unidades.modelo_de(evento.id)
	# El tirador pudo morir en este mismo tick.
	if tirador == null or modelo == null or not VistaUnidades.la_ve_el_jugador(simulacion, tirador):
		return
	var boca := modelo.boca_del_arma()
	modelo.disparar()
	if evento.has("llega"):
		if tirador.datos.arma.disparos_por_rafaga > 1:
			_cohete_de_salva(evento, simulacion, boca, modelo.global_basis.x)
		else:
			_tiro_curvo(evento, simulacion, boca)
		return
	var es_cohete: bool = evento.velocidad > 0.0
	if not es_cohete:
		_bala_recta(boca, evento, simulacion, tirador.bando)
		return
	var hasta := _a_donde(evento, simulacion)
	if boca.distance_to(hasta) < 0.5:
		return
	_balas.append({desde = boca, hasta = hasta, edad = 0.0, dura = boca.distance_to(hasta) / evento.velocidad,
		color = COLOR_COHETE, largo = 0.9, grosor = 0.16, sube = 0.0, estela = 0.6})
	if tirador.datos.arma.radio_explosion > 0.0:
		_fogonazo(boca, tirador.datos.arma.radio_explosion, boca.direction_to(hasta))
	else:
		# El soplo de un lanzacohetes sale hacia atrás.
		var atras := -boca.direction_to(hasta)
		particulas.bocanada(boca, 0.1, Color.WHITE, 0.14, 0.3, 0.0, 1.6)
		for i in 4:
			particulas.bocanada(boca + atras * 0.9, randf_range(0.7, 1.2), Color(COLOR_POLVAREDA, 0.5), 0.12, 0.6, 0.2, 0.0, atras * randf_range(3.0, 7.0), 3.6)


## Dónde se dibuja el blanco de un disparo: a qué altura está lo que vuela o quien se asoma.
func _a_donde(evento: Dictionary, simulacion: Simulacion) -> Vector3:
	var hasta := Vector3(evento.hasta.x, ALTURA_BLANCO, evento.hasta.y)
	hasta.y = altura_de(simulacion.volador(evento.blanco), hasta.y)
	var blanco := simulacion.unidad(evento.blanco)
	if blanco and blanco.dentro:
		hasta.y += VistaUnidades.pies_de(simulacion, blanco, 1.0).y
	return hasta


## A qué altura se dibuja lo que vuela. Con null, la que ya tenía.
static func altura_de(volador: Volador, si_no: float) -> float:
	var nave := volador as Aeronave
	return nave.datos.altura if nave else VistaDrones.ALTURA if volador else si_no


func _disparo_de_fortin(evento: Dictionary, simulacion: Simulacion) -> void:
	var modelo := edificios.modelo_de(evento.id)
	if modelo and modelo.visible and evento.has("llega"):
		_tiro_curvo(evento, simulacion, modelo.global_position + Vector3.UP)
	elif modelo and modelo.visible:
		_bala_recta(modelo.disparar(_cuenta), evento, simulacion, simulacion.edificio(evento.id).bando)


## Una bala con su destello. Una de cada tres es trazadora: brilla con el color de su ejército.
func _bala_recta(boca: Vector3, evento: Dictionary, simulacion: Simulacion, bando: int) -> void:
	var hasta := _a_donde(evento, simulacion)
	if boca.distance_to(hasta) < 0.5:
		return
	_cuenta += 1
	var trazadora := _cuenta % 3 == 0
	_balas.append({desde = boca, hasta = hasta, edad = 0.0, dura = boca.distance_to(hasta) / VELOCIDAD_BALA,
		color = _trazadora(colores[bando]) if trazadora else COLOR_BALA,
		largo = LARGO_BALA * (1.8 if trazadora else 0.8), grosor = 0.05 if trazadora else 0.022, sube = 0.0})
	var va := boca.direction_to(hasta)
	particulas.bocanada(boca + va * 0.1, 0.07, COLOR_HUMO_CLARO, 0.05, 0.14, 0.0, 0.8, va * 2.0)
	for i in 3:
		particulas.chispa(boca, (va + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.7) * randf_range(6.0, 13.0), 0.045, 0.035, Color(1.7, 0.72, 0.18), 0.0)
	if _cuenta % 4 == 0:
		particulas.bocanada(boca + va * 0.3, 0.7, Color(COLOR_HUMO_CLARO, 0.22), 0.06, 0.3, 0.4, 0.0, va * 1.5, 4.0)


## Su color, más vivo. En lineal y sin pasar mucho de 1: lo que brilla de más se ve blanco.
static func _trazadora(bando: Color) -> Color:
	return Color.from_hsv(bando.h, 0.88, 1.0).srgb_to_linear() * 1.25


## Una granada de mano sale de donde está el soldado, sin fogonazo.
func _lanzamiento(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	var modelo := unidades.modelo_de(evento.id)
	if modelo == null or not modelo.visible:
		return
	var desde := modelo.global_position + Vector3.UP * 1.7
	var hasta := Vector3(evento.hasta.x, 0.15, evento.hasta.y)
	if desde.distance_to(hasta) < 0.5:
		return
	# Cae cuando dice la simulación: solo sale un poco después, cuando la suelta la mano.
	var suelta := modelo.lanzar(evento.hasta)
	_balas.append({desde = desde, hasta = hasta, edad = -suelta,
		dura = maxf(float(evento.llega - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO - suelta, 0.2),
		color = COLOR_HUMAREDA if evento.humo else COLOR_GRANADA, largo = 0.35, grosor = 0.2,
		sube = maxf(desde.distance_to(hasta) * CURVA, 2.0)})


## La granada sube, se ve pequeña en lo alto y cae donde dice su anillo.
func _tiro_curvo(evento: Dictionary, simulacion: Simulacion, boca: Vector3) -> void:
	var hasta := Vector3(evento.hasta.x, 0.2, evento.hasta.y)
	_balas.append({desde = boca, hasta = hasta, edad = 0.0,
		dura = float(evento.llega - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO, color = COLOR_GRANADA,
		largo = 0.7, grosor = 0.13, sube = boca.distance_to(hasta) * CURVA})
	_fogonazo(boca, evento.radio, (boca.direction_to(hasta) + Vector3.UP).normalized())


## Uno de los muchos de una batería: sale de un tubo cualquiera, con la llama para atrás y su estela.
func _cohete_de_salva(evento: Dictionary, simulacion: Simulacion, boca: Vector3, costado: Vector3) -> void:
	var hasta := Vector3(evento.hasta.x, 0.2, evento.hasta.y)
	var desde := boca + costado * randf_range(-TUBOS.x, TUBOS.x) + Vector3.UP * randf_range(-TUBOS.y, TUBOS.y)
	_balas.append({desde = desde, hasta = hasta, edad = 0.0,
		dura = float(evento.llega - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO, color = COLOR_COHETE,
		largo = 1.5, grosor = 0.17, sube = desde.distance_to(hasta) * CURVA, estela = 0.4})
	var va := (desde.direction_to(hasta) + Vector3.UP * CURVA * 4.0).normalized()
	particulas.bocanada(desde, 0.12, Color.WHITE, 0.2, 0.55, 0.0, 1.8)
	_alumbrar(desde + va, 8.0, 3.0, 0.14)
	# El soplo sale para atrás, pega en el piso y levanta una nube que tapa al camión.
	var atras := -va
	for i in 3:
		particulas.bocanada(desde + atras * (2.2 + i * 0.5), randf_range(1.4, 2.4), Color(COLOR_HUMO_CLARO, 0.5), 0.3, randf_range(0.9, 1.5), 0.5,
			0.7 if i == 0 else 0.0, atras * randf_range(4.0, 9.0) + _salta(0.4, 0.5, 1.5), 3.4)
	particulas.bocanada(Vector3(desde.x, 0.2, desde.z) + Vector3(atras.x, 0.0, atras.z) * 2.6, randf_range(1.6, 2.6), Color(COLOR_POLVAREDA, 0.45), 0.5, 1.8, 0.25, 0.0,
		Vector3(atras.x, 0.1, atras.z) * randf_range(2.0, 5.0), 2.8)


## Llamarada y polvo de un arma grande. El soplo levanta la tierra de abajo.
func _fogonazo(boca: Vector3, fuerza: float, hacia: Vector3) -> void:
	particulas.bocanada(boca + hacia * 0.1 * fuerza, 0.13, Color.WHITE, 0.12 * fuerza, 0.34 * fuerza, 0.0, 1.7)
	_alumbrar(boca + hacia, 3.0 * fuerza, 3.0, 0.16)
	for i in 4:
		particulas.bocanada(boca, randf_range(0.6, 1.1), Color(COLOR_HUMO_CLARO, 0.5), 0.08 * fuerza, 0.34 * fuerza, SUBIDA * 0.4,
			0.9 if i < 2 else 0.0, hacia * (2.0 + 2.0 * i) + Vector3(randf() - 0.5, 0.0, randf() - 0.5), 3.6)
	for i in 5:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, (i + randf()) * TAU / 5.0)
		particulas.bocanada(Vector3(boca.x, 0.15, boca.z), randf_range(0.7, 1.2), Color(COLOR_POLVAREDA, 0.4), 0.1 * fuerza, 0.36 * fuerza, 0.1, 0.0,
			(lado + hacia * 0.5) * fuerza, 3.0)
	retumba.emit(Vector2(boca.x, boca.z), 0.1 * fuerza)


func _volcar(grupo: MultiMesh, piezas: Array[Array]) -> void:
	if piezas.size() > grupo.instance_count:
		grupo.instance_count = nearest_po2(piezas.size())
	for i in piezas.size():
		grupo.set_instance_transform(i, piezas[i][0])
		grupo.set_instance_color(i, piezas[i][1])
	grupo.visible_instance_count = piezas.size()


func _material_bala() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://vista/efectos/bala.gdshader")
	material.render_priority = 5
	return material


func _crear_grupo(malla: PrimitiveMesh, material: Material) -> MultiMesh:
	malla.material = material
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_colors = true
	grupo.mesh = malla
	grupo.instance_count = 128
	grupo.visible_instance_count = 0
	grupo.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = grupo
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return grupo
