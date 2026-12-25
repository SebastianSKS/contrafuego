class_name VistaCombate
extends Node3D
## Balas, fogonazos, polvo y explosiones a partir de los eventos de la simulación.

const VELOCIDAD_BALA := 160.0
const LARGO_BALA := 2.2
const COLOR_BALA := Color(1.0, 0.86, 0.5, 0.95)
const COLOR_COHETE := Color(1.0, 0.7, 0.4, 1.0)
const COLOR_FOGONAZO := Color(1.0, 0.8, 0.4, 0.95)
const COLOR_POLVO := Color(0.62, 0.54, 0.4, 0.7)
const COLOR_ESQUIRLA := Color(0.85, 0.8, 0.68, 0.85)
const COLOR_HERIDA := Color(0.55, 0.1, 0.08, 0.85)
const COLOR_EXPLOSION := Color(1.0, 0.55, 0.2, 0.9)
const COLOR_POLVAREDA := Color(0.66, 0.6, 0.5, 0.55)
const COLOR_HUMO := Color(0.25, 0.24, 0.23, 0.6)
const ALTURA_BLANCO := 1.1

## {desde, hasta, edad, dura, color, largo, grosor}
var _balas: Array[Dictionary] = []
## {lugar, edad, dura, color, radio_inicial, radio_final}
var _bolas: Array[Dictionary] = []
var _grupo_balas: MultiMesh
var _grupo_bolas: MultiMesh


func _ready() -> void:
	_grupo_balas = _crear_grupo(BoxMesh.new())
	var bola := SphereMesh.new()
	bola.radius = 1.0
	bola.height = 2.0
	bola.radial_segments = 8
	bola.rings = 4
	_grupo_bolas = _crear_grupo(bola)


func mostrar(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	match evento.tipo:
		Simulacion.Evento.DISPARO:
			_disparo(evento, simulacion, unidades)
		Simulacion.Evento.IMPACTO:
			var lugar := Vector3(evento.lugar.x, 0.1, evento.lugar.y)
			if evento.proyectil:
				_bola(lugar + Vector3.UP * 0.4, 0.35, COLOR_EXPLOSION, 0.4, 1.7)
				_bola(lugar + Vector3.UP * 0.9, 1.1, COLOR_HUMO, 0.6, 2.2)
			elif evento.en_cobertura:
				_bola(lugar + Vector3.UP * 0.8, 0.35, COLOR_ESQUIRLA, 0.08, 0.4)
			elif evento.acierta:
				_bola(lugar + Vector3.UP * ALTURA_BLANCO, 0.18, COLOR_HERIDA, 0.08, 0.28)
			else:
				_bola(lugar, 0.4, COLOR_POLVO, 0.1, 0.5)


## Explosiones repartidas por todo el edificio que cae.
func derrumbe(edificio: Edificio) -> void:
	var centro := Vector3(edificio.centro().x, 0.8, edificio.centro().y)
	for i in 9:
		var lugar := centro + Vector3(i % 3 - 1, i % 2 * 0.8, i / 3 - 1) * 1.7
		_bola(lugar, 0.4 + 0.08 * i, COLOR_EXPLOSION, 0.5, 2.4)
		_bola(lugar + Vector3.UP * 1.5, 2.2 + 0.2 * i, COLOR_HUMO, 0.9, 3.4)


## La polvareda de una casa que se viene abajo: sale por los cuatro costados.
func derrumbe_casa(zona: Rect2i, altura: float) -> void:
	for celda in BuscadorRutas.contorno(zona):
		var suerte := absi(hash(celda)) % 100 / 100.0
		var lugar := Vector3(celda.x + 0.5, 0.5 + suerte * 0.8, celda.y + 0.5)
		_bola(lugar, 1.6 + suerte * 1.4, COLOR_POLVAREDA, 0.5, 1.8 + suerte * 1.4)
		if suerte > 0.6:
			_bola(lugar + Vector3.UP * altura * 0.6, 1.2 + suerte, COLOR_POLVAREDA, 0.6, 2.6)


## Un vehículo que estalla.
func explotar(lugar: Vector2) -> void:
	var centro := Vector3(lugar.x, 1.0, lugar.y)
	for i in 4:
		var parte := centro + Vector3(i % 2 - 0.5, i * 0.3, i / 2 - 0.5) * 1.2
		_bola(parte, 0.35 + 0.08 * i, COLOR_EXPLOSION, 0.5, 2.1)
		_bola(parte + Vector3.UP, 1.8 + 0.3 * i, COLOR_HUMO, 0.7, 2.6)


func balas_visibles() -> int:
	return _balas.size()


func actualizar(delta: float) -> void:
	var sitios: Array[Array] = []
	for bala in _balas:
		bala.edad += delta
	_balas = _balas.filter(func(b: Dictionary) -> bool: return b.edad < b.dura)
	for bala in _balas:
		var trayecto: Vector3 = bala.hasta - bala.desde
		var largo := minf(bala.largo, trayecto.length())
		var punta: Vector3 = bala.desde + trayecto * (bala.edad / bala.dura)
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
		sitios.append([Transform3D(Basis.from_scale(Vector3.ONE * radio), bola.lugar),
			Color(bola.color, bola.color.a * (1.0 - avance))])
	_volcar(_grupo_bolas, sitios)


func _disparo(evento: Dictionary, simulacion: Simulacion, unidades: VistaUnidades) -> void:
	var tirador := simulacion.unidad(evento.id)
	var modelo := unidades.modelo_de(evento.id)
	# El tirador pudo morir en este mismo tick.
	if tirador == null or modelo == null or not VistaUnidades.la_ve_el_jugador(simulacion, tirador):
		return
	var boca := modelo.boca_del_arma()
	modelo.disparar()
	var hasta := Vector3(evento.hasta.x, ALTURA_BLANCO, evento.hasta.y)
	if boca.distance_to(hasta) < 0.5:
		return
	var es_cohete: bool = evento.velocidad > 0.0
	var velocidad: float = evento.velocidad if es_cohete else VELOCIDAD_BALA
	_balas.append({desde = boca, hasta = hasta, edad = 0.0, dura = boca.distance_to(hasta) / velocidad,
		color = COLOR_COHETE if es_cohete else COLOR_BALA,
		largo = 0.9 if es_cohete else LARGO_BALA, grosor = 0.16 if es_cohete else 0.045})
	_bola(boca, 0.07, COLOR_FOGONAZO, 0.22 if es_cohete else 0.13, 0.05)


func _bola(lugar: Vector3, dura: float, color: Color, desde: float, hasta: float) -> void:
	_bolas.append({lugar = lugar, edad = 0.0, dura = dura, color = color,
		radio_inicial = desde, radio_final = hasta})


func _volcar(grupo: MultiMesh, piezas: Array[Array]) -> void:
	if piezas.size() > grupo.instance_count:
		grupo.instance_count = nearest_po2(piezas.size())
	for i in piezas.size():
		grupo.set_instance_transform(i, piezas[i][0])
		grupo.set_instance_color(i, piezas[i][1])
	grupo.visible_instance_count = piezas.size()


func _crear_grupo(malla: PrimitiveMesh) -> MultiMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.render_priority = 5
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
