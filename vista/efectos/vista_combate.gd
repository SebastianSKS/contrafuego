class_name VistaCombate
extends Node3D
## Balas, fogonazos, polvo y explosiones a partir de los eventos de la simulación.

const VELOCIDAD_BALA := 160.0
const LARGO_BALA := 2.2
const COLOR_BALA := Color(1.0, 0.86, 0.5, 0.95)
const COLOR_COHETE := Color(1.0, 0.7, 0.4, 1.0)
const COLOR_FOGONAZO := Color(1.0, 0.8, 0.4, 0.95)
const COLOR_POLVO := Color(0.5, 0.4, 0.27, 0.6)
const COLOR_ESQUIRLA := Color(0.55, 0.49, 0.38, 0.75)
const COLOR_HERIDA := Color(0.55, 0.1, 0.08, 0.85)
const COLOR_EXPLOSION := Color(1.0, 0.55, 0.2, 0.9)
const COLOR_POLVAREDA := Color(0.5, 0.43, 0.33, 0.75)
const COLOR_HUMO := Color(0.1, 0.09, 0.08, 0.9)
const COLOR_HUMO_CLARO := Color(0.3, 0.28, 0.26, 0.6)
## Segundos entre una bocanada y otra de un edificio dañado.
const PAUSA_HUMO := 0.3
## Metros por segundo a los que sube el humo negro.
const SUBIDA := 1.5
## Segundos entre una chispa y otra de quien suelda, y los que suelda y descansa.
const PAUSA_TALLER := 0.09
const SUELDA := 1.5
const DESCANSA := 1.9
const ALTURA_BLANCO := 1.1
const COLOR_HUMAREDA := Color(0.56, 0.57, 0.56, 0.9)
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

## De aquí salen los disparos de los fortines.
var edificios: VistaEdificios
## Y de aquí los de los helicópteros.
var aire: VistaAire
## {desde, hasta, edad, dura, color, largo, grosor, sube}. "sube" es la altura de su curva.
var _balas: Array[Dictionary] = []
## {lugar, edad, dura, color, radio_inicial, radio_final, datos, sube}
var _bolas: Array[Dictionary] = []
var _grupo_balas: MultiMesh
var _grupo_bolas: MultiMesh
var _crateres := Crateres.new()
var _cuenta := 0
var _desde_el_humo := 0.0
var _desde_la_humareda := 0.0
var _desde_el_fuego := 0.0
var _desde_el_taller := 0.0
var _reloj_taller := 0.0
## Nubes que ya se empezaron a dibujar, por el tick en que salieron y su lugar.
var _nubes: Dictionary[Array, bool] = {}


func _ready() -> void:
	add_child(_crateres)
	_grupo_balas = _crear_grupo(BoxMesh.new(), _material_bala())
	var bocanada := QuadMesh.new()
	# El dibujo llena dos tercios de la hoja: así el humo mide lo que se le pide.
	bocanada.size = Vector2(3, 3)
	var humo := ShaderMaterial.new()
	humo.shader = preload("res://vista/efectos/humo.gdshader")
	humo.set_shader_parameter(&"hoja", preload("res://arte/texturas/humo.png"))
	humo.render_priority = 5
	_grupo_bolas = _crear_grupo(bocanada, humo)


func mostrar(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	match evento.tipo:
		Simulacion.Evento.DISPARO when evento.id < 0:
			_disparo_de_fortin(evento, simulacion)
		Simulacion.Evento.DISPARO when simulacion.aviacion.nave(evento.id) != null:
			if aire.modelo_de(evento.id) and aire.modelo_de(evento.id).visible:
				_bala_recta(aire.boca(evento.id), evento, simulacion)
		Simulacion.Evento.DISPARO:
			_disparo(evento, simulacion, unidades)
		Simulacion.Evento.LANZA:
			_lanzamiento(evento, simulacion, unidades)
		Simulacion.Evento.IMPACTO:
			var lugar := Vector3(evento.lugar.x, 0.1, evento.lugar.y)
			if evento.proyectil:
				# La nube llena más o menos lo que dañó.
				var tamano := maxf(evento.radio * 0.55, 1.0)
				_estallido(lugar, tamano)
				_crateres.marcar(simulacion.mapa, evento.lugar, 1.1 * lerpf(1.0, tamano, 0.6))
			elif evento.en_cobertura:
				_bola(lugar + Vector3.UP * 0.8, 0.35, COLOR_ESQUIRLA, 0.08, 0.4)
			elif evento.acierta:
				_bola(lugar + Vector3.UP * ALTURA_BLANCO, 0.18, COLOR_HERIDA, 0.08, 0.28)
			else:
				_bola(lugar, 0.4, COLOR_POLVO, 0.1, 0.5)


## Fuego un instante, tierra que salta y humo negro que sube.
func _estallido(lugar: Vector3, tamano: float) -> void:
	_bola(lugar + Vector3.UP * 0.4, 0.35, COLOR_EXPLOSION, 0.5 * tamano, 1.7 * tamano)
	for i in 5:
		var giro := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0 + _cuenta)
		_bola(lugar + (giro * 0.9 + Vector3.UP * 0.3) * tamano, 0.8 + 0.1 * i, COLOR_POLVO, 0.3 * tamano, 1.0 * tamano)
	for i in 3:
		_bola(lugar + Vector3.UP * (0.7 + 0.7 * i) * tamano, 1.8 + 0.6 * i, COLOR_HUMO, 0.6 * tamano, (1.4 + 0.3 * i) * tamano, SUBIDA)


