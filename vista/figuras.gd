class_name Figuras
## Prepara para el juego las mallas hechas en Blender (herramientas/blender/).
## Traen el color en cada vértice; el violeta marca lo que toma el color del bando
## y el cian, la tela o lámina que toma el tono de su uniforme.

static var _mallas: Dictionary[Array, ArrayMesh] = {}
static var _marcas: Dictionary[Array, PackedVector3Array] = {}
## El dibujo y el tono de la tela de los dos bandos, y qué tanto brilla cada parte.
const CAMUFLAJE := preload("res://arte/texturas/camuflaje.png")
const SUPERFICIE := preload("res://arte/texturas/superficie.png")
## La tela tira un poco al color del bando.
const PARTE_BANDO := 0.12
const POLVO := Color(0.55, 0.47, 0.35)

## Por color de bando.
static var _de_unidad: Dictionary[Color, StandardMaterial3D] = {}
static var _de_vehiculo: Dictionary[Color, ShaderMaterial] = {}
static var _de_vehiculo_asomado: ShaderMaterial
static var _de_asomado: StandardMaterial3D
static var _comun: ShaderMaterial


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


## Si la escena trae esa pieza.
static func tiene(escena: PackedScene, nodo: String) -> bool:
	var estado := escena.get_state()
	for i in estado.get_node_count():
		if estado.get_node_name(i) == nodo:
			return true
	return false


## Dónde están los puntos de la escena que se llaman así, como la punta de un asta. Blender
## numera los repetidos.
static func marcas(escena: PackedScene, nombre: String) -> PackedVector3Array:
	var clave := [escena.resource_path, nombre]
	if not _marcas.has(clave):
		var hallados: PackedVector3Array = []
		var raiz := escena.instantiate()
		for nodo: Node3D in raiz.find_children(nombre + "*", "Node3D", true, false):
			hallados.append(nodo.position)
		_marcas[clave] = hallados
		raiz.free()
	return _marcas[clave]


static func _colorear(original: Mesh, bando: Color) -> ArrayMesh:
	var resultado := ArrayMesh.new()
	var tela := uniforme_de(bando)
	for i in original.get_surface_count():
		var datos := original.surface_get_arrays(i)
		var colores: PackedColorArray = datos[Mesh.ARRAY_COLOR]
		# Solo las unidades la traen: cuánta luz llega a cada rincón y cuánto polvo lleva pegado.
		var luces: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV2] if datos[Mesh.ARRAY_TEX_UV2] else PackedVector2Array()
		for k in colores.size():
			var c := colores[k]
			# La marca es violeta puro, más o menos oscuro.
			if c.g < 0.02 and c.r > 0.3 and absf(c.r - c.b) < 0.02:
				colores[k] = Color(bando.r * c.r, bando.g * c.r, bando.b * c.r, c.a)
			elif c.r < 0.02 and c.g > 0.5 and absf(c.g - c.b) < 0.02:
				colores[k] = Color(tela.r * c.g, tela.g * c.g, tela.b * c.g, c.a)
			if not luces.is_empty():
				# En el archivo la v va al revés.
				var luz := luces[k].x
				colores[k] = colores[k].lerp(Color(POLVO, c.a), clampf(1.0 - luces[k].y, 0.0, 1.0)) * Color(luz, luz, luz)
		datos[Mesh.ARRAY_COLOR] = colores
		resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos, [], _de_lejos(original, i))
		resultado.surface_set_material(i, material())
	return resultado


## Las versiones con menos triángulos que Godot prepara al importar, para cuando se ve chico:
## {cuánto se aparta de la original, en metros: índices}. surface_get_arrays() no las trae.
static func _de_lejos(original: Mesh, superficie: int) -> Dictionary:
	var datos := RenderingServer.mesh_get_surface(original.get_rid(), superficie)
	var niveles := {}
	for nivel: Dictionary in datos.get("lods", []):
		var bytes: PackedByteArray = nivel.index_data
		# Con pocos vértices, los índices van de a dos bytes.
		if datos.vertex_count > 65536:
			niveles[nivel.edge_length] = bytes.to_int32_array()
			continue
		var indices: PackedInt32Array = []
		indices.resize(bytes.size() / 2)
		for i in indices.size():
			indices[i] = bytes.decode_u16(i * 2)
		niveles[nivel.edge_length] = indices
	return niveles


