extends ModeloUnidad
## Soldado low-poly hecho por código, hasta tener los modelos de la Entrega 8.
## Cada tipo cambia el arma y la mochila para distinguirse por su silueta.

const COLOR_UNIFORME := Color("6a6b4f")
const COLOR_PANTALON := Color("565743")
const COLOR_PIEL := Color("c69a78")
const COLOR_EQUIPO := Color("3f4238")
const COLOR_ARMA := Color("23262a")
const ALTO_CADERA := 0.78
## Radianes de vaivén por metro recorrido: los pies acompañan al avance.
const PASO_POR_METRO := 3.4
## Metros que baja la cadera al agacharse.
const BAJADA := 0.36
const APERTURA_AGACHADO := 0.3

@export var arma := Vector3(0.07, 0.11, 0.85)
@export var arma_al_hombro := false
@export var mochila := Vector3(0.34, 0.36, 0.16)

static var _mallas: Dictionary[Array, Array] = {}

var _cuerpo := MeshInstance3D.new()
var _piernas: Array[MeshInstance3D] = [MeshInstance3D.new(), MeshInstance3D.new()]
var _fase := 0.0
var _marcha := 0.0
var _quiere_agacharse := false
## De 0, de pie, a 1, agachado.
var _agachado := 0.0


func _init() -> void:
	add_child(_cuerpo)
	for i in 2:
		_piernas[i].position = Vector3(-0.12 if i == 0 else 0.12, ALTO_CADERA, 0.0)
		add_child(_piernas[i])


func pintar(color_bando: Color) -> void:
	# Todos los soldados iguales comparten malla.
	var clave := [arma, arma_al_hombro, mochila, color_bando]
	if not _mallas.has(clave):
		_mallas[clave] = [_crear_cuerpo(color_bando), _crear_pierna()]
	_cuerpo.mesh = _mallas[clave][0]
	for pierna in _piernas:
		pierna.mesh = _mallas[clave][1]


func animar(velocidad: float, delta: float) -> void:
	_marcha = move_toward(_marcha, 1.0 if velocidad > 0.1 else 0.0, delta * 6.0)
	_fase = fmod(_fase + velocidad * PASO_POR_METRO * delta, TAU)
	_agachado = move_toward(_agachado, 1.0 if _quiere_agacharse else 0.0, delta * 5.0)
	# Al bajar la cadera las piernas se encogen, para que los pies sigan en el suelo.
	var apertura := APERTURA_AGACHADO * _agachado
	var largo := (ALTO_CADERA - BAJADA * _agachado) / ALTO_CADERA
	_piernas[0].rotation.x = sin(_fase) * 0.65 * _marcha + apertura
	_piernas[1].rotation.x = -sin(_fase) * 0.65 * _marcha - apertura
	for pierna in _piernas:
		pierna.position.y = ALTO_CADERA * largo
		pierna.scale.y = largo
	_cuerpo.position.y = absf(cos(_fase)) * 0.05 * _marcha - BAJADA * _agachado
	_cuerpo.rotation.x = -0.1 * _marcha


func agachar(agachado: bool) -> void:
	_quiere_agacharse = agachado


func caer() -> void:
	# Un caído no se ve a través de las casas: esa silueta es solo para los vivos.
	for pieza: MeshInstance3D in [_cuerpo] + _piernas:
		pieza.material_override = _material_caido()
	var caida := create_tween()
	caida.tween_property(self, ^"rotation:x", PI / 2.0 * (1.0 if get_instance_id() % 2 else -1.0), 0.45) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	caida.parallel().tween_property(self, ^"position:y", 0.16, 0.45)


func boca_del_arma() -> Vector3:
	return to_global(_sitio_arma() + Vector3(0.0, -BAJADA * _agachado, -arma.z / 2.0))


func _sitio_arma() -> Vector3:
	return Vector3(0.24, 1.42, 0.05) if arma_al_hombro else Vector3(0.12, 1.12, -0.42)


func _crear_cuerpo(color_bando: Color) -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caja(forma, Vector3(0.46, 0.56, 0.28), Vector3(0, 1.06, 0), COLOR_UNIFORME)
	_caja(forma, Vector3(0.5, 0.26, 0.33), Vector3(0, 1.05, 0), COLOR_EQUIPO)
	_caja(forma, mochila, Vector3(0, 1.12, 0.15 + mochila.z / 2.0), COLOR_EQUIPO)
	_caja(forma, Vector3(0.24, 0.24, 0.24), Vector3(0, 1.48, -0.02), COLOR_PIEL)
	# Casco y hombros llevan el color del bando, que es lo que se ve desde arriba.
	var casco := SphereMesh.new()
	casco.radius = 0.22
	casco.height = 0.34
	casco.radial_segments = 8
	casco.rings = 4
	_agregar(forma, casco, Transform3D(Basis(), Vector3(0, 1.6, 0)), color_bando)
	for lado: float in [-1.0, 1.0]:
		_caja(forma, Vector3(0.17, 0.17, 0.25), Vector3(lado * 0.3, 1.27, 0), color_bando)
		_caja(forma, Vector3(0.13, 0.13, 0.42), Vector3(lado * 0.26, 1.12, -0.2), COLOR_UNIFORME)
	_caja(forma, arma, _sitio_arma(), COLOR_ARMA)
	return _terminar(forma)


func _crear_pierna() -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caja(forma, Vector3(0.18, 0.66, 0.2), Vector3(0, -0.33, 0), COLOR_PANTALON)
	_caja(forma, Vector3(0.18, 0.13, 0.3), Vector3(0, -0.71, -0.04), COLOR_ARMA)
	return _terminar(forma)


func _caja(forma: SurfaceTool, tamano: Vector3, centro: Vector3, color: Color) -> void:
	var caja := BoxMesh.new()
	caja.size = tamano
	_agregar(forma, caja, Transform3D(Basis(), centro), color)


func _agregar(forma: SurfaceTool, malla: PrimitiveMesh, sitio: Transform3D, color: Color) -> void:
	var datos := malla.get_mesh_arrays()
	for i: int in datos[Mesh.ARRAY_INDEX]:
		forma.set_color(color)
		forma.set_normal(sitio.basis * datos[Mesh.ARRAY_NORMAL][i])
		forma.add_vertex(sitio * datos[Mesh.ARRAY_VERTEX][i])


func _terminar(forma: SurfaceTool) -> ArrayMesh:
	forma.index()
	var malla := forma.commit()
	malla.surface_set_material(0, _material())
	return malla


static var _material_comun: StandardMaterial3D
static var _material_sin_silueta: StandardMaterial3D


static func _material() -> StandardMaterial3D:
	if _material_comun == null:
		_material_comun = StandardMaterial3D.new()
		_material_comun.vertex_color_use_as_albedo = true
		_material_comun.vertex_color_is_srgb = true
		_material_comun.roughness = 0.9
		# Detrás de una casa se sigue viendo su silueta: nadie se pierde de vista.
		_material_comun.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
		_material_comun.stencil_color = Color(0.75, 0.95, 0.95, 0.45)
	return _material_comun


static func _material_caido() -> StandardMaterial3D:
	if _material_sin_silueta == null:
		_material_sin_silueta = StandardMaterial3D.new()
		_material_sin_silueta.vertex_color_use_as_albedo = true
		_material_sin_silueta.vertex_color_is_srgb = true
		_material_sin_silueta.albedo_color = Color(0.62, 0.62, 0.62)
	return _material_sin_silueta
