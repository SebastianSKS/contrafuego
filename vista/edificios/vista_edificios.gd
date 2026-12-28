class_name VistaEdificios
extends Node3D
## Dibuja los edificios de la simulación y la silueta del que se va a colocar.
## Los del rival aparecen al descubrirlos y desde entonces se ven siempre.

const COLOR_PERMITIDO := Color(0.72, 0.8, 0.56, 0.4)
const COLOR_IMPEDIDO := Color(0.86, 0.22, 0.14, 0.4)
const COLOR_ALCANCE := Color(0.84, 0.86, 0.74, 0.35)
const ALBANIL := preload("res://arte/edificios/albanil.glb")
## Cada cuántos ticks se vuelve a ver qué celdas estorban a lo que se va a colocar.
const TICKS_POR_REVISION := 4
## Desde este daño, de 0 a 1, el edificio echa humo. Y desde este otro, arde.
const DANO_HUMO := 0.25
const DANO_FUEGO := 0.6

var _modelos: Dictionary[int, ModeloEdificio] = {}
## Los andamios y albañiles de lo que está en obra.
var _obras: Dictionary[int, Obra] = {}
## El edificio que se va a colocar, translúcido, y de cuál es.
var _silueta: ModeloEdificio
var _de_quien: DatosEdificio
var _material_silueta := ShaderMaterial.new()
## Las celdas que lo impiden, y con qué se calcularon.
var _estorbos := MultiMeshInstance3D.new()
var _revisado: Array = []
var _alcances: Array[MeshInstance3D] = []


func _ready() -> void:
	_material_silueta.shader = preload("res://vista/edificios/silueta.gdshader")
	var cuadro := PlaneMesh.new()
	cuadro.size = Vector2.ONE * 0.92
	var rojo := _translucido(Color(COLOR_IMPEDIDO, 0.55))
	# Se ven a través de lo que estorba.
	rojo.no_depth_test = true
	cuadro.material = rojo
	_estorbos.multimesh = MultiMesh.new()
	_estorbos.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_estorbos.multimesh.mesh = cuadro
	_estorbos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_estorbos.hide()
	add_child(_estorbos)


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], delta := 0.0) -> void:
	for edificio in simulacion.edificios:
		if edificio.vida <= 0.0:
			continue
		if not _modelos.has(edificio.id):
			_crear(edificio, facciones[edificio.bando].color)
		var modelo := _modelos[edificio.id]
		if modelo.color_bando != facciones[edificio.bando].color:
			# Cambió de manos.
			modelo.queue_free()
			_crear(edificio, facciones[edificio.bando].color)
			modelo = _modelos[edificio.id]
		modelo.visible = lo_conoce_el_jugador(edificio)
		modelo.levantar(edificio)
		modelo.danar(dano_de(edificio))
		modelo.mejorar(edificio)
		modelo.trabaja = edificio.terminado() and not edificio.cola.is_empty()
		modelo.animar(delta)
		_rodear(edificio, modelo, facciones[edificio.bando], simulacion.tick, delta)
		var fortin := modelo as ModeloFortin
		if fortin:
			var blanco := simulacion.unidad(edificio.objetivo)
			fortin.guarnecer(Fortines.gente(edificio),
				(blanco.posicion - edificio.centro()).rotated(modelo.rotation.y) if blanco else Vector2.ZERO, delta)


## Andamios, material y albañiles alrededor de lo que se está levantando.
func _rodear(edificio: Edificio, modelo: ModeloEdificio, faccion: DatosFaccion, tick: int, delta: float) -> void:
	if edificio.terminado():
		if _obras.has(edificio.id):
			_obras[edificio.id].retirar()
			_obras.erase(edificio.id)
		return
	if not _obras.has(edificio.id):
		_obras[edificio.id] = Obra.de(edificio, faccion.modelo_de(ALBANIL), faccion.color)
		add_child(_obras[edificio.id])
	_obras[edificio.id].visible = modelo.visible
	_obras[edificio.id].avanzar(edificio, modelo.corte, tick, delta)


func derrumbar(id: int) -> void:
	var modelo: ModeloEdificio = _modelos.get(id)
	if modelo == null:
		return
	_modelos.erase(id)
	if _obras.has(id):
		_obras[id].queue_free()
		_obras.erase(id)
	if modelo.visible:
		modelo.derrumbar()
	else:
		modelo.queue_free()


func modelo_de(id: int) -> ModeloEdificio:
	return _modelos.get(id)


func obra_de(id: int) -> Obra:
	return _obras.get(id)


## Los que se ven y están preparando algo.
func trabajando() -> Array[ModeloEdificio]:
	var suyos: Array[ModeloEdificio] = []
	for modelo in _modelos.values():
		if modelo.trabaja and modelo.visible:
			suyos.append(modelo)
	return suyos


