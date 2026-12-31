class_name VistaUnidades
extends Node3D
## Dibuja las unidades de la simulación y los anillos de las seleccionadas.

const RAPIDEZ_GIRO := 12.0
## Sobre el escombro se camina un poco más arriba, para no hundirse en él.
const ALTURA_ESCOMBRO := 0.38
const ALTURA_TRONCO := 0.3
## Un puente caído se cruza sobre sus tramos hundidos.
const ALTURA_VADO := 0.12
## Y sobre los costales, al saltarlos.
const ALTURA_COSTALES := 0.5
## Un preso pasa un muro bajo por encima. Los soldados lo brincan: eso va en su animación.
const ALTURA_BARDA := 0.95
## Quien recibió fuego hace menos de esto corre agachado.
const TICKS_APURADO := 3 * Simulacion.TICKS_POR_SEGUNDO
const RAPIDEZ_SUBIDA := 9.0
## Dónde se para quien se asoma a una ventana, desde el puesto de costales.
const EN_LA_VENTANA := Vector3(0.0, 0.28, 0.42)
## Sobre la parte de atrás de un tanque, y hacia dónde mira cada quien desde ahí.
const ASIENTOS: Array[Vector3] = [Vector3(-0.98, 1.4, 1.95), Vector3(0.98, 1.4, 1.95), Vector3(-0.34, 1.4, 2.08), Vector3(0.34, 1.4, 2.08)]
const MIRAN: Array[float] = [PI * 0.55, -PI * 0.55, PI * 0.9, -PI * 0.9]
const COLOR_ANILLO := Color(0.86, 0.88, 0.77, 0.9)
## Segundos que tarda en salir de su edificio quien se acaba de reclutar, a pie o rodando, y
## los que espera a que salga el de adelante.
const SALE_EN: Array[float] = [0.9, 1.5]
const TURNO := 0.3
## Segundos que tarda en verse la sangre debajo de un herido.
const SANGRA_EN := 0.9
## Metros adentro de la fachada desde donde sale.
const ADENTRO: Array[float] = [0.9, 1.8]
## Más lejos que esto de la fachada no salió de ahí.
const JUNTO_A_LA_PUERTA := 3.5

var manchas: Manchas
var caidos := Caidos.new()
var _modelos: Dictionary[int, ModeloUnidad] = {}
var _anillos: Dictionary[int, MeshInstance3D] = {}
var _malla_anillo: TorusMesh
var _malla_anillo_vehiculo: TorusMesh
## Los costales de cada ventana ocupada que el jugador ve.
var _puestos := MultiMesh.new()
## Los que van saliendo del edificio donde se reclutaron: de dónde vienen (x, y) y los
## segundos que llevan (z). Menos de 0: esperan su turno adentro.
var _salen: Dictionary[int, Vector3] = {}
## Segundos que lleva tirado cada herido.
var _sangran: Dictionary[int, float] = {}
## El id más alto que ya se dibujó. 0 antes de la primera vez: a los que ya estaban al empezar
## o al cargar una partida no se les ve salir.
var _mayor := 0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = COLOR_ANILLO
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = 9
	_malla_anillo = _crear_anillo(0.58, material)
	# Rodea el casco completo, que es más largo que ancho.
	_malla_anillo_vehiculo = _crear_anillo(2.2, material)
	_puestos.transform_format = MultiMesh.TRANSFORM_3D
	_puestos.use_colors = true
	_puestos.mesh = Figuras.malla(PiezasMapa.FIGURAS, "ventana_tomada")
	_puestos.instance_count = Simulacion.TROPAS_MAXIMAS * 2
	for i in _puestos.instance_count:
		_puestos.set_instance_color(i, Color.WHITE)
	_puestos.visible_instance_count = 0
	_puestos.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = _puestos
	add_child(nodo)
	add_child(caidos)


