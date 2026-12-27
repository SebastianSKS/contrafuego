class_name Figuras
## Prepara para el juego las mallas hechas en Blender (herramientas/blender/).
## Traen el color en cada vértice; el violeta marca lo que toma el color del bando
## y el cian, la tela o lámina que toma el tono de su uniforme.

static var _mallas: Dictionary[Array, ArrayMesh] = {}
## El dibujo y el tono de la tela de los dos bandos, y qué tanto brilla cada parte.
const CAMUFLAJE := preload("res://arte/texturas/camuflaje.png")
const SUPERFICIE := preload("res://arte/texturas/superficie.png")
## La tela tira un poco al color del bando.
const PARTE_BANDO := 0.12
const POLVO := Color(0.55, 0.47, 0.35)

static var _de_unidad: StandardMaterial3D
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
				colores[k] = Color(bando.r * c.r, bando.g * c.r, bando.b * c.r)
			elif c.r < 0.02 and c.g > 0.5 and absf(c.g - c.b) < 0.02:
				colores[k] = Color(tela.r * c.g, tela.g * c.g, tela.b * c.g)
			if not luces.is_empty():
				# En el archivo la v va al revés.
				var luz := luces[k].x
				colores[k] = colores[k].lerp(POLVO, clampf(1.0 - luces[k].y, 0.0, 1.0)) * Color(luz, luz, luz)
		datos[Mesh.ARRAY_COLOR] = colores
		resultado.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, datos)
		resultado.surface_set_material(i, material())
	return resultado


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


## Para las unidades vivas: detrás de una casa se sigue viendo su silueta.
static func material_de_unidad() -> StandardMaterial3D:
	if _de_unidad == null:
		_de_unidad = nuevo_material()
		_de_unidad.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY
		_de_unidad.stencil_color = Color(0.75, 0.95, 0.95, 0.45)
	return _de_unidad


## Igual, pero sin silueta: para quien se asoma de este lado de la casa.
static func material_de_asomado() -> StandardMaterial3D:
	if _de_asomado == null:
		_de_asomado = nuevo_material()
	return _de_asomado