## Una bomba de fuego que cae: bola grande, chorros hacia los lados y suelo quemado.
func incendiar(evento: Dictionary, mapa: MapaSim) -> void:
	var lugar := Vector3(evento.lugar.x, 0.4, evento.lugar.y)
	var radio: float = evento.radio
	_bola(lugar + Vector3.UP * 0.6, 0.5, COLOR_EXPLOSION, 0.25 * radio, 0.75 * radio, 2.0)
	for i in 7:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 7.0 + _cuenta)
		_bola(lugar + lado * radio * 0.55, 0.6 + 0.08 * i, COLOR_EXPLOSION, 0.3, 0.4 * radio, 1.2)
	for i in 3:
		_bola(lugar + Vector3.UP * (1.4 + 1.1 * i), 2.6 + 0.6 * i, COLOR_HUMO, 0.8, (0.45 + 0.1 * i) * radio, SUBIDA * 1.5)
	_crateres.marcar(mapa, evento.lugar, radio * 0.8)


## Lo que sigue ardiendo. Se va apagando al final.
func arder(fuegos: Array[Dictionary], tick: int, delta: float) -> void:
	_desde_el_fuego += delta
	if fuegos.is_empty() or delta <= 0.0 or _desde_el_fuego < PAUSA_FUEGO:
		return
	_desde_el_fuego = 0.0
	for fuego in fuegos:
		var queda := clampf(float(fuego.hasta - tick) / (fuego.hasta - fuego.desde) * 2.0, 0.35, 1.0)
		for i in LLAMAS:
			var orilla: float = sqrt(fposmod(_cuenta * 0.7549, 1.0)) * (fuego.radio - 0.7)
			var lugar: Vector2 = fuego.lugar + Vector2.from_angle(_cuenta * 2.4) * orilla
			_bola(Vector3(lugar.x, 0.45, lugar.y), 0.5 + 0.35 * fposmod(_cuenta * 0.37, 1.0), COLOR_EXPLOSION, 1.15 * queda, 0.3, 2.4)
		if _cuenta % 3 == 0:
			_bola(Vector3(fuego.lugar.x + sin(_cuenta), 1.6, fuego.lugar.y + cos(_cuenta)), 2.4, COLOR_HUMO, 0.5, 1.7 * queda, SUBIDA * 1.4)


## Un dron que se estrelló o una mina.
func estallar(lugar: Vector2, mapa: MapaSim) -> void:
	_estallido(Vector3(lugar.x, 0.1, lugar.y), 1.3)
	_crateres.marcar(mapa, lugar, 1.4)


## Costales o alambre que se deshacen.
func deshacer(lugar: Vector2) -> void:
	for i in 5:
		_bola(Vector3(lugar.x + sin(i * 2.4), 0.4, lugar.y + cos(i * 2.4)), 0.7 + 0.1 * i, COLOR_POLVO, 0.3, 1.2)


## Un muro que se abre o un árbol que se troza.
func romper(lugar: Vector2, es_arbol: bool) -> void:
	for i in 4 if es_arbol else 8:
		var alto := 0.3 + (i % 3) * (0.3 if es_arbol else 0.7)
		_bola(Vector3(lugar.x + sin(i * 2.4) * 0.6, alto, lugar.y + cos(i * 2.4) * 0.6), 0.8 + 0.12 * i,
			COLOR_POLVO if es_arbol else COLOR_POLVAREDA, 0.3, 1.3)