static func uniforme_de(bando: Color) -> Color:
	return Color.WHITE.lerp(bando, PARTE_BANDO)


## Para casas, árboles y muros: mugre, desgaste y pintura descascarada.
static func material() -> ShaderMaterial:
	if _comun == null:
		_comun = nueva_superficie()
	return _comun


static func nueva_superficie() -> ShaderMaterial:
	var nuevo := ShaderMaterial.new()
	nuevo.shader = preload("res://vista/mapa/superficie.gdshader")
	nuevo.set_shader_parameter(&"desgaste", preload("res://arte/texturas/desgaste.png"))
	nuevo.set_shader_parameter(&"anuncios", preload("res://arte/anuncios/hoja.png"))
	return nuevo


## Para lo que se mueve: color por vértice, mate y con camuflaje en la tela.
static func nuevo_material(tinte := Color.WHITE) -> StandardMaterial3D:
	var nuevo := StandardMaterial3D.new()
	nuevo.vertex_color_use_as_albedo = true
	nuevo.vertex_color_is_srgb = true
	nuevo.albedo_texture = CAMUFLAJE
	nuevo.roughness_texture = SUPERFICIE
	nuevo.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	nuevo.metallic = 1.0
	nuevo.metallic_texture = SUPERFICIE
	nuevo.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	nuevo.albedo_color = tinte
	return nuevo


## Para las unidades vivas: detrás de una casa se sigue viendo su silueta, del color de su bando.
static func material_de_unidad(bando: Color) -> StandardMaterial3D:
	if not _de_unidad.has(bando):
		var nuevo := nuevo_material()
		_anotar(nuevo)
		nuevo.next_pass = _silueta(bando)
		_de_unidad[bando] = nuevo
	return _de_unidad[bando]


static func _silueta(bando: Color) -> ShaderMaterial:
	var tapado := ShaderMaterial.new()
	tapado.shader = preload("res://vista/unidades/tapado.gdshader")
	tapado.set_shader_parameter(&"tinte", Color(bando.lightened(0.3), 0.55))
	return tapado


## Para los vehículos: pintura que se pela, óxido y lodo.
static func material_de_vehiculo(bando: Color) -> ShaderMaterial:
	if not _de_vehiculo.has(bando):
		var nuevo := _nueva_lamina()
		nuevo.next_pass = _silueta(bando)
		_de_vehiculo[bando] = nuevo
	return _de_vehiculo[bando]


static func material_de_vehiculo_asomado() -> ShaderMaterial:
	if _de_vehiculo_asomado == null:
		_de_vehiculo_asomado = _nueva_lamina()
	return _de_vehiculo_asomado


static func _nueva_lamina() -> ShaderMaterial:
	var nuevo := ShaderMaterial.new()
	nuevo.shader = preload("res://vista/unidades/vehiculo.gdshader")
	nuevo.set_shader_parameter(&"camuflaje", CAMUFLAJE)
	nuevo.set_shader_parameter(&"superficie", SUPERFICIE)
	nuevo.set_shader_parameter(&"lamina", preload("res://arte/texturas/lamina.png"))
	return nuevo


## Deja un 1 en la plantilla donde se ve: ver tapado.gdshader.
static func _anotar(material: StandardMaterial3D) -> void:
	material.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
	material.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
	material.stencil_compare = BaseMaterial3D.STENCIL_COMPARE_ALWAYS
	material.stencil_reference = 1


## Igual, pero sin silueta: para quien se asoma de este lado de la casa o va saliendo de una.
static func material_de_asomado() -> StandardMaterial3D:
	if _de_asomado == null:
		_de_asomado = nuevo_material()
		# Se anota como los demás: si no, la silueta de quien va detrás se vería a través de él.
		_anotar(_de_asomado)
	return _de_asomado