## "fraccion" es cuánto falta, de 0 a 1, para el siguiente tick.
## Los enemigos que el jugador no ve no se dibujan.
func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], elegidas: Seleccion,
		fraccion: float, delta: float) -> void:
	var tomadas := 0
	var camara := get_viewport().get_camera_3d()
	var antes := _mayor
	var nuevas := 0
	for unidad in simulacion.unidades:
		if not _modelos.has(unidad.id):
			_crear(unidad, facciones[unidad.bando].color)
			if antes and unidad.id > antes and _viene_de_adentro(simulacion, unidad, nuevas):
				nuevas += 1
			_mayor = maxi(_mayor, unidad.id)
		var modelo := _modelos[unidad.id]
		modelo.visible = la_ve_el_jugador(simulacion, unidad)
		var lugar := lugar_visible(unidad, fraccion)
		var sale := 0.0
		if _salen.has(unidad.id):
			sale = _salen[unidad.id].z
			modelo.visible = modelo.visible and sale >= 0.0
			lugar = _saliendo(unidad, lugar, delta)
		var piso := 0.0 if unidad.brincando() else _altura_del_piso(simulacion, unidad, Vector2i(lugar.floor()))
		modelo.position = Vector3(lugar.x,
			lerpf(modelo.position.y, piso, 1.0 - exp(-RAPIDEZ_SUBIDA * delta)), lugar.y)
		var de_frente := false
		if unidad.dentro:
			var hacia := simulacion.casa(unidad.dentro).hacia_afuera(unidad.posicion)
			de_frente = camara != null and Vector3(hacia.x, 0.0, hacia.y).dot(camara.global_basis.z) > 0.0
			modelo.position = pies_de(simulacion, unidad, fraccion)
			if unidad.en_azotea or VistaCasas.esta_abierta(unidad.dentro):
				de_frente = false
			elif modelo.visible and tomadas < _puestos.instance_count:
				_puestos.set_instance_transform(tomadas, VistaCasas.puesto_en(simulacion.casa(unidad.dentro), unidad.posicion))
				tomadas += 1
		modelo.asomar(de_frente or _salen.has(unidad.id))
		var frente := _frente(simulacion, unidad) if modelo.mira_a == Vector2.INF else modelo.mira_a - lugar
		var mira := atan2(-frente.x, -frente.y)
		# El casco de un vehículo va por su lado: su espalda es la de la simulación.
		var giro := atan2(-unidad.mirando.x, -unidad.mirando.y) if unidad.datos.es_vehiculo else mira
		modelo.rotation.y = lerp_angle(modelo.rotation.y, giro, 1.0 - exp(-RAPIDEZ_GIRO * delta))
		modelo.apuntar(mira, delta)
		var caido := _en_sus_manos(simulacion, unidad)
		modelo.tender(false)
		modelo.rendir(false)
		modelo.arrastrar(unidad.sujeta)
		modelo.atender(caido != null)
		modelo.pilotar(unidad.dron != 0)
		modelo.cargar(unidad.carga > 0)
		modelo.trabajar(trabaja(simulacion, unidad))
		modelo.encarar(caido == null and unidad.dron == 0 and not unidad.sujeta and _apunta(simulacion, unidad))
		modelo.agachar(_se_agacha(simulacion, unidad))
		modelo.tirarse(_se_tira(simulacion, unidad))
		# Quien se repliega corre erguido, a todo lo que da.
		modelo.apurar(simulacion.tick - unidad.bajo_fuego_en < TICKS_APURADO and not Repliegue.va(unidad))
		modelo.brincar(unidad.brinco_dura * Simulacion.DURACION_TICK if unidad.brincando() else 0.0)
		var rapidez := unidad.posicion.distance_to(unidad.posicion_anterior) * Simulacion.TICKS_POR_SEGUNDO
		if sale > 0.0:
			rapidez = maxf(rapidez, unidad.datos.velocidad * 0.7)
		modelo.animar(rapidez * (-1.0 if unidad.rapidez < 0.0 else 1.0), delta)
		_anillos[unidad.id].visible = elegidas.contiene(unidad.id) and not de_frente
	_puestos.visible_instance_count = tomadas
	_sentar(simulacion, facciones, delta)
	for herido in simulacion.heridos:
		if not _modelos.has(herido.id):
			_crear(herido, facciones[herido.bando].color)
			_modelos[herido.id].visible = herido.bando == 0
			_modelos[herido.id].position = Vector3(herido.posicion.x, 0.0, herido.posicion.y)
		if _modelos[herido.id].position.y > ALTURA_COSTALES:
			# Cayó en una ventana: lo bajaron a la puerta.
			_modelos[herido.id].position = Vector3(herido.posicion.x, 0.0, herido.posicion.y)
		if herido.posicion != herido.posicion_anterior:
			# Lo llevan a rastras.
			var va := lugar_visible(herido, fraccion)
			var tendido := _modelos[herido.id]
			tendido.position = Vector3(va.x, 0.0, va.y)
			tendido.rotation.y = lerp_angle(tendido.rotation.y, atan2(-herido.mirando.x, -herido.mirando.y),
				1.0 - exp(-RAPIDEZ_GIRO * delta))
			if tendido.visible:
				manchas.arrastrar(simulacion.mapa, herido.id, va)
		# Si el jugador lo vio caer, lo sigue viendo, como a los muertos.
		_modelos[herido.id].tender(true)
		_modelos[herido.id].animar(0.0, delta)
		_anillos[herido.id].visible = false
		_sangrar(simulacion.mapa, herido.id, delta)
	for rendido in simulacion.rendidos:
		if not _modelos.has(rendido.id):
			_crear(rendido, facciones[rendido.bando].color)
			_modelos[rendido.id].visible = false
		var modelo := _modelos[rendido.id]
		# Los propios y los que tomó el jugador se ven siempre; los demás, desde que los ve.
		modelo.visible = modelo.visible or rendido.bando == 0 or rendido.captor == 0 \
			or simulacion.es_visible(rendido)
		var va := lugar_visible(rendido, fraccion)
		modelo.position = Vector3(va.x, _altura_del_piso(simulacion, rendido, Vector2i(va.floor())), va.y)
		modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-rendido.mirando.x, -rendido.mirando.y),
			1.0 - exp(-RAPIDEZ_GIRO * delta))
		modelo.tender(false)
		modelo.asomar(false)
		modelo.arrastrar(false)
		modelo.rendir(true)
		modelo.animar(rendido.posicion.distance_to(rendido.posicion_anterior)
			* Simulacion.TICKS_POR_SEGUNDO, delta)
		_anillos[rendido.id].visible = false


