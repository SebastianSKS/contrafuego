extends ModeloUnidad
## Blindado ligero de ocho ruedas, hecho por código hasta tener los modelos de la
## Entrega 8. El casco sigue el camino y la torreta apunta por su cuenta.

const COLOR_CASCO := Color("6f7058")
const COLOR_CASCO_CLARO := Color("7f8066")
const COLOR_BAJOS := Color("3a3d36")
const COLOR_RUEDA := Color("22252a")
const COLOR_VIDRIO := Color("1b2a30")
const COLOR_QUEMADO := Color(0.28, 0.26, 0.24)
const RADIO_RUEDA := 0.42
const LUGAR_TORRETA := Vector3(0.0, 1.62, 0.25)
const PUNTA_CANON := Vector3(0.0, 0.24, -1.75)
const RAPIDEZ_TORRETA := 6.0

static var _mallas: Dictionary[Color, Array] = {}

var _casco := MeshInstance3D.new()
var _torreta := MeshInstance3D.new()
var _ruedas: Array[MeshInstance3D] = []
var _rodado := 0.0


func _init() -> void:
	add_child(_casco)
	_torreta.position = LUGAR_TORRETA
	add_child(_torreta)
	for i in 8:
		var rueda := MeshInstance3D.new()
		rueda.position = Vector3(-1.02 if i % 2 else 1.02, RADIO_RUEDA, -1.42 + (i / 2) * 0.95)
		add_child(rueda)
		_ruedas.append(rueda)


func pintar(color_bando: Color) -> void:
	if not _mallas.has(color_bando):
		_mallas[color_bando] = [_crear_casco(color_bando), _crear_torreta(color_bando), _crear_rueda()]
	_casco.mesh = _mallas[color_bando][0]
	_torreta.mesh = _mallas[color_bando][1]
	for rueda in _ruedas:
		rueda.mesh = _mallas[color_bando][2]


func animar(velocidad: float, delta: float) -> void:
	_rodado = fmod(_rodado + velocidad * delta / RADIO_RUEDA, TAU)
	for rueda in _ruedas:
		rueda.rotation.x = -_rodado


func apuntar(giro: float, delta: float) -> void:
	_torreta.rotation.y = lerp_angle(_torreta.rotation.y, giro - rotation.y,
		1.0 - exp(-RAPIDEZ_TORRETA * delta))


## Queda quemado donde estaba, con la torreta caída.
func caer() -> void:
	var quemado := StandardMaterial3D.new()
	quemado.vertex_color_use_as_albedo = true
	quemado.vertex_color_is_srgb = true
	quemado.albedo_color = COLOR_QUEMADO
	for pieza: MeshInstance3D in [_casco, _torreta] + _ruedas:
		pieza.material_override = quemado
	var caida := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	caida.tween_property(self, ^"position:y", -0.22, 0.5)
	caida.tween_property(_torreta, ^"rotation:z", 0.35, 0.5)
	caida.tween_property(_torreta, ^"position", LUGAR_TORRETA + Vector3(0.35, -0.12, 0.2), 0.5)


func boca_del_arma() -> Vector3:
	return _torreta.to_global(PUNTA_CANON)


func _crear_casco(color_bando: Color) -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caja(forma, Vector3(1.7, 0.5, 3.7), Vector3(0, 0.6, 0.05), COLOR_BAJOS)
	_caja(forma, Vector3(2.3, 0.62, 3.5), Vector3(0, 1.12, 0.2), COLOR_CASCO)
	_caja(forma, Vector3(1.9, 0.22, 2.9), Vector3(0, 1.52, 0.35), COLOR_CASCO_CLARO)
	# Frente inclinado: así se nota de un vistazo hacia dónde mira.
	var cuna := BoxMesh.new()
	cuna.size = Vector3(2.1, 0.5, 1.15)
	_agregar(forma, cuna, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.06, -1.6)), COLOR_CASCO_CLARO)
	var vidrio := BoxMesh.new()
	vidrio.size = Vector3(1.3, 0.05, 0.34)
	_agregar(forma, vidrio, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(0, 1.4, -1.47)), COLOR_VIDRIO)
	# La franja del bando rodea el casco. Atrás, el motor: su punto débil.
	for lado: float in [-1.0, 1.0]:
		_caja(forma, Vector3(0.06, 0.24, 3.0), Vector3(lado * 1.17, 1.24, 0.3), color_bando)
	_caja(forma, Vector3(1.5, 0.46, 0.1), Vector3(0, 1.1, 1.98), COLOR_RUEDA)
	for i in 3:
		_caja(forma, Vector3(1.4, 0.05, 0.14), Vector3(0, 0.96 + i * 0.14, 2.0), COLOR_CASCO_CLARO)
	return _terminar(forma)


func _crear_torreta(color_bando: Color) -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	_caja(forma, Vector3(1.15, 0.42, 1.25), Vector3(0, 0.22, 0), COLOR_CASCO)
	# El techo lleva el color del bando, que es lo que se ve desde arriba.
	_caja(forma, Vector3(0.85, 0.08, 0.9), Vector3(0, 0.46, 0.05), color_bando)
	_caja(forma, Vector3(0.34, 0.28, 0.3), Vector3(0, 0.24, -0.72), COLOR_BAJOS)
	_caja(forma, Vector3(0.12, 0.12, 1.1), Vector3(0, 0.24, -1.2), COLOR_ARMA)
	return _terminar(forma)


func _crear_rueda() -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cilindro := CylinderMesh.new()
	cilindro.top_radius = RADIO_RUEDA
	cilindro.bottom_radius = RADIO_RUEDA
	cilindro.height = 0.32
	cilindro.radial_segments = 10
	cilindro.rings = 1
	var acostado := Basis(Vector3.BACK, PI / 2.0)
	_agregar(forma, cilindro, Transform3D(acostado, Vector3.ZERO), COLOR_RUEDA)
	_caja(forma, Vector3(0.36, 0.26, 0.26), Vector3.ZERO, COLOR_CASCO_CLARO)
	return _terminar(forma)