## Un puente que se hunde.
func derrumbe_puente(puente: Puente) -> void:
	for i in puente.celdas.size():
		var celda := puente.celdas[i]
		var suerte := absi(hash(celda)) % 100 / 100.0
		_bola(Vector3(celda.x + 0.5, 0.3 + suerte, celda.y + 0.5), 1.2 + suerte * 1.2, COLOR_POLVAREDA, 0.4, 1.4 + suerte)


## El humo de un dron derribado, en el aire.
func averia(lugar: Vector2, altura := VistaDrones.ALTURA) -> void:
	var alto := Vector3(lugar.x, altura, lugar.y)
	_bola(alto, 0.25, COLOR_EXPLOSION, 0.2, 0.7)
	_bola(alto, 1.4, COLOR_HUMO, 0.3, 1.0, SUBIDA)


## Explosiones repartidas por todo el edificio que cae.
func derrumbe(edificio: Edificio) -> void:
	var centro := Vector3(edificio.centro().x, 0.8, edificio.centro().y)
	for i in 9:
		var lugar := centro + Vector3(i % 3 - 1, i % 2 * 0.8, i / 3 - 1) * 1.7
		_bola(lugar, 0.4 + 0.08 * i, COLOR_EXPLOSION, 0.5, 2.4)
		_bola(lugar + Vector3.UP * 1.5, 3.2 + 0.3 * i, COLOR_HUMO, 0.9, 3.0, SUBIDA)


## La polvareda de una casa que se viene abajo: sale por los cuatro costados.
func derrumbe_casa(zona: Rect2i, altura: float) -> void:
	for celda in BuscadorRutas.contorno(zona):
		var suerte := absi(hash(celda)) % 100 / 100.0
		var lugar := Vector3(celda.x + 0.5, 0.5 + suerte * 0.8, celda.y + 0.5)
		_bola(lugar, 1.6 + suerte * 1.4, COLOR_POLVAREDA, 0.5, 1.8 + suerte * 1.4)
		if suerte > 0.6:
			_bola(lugar + Vector3.UP * altura * 0.6, 1.2 + suerte, COLOR_POLVAREDA, 0.6, 2.6)


## El humo de los edificios dañados que el jugador conoce, y las llamas de los que están
## por caer. Con delta 0, en pausa, no sale nada.
func humear(edificios: Array[Edificio], delta: float) -> void:
	_desde_el_humo += delta
	if delta <= 0.0 or _desde_el_humo < PAUSA_HUMO:
		return
	_desde_el_humo = 0.0
	for edificio in edificios:
		if edificio.vida <= 0.0 or not VistaEdificios.lo_conoce_el_jugador(edificio):
			continue
		var dano := VistaEdificios.dano_de(edificio)
		if dano < VistaEdificios.DANO_HUMO:
			continue
		var arde := dano >= VistaEdificios.DANO_FUEGO
		for i in focos_de(dano):
			var foco := _foco(edificio, i)
			_bola(foco, lerpf(2.2, 3.8, dano), COLOR_HUMO if arde else COLOR_HUMO_CLARO, 0.35, lerpf(1.0, 2.1, dano), SUBIDA)
			if arde:
				_bola(foco + Vector3(sin(_cuenta * 1.7), 0.0, cos(_cuenta * 2.3)) * 0.35, 0.55, COLOR_EXPLOSION, 0.55, 0.2, 1.2)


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
				_bola(lugar, 2.4, COLOR_HUMO_CLARO, 0.14, 0.62, SUBIDA * 0.7)
		var suelda := fmod(_reloj_taller + modelo.position.x, SUELDA + DESCANSA) < SUELDA
		for lugar in modelo.marcas("soldadura") if suelda else PackedVector3Array():
			_bola(lugar + Vector3(sin(_cuenta * 2.4), cos(_cuenta * 1.7), cos(_cuenta * 2.4)) * 0.08, 0.1, COLOR_FOGONAZO, 0.2, 0.05)
			_bola(lugar, 0.35, COLOR_BALA, 0.03, 0.06, -1.6)
		_cuenta += 1