static func lo_conoce_el_jugador(edificio: Edificio) -> bool:
	return edificio.bando == ControlOrdenes.BANDO or edificio.descubierto


## Parte de la vida que ha perdido, de 0 a 1. A una obra no se le cuenta lo que le
## falta por construir.
static func dano_de(edificio: Edificio) -> float:
	var entera := edificio.datos.vida * lerpf(Economia.VIDA_DE_OBRA, 1.0, edificio.avance)
	return clampf(1.0 - edificio.vida / entera, 0.0, 1.0)


## Enseña cómo y dónde quedaría el edificio, qué celdas lo impiden y hasta dónde se puede construir.
func mostrar_silueta(simulacion: Simulacion, datos: DatosEdificio, esquina: Vector2i, permitido: bool, giro := 0) -> void:
	var zona := Rect2i(esquina, datos.huella(giro))
	if _de_quien != datos:
		_quitar_silueta()
		_de_quien = datos
		_silueta = datos.modelo.instantiate()
		add_child(_silueta)
		for nodo: GeometryInstance3D in _silueta.find_children("*", "GeometryInstance3D", true, false):
			nodo.material_override = _material_silueta
			nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_silueta.position = Vector3(zona.position.x + zona.size.x / 2.0, 0.05, zona.position.y + zona.size.y / 2.0)
	_silueta.rotation.y = -giro * PI / 2.0
	_material_silueta.set_shader_parameter(&"tinte", Color(COLOR_PERMITIDO if permitido else COLOR_IMPEDIDO, 0.5))
	_marcar_estorbos(simulacion, zona, permitido)
	var centros: PackedVector2Array = []
	if datos.dotacion > 0:
		for edificio in simulacion.edificios:
			if edificio.bando == ControlOrdenes.BANDO and Fortines.sostiene(edificio, datos):
				centros.append(edificio.centro())
	elif datos.avanzada:
		for punto in simulacion.economia.puntos:
			if punto.bando == ControlOrdenes.BANDO:
				centros.append(punto.lugar)
	else:
		for edificio in simulacion.edificios:
			if edificio.bando == ControlOrdenes.BANDO and edificio.vida > 0.0 and edificio.terminado() and edificio.datos.deja_construir():
				centros.append(edificio.centro())
	if datos.junto_a_punto:
		for punto in simulacion.economia.puntos:
			if punto.bando == ControlOrdenes.BANDO:
				centros.append(punto.lugar)
	var radio := Fortines.RADIO if datos.dotacion > 0 else Simulacion.RADIO_AVANZADA if datos.avanzada else Simulacion.RADIO_OBRA + 2.0
	for i in centros.size():
		if i == _alcances.size():
			_alcances.append(_crear_alcance())
		(_alcances[i].mesh as TorusMesh).outer_radius = radio
		(_alcances[i].mesh as TorusMesh).inner_radius = (_alcances[i].mesh as TorusMesh).outer_radius - 0.25
		_alcances[i].position = Vector3(centros[i].x, 0.06, centros[i].y)
		_alcances[i].show()
	for i in range(centros.size(), _alcances.size()):
		_alcances[i].hide()


## En rojo, las celdas que no lo dejan caber.
func _marcar_estorbos(simulacion: Simulacion, zona: Rect2i, permitido: bool) -> void:
	_estorbos.visible = not permitido
	if permitido:
		return
	var con := [zona, simulacion.tick / TICKS_POR_REVISION]
	if con == _revisado:
		return
	_revisado = con
	var celdas := simulacion.estorbos(zona, ControlOrdenes.BANDO)
	_estorbos.multimesh.instance_count = celdas.size()
	for i in celdas.size():
		_estorbos.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(celdas[i].x + 0.5, 0.07, celdas[i].y + 0.5)))


func ocultar_silueta() -> void:
	_quitar_silueta()
	_estorbos.hide()
	_revisado.clear()
	for alcance in _alcances:
		alcance.hide()


func silueta_visible() -> bool:
	return _silueta != null


func _quitar_silueta() -> void:
	if _silueta:
		_silueta.queue_free()
	_silueta = null
	_de_quien = null


func _crear(edificio: Edificio, color: Color) -> void:
	var modelo: ModeloEdificio = edificio.datos.modelo.instantiate()
	modelo.color_bando = color
	modelo.position = Vector3(edificio.centro().x, 0.0, edificio.centro().y)
	modelo.rotation.y = -edificio.giro * PI / 2.0
	add_child(modelo)
	_modelos[edificio.id] = modelo


func _crear_alcance() -> MeshInstance3D:
	var malla := TorusMesh.new()
	malla.rings = 72
	malla.ring_segments = 4
	malla.material = _translucido(COLOR_ALCANCE)
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.scale.y = 0.1
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


static func _translucido(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.render_priority = 6
	return material