## El charco de un herido empieza un momento después de que cae.
func _sangrar(mapa: MapaSim, id: int, delta: float) -> void:
	var antes: float = _sangran.get(id, 0.0)
	_sangran[id] = antes + delta
	var modelo := _modelos[id] as ModeloSoldado
	if antes < SANGRA_EN and _sangran[id] >= SANGRA_EN and modelo and modelo.visible:
		var pecho := modelo.pecho()
		manchas.charco(mapa, Vector2(pecho.x, pecho.z), randf_range(0.75, 1.05), Manchas.DE_HERIDO)


## Si esa unidad se acaba de reclutar, empieza a salir del edificio del que viene, tras las que
## salen a la vez. Solo cambia dónde se dibuja: en la simulación ya está afuera.
func _viene_de_adentro(simulacion: Simulacion, unidad: Unidad, delante: int) -> bool:
	for edificio in simulacion.edificios:
		var pared := edificio.fachada(unidad.posicion)
		if edificio.bando != unidad.bando or not edificio.terminado() or edificio.datos.opciones() == 0 \
				or pared.distance_to(unidad.posicion) > JUNTO_A_LA_PUERTA:
			continue
		var de := pared.move_toward(edificio.centro(), ADENTRO[int(unidad.datos.es_vehiculo)])
		_salen[unidad.id] = Vector3(de.x, de.y, -TURNO * delante)
		return true
	return false


## Dónde se ve ahora a quien va saliendo.
func _saliendo(unidad: Unidad, lugar: Vector2, delta: float) -> Vector2:
	var suya := _salen[unidad.id] + Vector3(0.0, 0.0, delta)
	var parte := suya.z / SALE_EN[int(unidad.datos.es_vehiculo)]
	if parte >= 1.0:
		_salen.erase(unidad.id)
		return lugar
	_salen[unidad.id] = suya
	return Vector2(suya.x, suya.y).lerp(lugar, maxf(parte, 0.0))