## El polvo de empezar una obra o de quitarle los andamios.
func levantar_polvo(zona: Rect2i) -> void:
	for celda in BuscadorRutas.contorno(zona.grow(1)):
		var suerte := absi(hash(celda)) % 100 / 100.0
		_bola(Vector3(celda.x + 0.5, 0.2, celda.y + 0.5), 0.8 + suerte * 0.6, Color(COLOR_POLVAREDA, 0.5), 0.3, 1.0 + suerte * 0.5)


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
		var cuantas := BOCANADAS if _nubes.has(cual) else BOCANADAS * 5
		_nubes[cual] = true
		for i in cuantas:
			# Repartidas parejo por todo el círculo que tapa.
			var orilla: float = sqrt(fposmod(_cuenta * 0.7549, 1.0)) * (humo.radio - 0.6)
			var lugar: Vector2 = humo.lugar + Vector2.from_angle(_cuenta * 2.4) * orilla
			_bola(Vector3(lugar.x, 0.8 + fposmod(_cuenta * 0.37, 1.0) * 1.2, lugar.y),
				DURA_BOCANADA * (0.7 + 0.3 * fposmod(_cuenta * 0.71, 1.0)), COLOR_HUMAREDA, 1.0, 2.4, 0.15)


## De cuántos lugares sale el humo.
static func focos_de(dano: float) -> int:
	return 0 if dano < VistaEdificios.DANO_HUMO else 1 + int(dano >= 0.45) + int(dano >= VistaEdificios.DANO_FUEGO)


## Siempre los mismos en cada edificio, repartidos por su azotea.
static func _foco(edificio: Edificio, cual: int) -> Vector3:
	var suerte := absi(hash([edificio.id, cual]))
	var parte := Vector2(suerte % 100, suerte / 100 % 100) / 100.0 - Vector2.ONE * 0.5
	var lugar := edificio.centro() + parte * Vector2(edificio.zona.size) * 0.65
	return Vector3(lugar.x, edificio.datos.altura * 0.75 * edificio.avance, lugar.y)


## Un vehículo que estalla.
func explotar(lugar: Vector2, mapa: MapaSim) -> void:
	_crateres.marcar(mapa, lugar, 2.3)
	var centro := Vector3(lugar.x, 1.0, lugar.y)
	for i in 4:
		var parte := centro + Vector3(i % 2 - 0.5, i * 0.3, i / 2 - 0.5) * 1.2
		_bola(parte, 0.35 + 0.08 * i, COLOR_EXPLOSION, 0.5, 2.1)
		_bola(parte + Vector3.UP, 3.0 + 0.6 * i, COLOR_HUMO, 0.8, 2.3, SUBIDA)


func crateres() -> int:
	return _crateres.cuantos()


func balas_visibles() -> int:
	return _balas.size()


func actualizar(delta: float) -> void:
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
			punta.y += bala.sube * 4.0 * avance * (1.0 - avance)
			trayecto.y += bala.sube * 4.0 * (1.0 - 2.0 * avance)
		var forma := Basis.looking_at(trayecto) \
			* Basis.from_scale(Vector3(bala.grosor, bala.grosor, largo))
		sitios.append([Transform3D(forma, punta), bala.color])
	_volcar(_grupo_balas, sitios)
	sitios = []
	for bola in _bolas:
		bola.edad += delta
	_bolas = _bolas.filter(func(b: Dictionary) -> bool: return b.edad < b.dura)
	for bola in _bolas:
		var avance: float = bola.edad / bola.dura
		var radio := lerpf(bola.radio_inicial, bola.radio_final, ease(avance, 0.4))
		# Se mantiene espeso y se desvanece al final.
		sitios.append([Transform3D(Basis.from_scale(Vector3.ONE * radio), bola.lugar + Vector3(0.35, 1.0, 0.1) * bola.sube * bola.edad),
			Color(bola.color, bola.color.a * (1.0 - avance * avance)), bola.datos])
	_volcar(_grupo_bolas, sitios)


