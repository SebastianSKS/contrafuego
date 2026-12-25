class_name Figuras
## Prepara para el juego las mallas hechas en Blender (herramientas/blender/).
## Traen el color en cada vértice; el violeta marca lo que toma el color del bando.

static var _mallas: Dictionary[Array, ArrayMesh] = {}
static var _de_unidad: StandardMaterial3D
static var _comun: StandardMaterial3D


## La malla de un nodo de la escena, con el color de un bando. Quienes comparten
## escena, nodo y color comparten malla.
static func malla(escena: PackedScene, nodo: String, bando := Color.WHITE) -> ArrayMesh:
	var clave := [escena.resource_path, nodo, bando]
	if not _mallas.has(clave):
		var raiz := escena.instantiate()
		var hallado: MeshInstance3D = raiz.find_child(nodo, true, false)
		_mallas[clave] = _colorear(hallado.mesh, bando)
		raiz.free()
	return _mallas[clave]


static func _colorear(original: Mesh, bando: Color) -> ArrayMesh:
	var resultado := ArrayMesh.new()
	for i in original.get_surface_count():
		var datos := original.surface_get_arrays(i)
		var colores: PackedColorArray = datos[Mesh.ARRAY_COLOR]
		for k in colores.size():
			var c := colores[k]
			# La marca es violeta puro, más o menos oscuro.
			if c.g < 0.02 and c.r > 0.3 and absf(c.r - c.b) < 0.02:
				colores[k] = Color(bando.r * c.r, bando.g * c.r, bando.b * c.r)
		datos[Mesh.ARRAY_COLOR] = colores
		resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		resultado.surface_set_material(i, material())
	return resultado


## Para casi todo: color por vértice, mate.
static func material() -> StandardMaterial3D:
	if _comun == null:
		_comun = nuevo_material()
	return _comun


static func nuevo_material(tinte := Color.WHITE) -> StandardMaterial3D:
	var nuevo := StandardMaterial3D.new()
	nuevo.vertex_color_use_as_albedo = true
	nuevo.vertex_color_is_srgb = true
	nuevo.roughness = 0.9
	nuevo.albedo_color = tinte
	return nuevo


## Para las unidades vivas: detrás de una casa se sigue viendo su silueta.
static func material_de_unidad() -> StandardMaterial3D:
	if _de_unidad == null:
		_de_unidad = nuevo_material()
		_de_unidad.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
		_de_unidad.stencil_color = Color(0.75, 0.95, 0.95, 0.45)
	return _de_unidad