## Los que van encima de un vehículo se mueven con él.
func _sentar(simulacion: Simulacion, facciones: Array[DatosFaccion], delta: float) -> void:
	var sentados: Dictionary[int, int] = {}
	for unidad in simulacion.a_bordo:
		var vehiculo := simulacion.unidad(unidad.transporte)
		if vehiculo == null or not vehiculo.datos.encima or not _modelos.has(vehiculo.id):
			continue
		if not _modelos.has(unidad.id):
			_crear(unidad, facciones[unidad.bando].color)
		var cual: int = sentados.get(vehiculo.id, 0)
		sentados[vehiculo.id] = cual + 1
		var casco := _modelos[vehiculo.id]
		var modelo := _modelos[unidad.id]
		var suyo := casco as ModeloVehiculo
		var propios := suyo != null and not suyo.asientos.is_empty()
		modelo.visible = casco.visible
		modelo.position = casco.position + casco.basis * (suyo.asientos[cual % suyo.asientos.size()] if propios else ASIENTOS[cual % ASIENTOS.size()])
		modelo.rotation.y = casco.rotation.y + (suyo.miran[cual % suyo.miran.size()] if propios else MIRAN[cual % MIRAN.size()])
		modelo.asomar(false)
		modelo.trabajar(false)
		modelo.atender(false)
		modelo.pilotar(false)
		modelo.encarar(false)
		modelo.agachar(true)
		modelo.animar(0.0, delta)
		_anillos[unidad.id].visible = false


static func _altura_del_piso(simulacion: Simulacion, unidad: Unidad, celda: Vector2i) -> float:
	if simulacion.mapa.tipo(celda) == MapaSim.Celda.ESCOMBRO:
		return ALTURA_ESCOMBRO
	if simulacion.mapa.tipo(celda) == MapaSim.Celda.MURO_BAJO and not unidad.datos.es_vehiculo:
		return ALTURA_BARDA
	if simulacion.mapa.tipo(celda) == MapaSim.Celda.VADO:
		return ALTURA_VADO
	if simulacion.mapa.tipo(celda) == MapaSim.Celda.TRONCO and not unidad.datos.es_vehiculo:
		return ALTURA_TRONCO
	var defensa := simulacion.ingenieria.en_celda(celda)
	return ALTURA_COSTALES * defensa.avance() if defensa and defensa.datos.parapeto \
		and not unidad.datos.es_vehiculo else 0.0


## Si ese ingeniero tiene las manos ocupadas ahora mismo.
static func trabaja(simulacion: Simulacion, unidad: Unidad) -> bool:
	return not unidad.camina() and (unidad.labora != 0 or unidad.repara_hasta > simulacion.tick)


## El herido que ese médico está atendiendo ahora mismo, o null.
static func _en_sus_manos(simulacion: Simulacion, unidad: Unidad) -> Unidad:
	var caido := simulacion.herido(unidad.atiende) if unidad.atiende else null
	return caido if caido and not unidad.camina() and Sanidad.puede_tocar(simulacion, unidad, caido) else null


## Quita de la vista a quien murió y deja su cuerpo. "empuje": los metros que lo avienta lo que lo mató.
func dar_de_baja(id: int, mapa: MapaSim, empuje := Vector2.ZERO, quemado := false) -> void:
	var modelo := ceder(id)
	if modelo == null:
		return
	if not modelo.visible:
		modelo.queue_free()
		return
	if modelo.position.y > ALTURA_COSTALES:
		modelo.position.y = 0.0
	caidos.recibir(modelo, mapa, empuje, quemado)


## Deja de llevar esa unidad y entrega su modelo a quien lo pida, o null.
func ceder(id: int) -> ModeloUnidad:
	var modelo: ModeloUnidad = _modelos.get(id)
	if modelo == null:
		return null
	_modelos.erase(id)
	_salen.erase(id)
	_sangran.erase(id)
	_anillos[id].queue_free()
	_anillos.erase(id)
	return modelo


## Subió a un vehículo: desaparece sin dejar cuerpo. Al bajar se crea otra vez.
func retirar(id: int) -> void:
	if _modelos.has(id):
		_modelos[id].queue_free()
		_modelos.erase(id)
		_salen.erase(id)
		_anillos.erase(id)


func modelo_de(id: int) -> ModeloUnidad:
	return _modelos.get(id)


static func la_ve_el_jugador(simulacion: Simulacion, unidad: Unidad) -> bool:
	return unidad.bando == 0 or simulacion.es_visible(unidad)