func _disparo(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	var tirador := simulacion.unidad(evento.id)
	var modelo := unidades.modelo_de(evento.id)
	# El tirador pudo morir en este mismo tick.
	if tirador == null or modelo == null or not VistaUnidades.la_ve_el_jugador(simulacion, tirador):
		return
	var boca := modelo.boca_del_arma()
	modelo.disparar()
	if evento.has("llega"):
		_tiro_curvo(evento, simulacion, boca)
		return
	var hasta := Vector3(evento.hasta.x, ALTURA_BLANCO, evento.hasta.y)
	hasta.y = altura_de(simulacion.volador(evento.blanco), hasta.y)
	var blanco := simulacion.unidad(evento.blanco)
	if blanco and blanco.dentro:
		hasta.y += VistaUnidades.pies_de(simulacion, blanco, 1.0).y
	if boca.distance_to(hasta) < 0.5:
		return
	var es_cohete: bool = evento.velocidad > 0.0
	var velocidad: float = evento.velocidad if es_cohete else VELOCIDAD_BALA
	_balas.append({desde = boca, hasta = hasta, edad = 0.0, dura = boca.distance_to(hasta) / velocidad,
		color = COLOR_COHETE if es_cohete else COLOR_BALA,
		largo = 0.9 if es_cohete else LARGO_BALA, grosor = 0.16 if es_cohete else 0.045, sube = 0.0})
	if tirador.datos.arma.radio_explosion > 0.0:
		_fogonazo(boca, tirador.datos.arma.radio_explosion)
	_bola(boca, 0.07, COLOR_FOGONAZO, 0.22 if es_cohete else 0.13, 0.05)


## A qué altura se dibuja lo que vuela. Con null, la que ya tenía.
static func altura_de(volador: Volador, si_no: float) -> float:
	var nave := volador as Aeronave
	return nave.datos.altura if nave else VistaDrones.ALTURA if volador else si_no


func _disparo_de_fortin(evento: Dictionary, simulacion: Simulacion) -> void:
	var modelo := edificios.modelo_de(evento.id)
	if modelo and modelo.visible and evento.has("llega"):
		_tiro_curvo(evento, simulacion, modelo.global_position + Vector3.UP)
	elif modelo and modelo.visible:
		_bala_recta(modelo.disparar(_cuenta), evento, simulacion)


## Un tiro que no sale de una unidad.
func _bala_recta(boca: Vector3, evento: Dictionary, simulacion: Simulacion) -> void:
	var hasta := Vector3(evento.hasta.x, ALTURA_BLANCO, evento.hasta.y)
	var blanco := simulacion.unidad(evento.blanco)
	if blanco and blanco.dentro:
		hasta.y += VistaUnidades.pies_de(simulacion, blanco, 1.0).y
	if boca.distance_to(hasta) < 0.5:
		return
	_balas.append({desde = boca, hasta = hasta, edad = 0.0, dura = boca.distance_to(hasta) / VELOCIDAD_BALA,
		color = COLOR_BALA, largo = LARGO_BALA, grosor = 0.045, sube = 0.0})
	_bola(boca, 0.07, COLOR_FOGONAZO, 0.13, 0.05)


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
	_fogonazo(boca, evento.radio)


## Llamarada y polvo de un arma grande.
func _fogonazo(boca: Vector3, fuerza: float) -> void:
	_bola(boca, 0.14, COLOR_EXPLOSION, 0.12 * fuerza, 0.3 * fuerza)
	for i in 3:
		_bola(boca + Vector3(sin(i * 2.1 + _cuenta), 0.1 * i, cos(i * 2.1 + _cuenta)) * 0.12 * fuerza, 0.9 + 0.3 * i,
			COLOR_POLVAREDA, 0.1 * fuerza, 0.42 * fuerza, SUBIDA * 0.4)


func _bola(lugar: Vector3, dura: float, color: Color, desde: float, hasta: float, sube := 0.0) -> void:
	_cuenta += 1
	var arde := 1.0 if color == COLOR_EXPLOSION or color == COLOR_FOGONAZO else 0.0
	_bolas.append({lugar = lugar, edad = 0.0, dura = dura, color = color,
		radio_inicial = desde, radio_final = hasta,
		datos = Color(_cuenta % 4, _cuenta * 2.4, arde), sube = sube})


func _volcar(grupo: MultiMesh, piezas: Array[Array]) -> void:
	if piezas.size() > grupo.instance_count:
		grupo.instance_count = nearest_po2(piezas.size())
	for i in piezas.size():
		grupo.set_instance_transform(i, piezas[i][0])
		grupo.set_instance_color(i, piezas[i][1])
		if grupo.use_custom_data:
			grupo.set_instance_custom_data(i, piezas[i][2])
	grupo.visible_instance_count = piezas.size()


func _material_bala() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 5
	return material


func _crear_grupo(malla: PrimitiveMesh, material: Material) -> MultiMesh:
	malla.material = material
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_colors = true
	grupo.use_custom_data = material is ShaderMaterial
	grupo.mesh = malla
	grupo.instance_count = 128
	grupo.visible_instance_count = 0
	grupo.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = grupo
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return grupo
