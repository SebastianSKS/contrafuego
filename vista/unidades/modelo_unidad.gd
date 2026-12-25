class_name ModeloUnidad
extends Node3D
## Lo que toda unidad visible debe saber hacer. Mira hacia -Z.

const COLOR_ARMA := Color("23262a")


func pintar(_color_bando: Color) -> void:
	pass


## Velocidad en metros por segundo; 0 es quieto.
func animar(_velocidad: float, _delta: float) -> void:
	pass


## Si se agacha para cubrirse. Lo aplica poco a poco animar().
func agachar(_agachado: bool) -> void:
	pass


## Hacia dónde apunta, en radianes del mundo. Solo le importa a quien tiene torreta.
func apuntar(_giro: float, _delta: float) -> void:
	pass


## Murió: cae al suelo y ya no se actualiza más.
func caer() -> void:
	pass


## De dónde salen sus disparos, en coordenadas del mundo.
func boca_del_arma() -> Vector3:
	return global_position + Vector3.UP * 1.2


## --- Para armar modelos provisionales con cajas, en una sola malla ---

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