## Quieto tras un muro bajo o clavado por el fuego. Tras una casa sigue de pie.
func _se_agacha(simulacion: Simulacion, unidad: Unidad) -> bool:
	if unidad.dentro:
		return unidad.en_azotea or unidad.esta_suprimida()
	return not unidad.camina() and (unidad.esta_suprimida() or simulacion.mapa.mejor_cobertura(
		Vector2i(unidad.posicion.floor())) in [MapaSim.Cobertura.BAJA, MapaSim.Cobertura.TRINCHERA])


## Clavado por el fuego en campo abierto: pecho a tierra.
func _se_tira(simulacion: Simulacion, unidad: Unidad) -> bool:
	return unidad.esta_suprimida() and not unidad.camina() and unidad.dentro == 0 and unidad.labora == 0 \
		and not unidad.datos.arma.indirecta \
		and simulacion.mapa.mejor_cobertura(Vector2i(unidad.posicion.floor())) == MapaSim.Cobertura.NINGUNA


## Mira a quien le dispara; si no dispara, hacia donde camina.
func _frente(simulacion: Simulacion, unidad: Unidad) -> Vector2:
	var caido := _en_sus_manos(simulacion, unidad)
	if unidad.sujeta and caido == null:
		caido = simulacion.herido(unidad.arrastra)
	if caido:
		return caido.posicion - unidad.posicion if caido.posicion != unidad.posicion else unidad.mirando
	if unidad.dron:
		var volando := simulacion.dron(unidad.dron)
		if volando and not unidad.camina() and volando.posicion != unidad.posicion:
			return volando.posicion - unidad.posicion
	elif _apunta(simulacion, unidad) and not trabaja(simulacion, unidad):
		return simulacion.mira_de(unidad) - unidad.posicion
	return unidad.mirando


func _apunta(simulacion: Simulacion, unidad: Unidad) -> bool:
	return (not unidad.camina() or unidad.datos.arma.dispara_en_marcha) \
		and simulacion.mira_de(unidad) != Vector2.INF


## Dónde se ve la unidad ahora mismo, entre el tick anterior y el actual.
static func lugar_visible(unidad: Unidad, fraccion: float) -> Vector2:
	if unidad.brincando():
		return unidad.brinco_desde.lerp(unidad.brinco_hasta, avance_del_brinco(unidad, fraccion))
	return unidad.posicion_anterior.lerp(unidad.posicion, fraccion)


## De 0 a 1, qué tanto lleva del brinco.
static func avance_del_brinco(unidad: Unidad, fraccion: float) -> float:
	return (unidad.brinco_dura - unidad.brinca + fraccion) / unidad.brinco_dura


## Dónde están sus pies, también si está asomada a una ventana de arriba.
static func pies_de(simulacion: Simulacion, unidad: Unidad, fraccion: float) -> Vector3:
	if unidad.en_azotea:
		return VistaCasas.en_azotea(simulacion.casa(unidad.dentro), unidad.posicion).origin
	if unidad.dentro and VistaCasas.esta_abierta(unidad.dentro):
		return VistaCasas.por_dentro(simulacion.casa(unidad.dentro), unidad.posicion)
	if unidad.dentro:
		return VistaCasas.puesto_en(simulacion.casa(unidad.dentro), unidad.posicion) * EN_LA_VENTANA
	var lugar := lugar_visible(unidad, fraccion)
	return Vector3(lugar.x, 0.0, lugar.y)


static func _crear_anillo(radio: float, material: Material) -> TorusMesh:
	var malla := TorusMesh.new()
	malla.outer_radius = radio
	malla.inner_radius = radio - 0.1
	malla.rings = 24 if radio < 1.0 else 48
	malla.ring_segments = 4
	malla.material = material
	return malla


func _crear(unidad: Unidad, color: Color) -> void:
	var modelo: ModeloUnidad = unidad.datos.modelo.instantiate()
	modelo.tiro_a_tiro = unidad.datos.arma.disparos_por_rafaga == 1
	modelo.pintar(color)
	modelo.rotation.y = atan2(-unidad.mirando.x, -unidad.mirando.y)
	add_child(modelo)
	_modelos[unidad.id] = modelo
	var anillo := MeshInstance3D.new()
	anillo.mesh = _malla_anillo_vehiculo if unidad.datos.es_vehiculo else _malla_anillo
	anillo.scale.y = 0.2
	anillo.position.y = 0.04
	anillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	modelo.add_child(anillo)
	_anillos[unidad.id] = anillo
