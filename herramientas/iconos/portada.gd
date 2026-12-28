extends SceneTree
## Toma las portadas del menú, una por ejército, en una calle de Villa Salitre con los
## modelos del juego. Las deja en arte/portada/.
##
## Uso, desde la raíz:  godot --path . -s herramientas/iconos/portada.gd
## Hace falta ventana: sin gráficos no hay qué tomar.

const DESTINO := "res://arte/portada/"
const TAMANO := Vector2i(2240, 1260)
const FINAL := Vector2i(1920, 1080)
## Dónde se paran, en metros del mapa. La cámara mira hacia el norte.
const CALLE := Vector3(177.0, 0.0, 240.0)
const EJERCITOS: Array[Dictionary] = [
	{faccion = "res://datos/facciones/guardia_litoral.tres", nombre = "litoral", sufijo = "",
		sol = Vector3(-26, 58, 0), luz = Color(1.0, 0.94, 0.84), fuerza = 2.7, cielo = Color(0.5, 0.6, 0.68), niebla = Color(0.62, 0.7, 0.75)},
	{faccion = "res://datos/facciones/mando_interior.tres", nombre = "interior", sufijo = "_interior",
		sol = Vector3(-19, 62, 0), luz = Color(1.0, 0.8, 0.56), fuerza = 3.0, cielo = Color(0.74, 0.55, 0.38), niebla = Color(0.82, 0.66, 0.5)},
]
## Quién, dónde (metros desde CALLE) y hacia dónde mira, en grados. Los de adelante, a pie.
const GENTE: Array[Array] = [
	["fusilero", Vector3(2.0, 0, 5.6), 196.0, ""], ["ametrallador", Vector3(0.35, 0, 4.3), 170.0, ""],
	["tirador", Vector3(3.75, 0, 4.5), 214.0, ""], ["medico", Vector3(-1.5, 0, 2.6), 160.0, ""],
	["antiblindaje", Vector3(5.1, 0, 2.6), 206.0, "encarar"], ["ingeniero", Vector3(-3.0, 0, 0.6), 150.0, ""],
	["tanque", Vector3(2.5, 0, -3.6), 202.0, ""], ["camioneta", Vector3(-2.9, 0, -5.4), 168.0, ""],
	["transporte", Vector3(0.4, 0, -14.0), 184.0, ""], ["antiaereo", Vector3(-3.4, 0, -19.0), 176.0, ""],
]

var _toma := SubViewport.new()


func _initialize() -> void:
	_todas.call_deferred()


func _todas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	root.add_child(_toma)
	_toma.size = TAMANO
	_toma.own_world_3d = true
	_toma.msaa_3d = Viewport.MSAA_4X
	_toma.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_toma.positional_shadow_atlas_size = 4096
	# Aquí nadie se busca detrás de una casa: sin siluetas.
	for ejercito in EJERCITOS:
		Figuras.material_de_unidad((load(ejercito.faccion) as DatosFaccion).color).next_pass = null
	var datos: DatosMapa = load("res://datos/mapas/villa_salitre.tres")
	var vista := VistaMapa.new()
	_toma.add_child(vista)
	vista.dibujar(MapaSim.desde_datos(datos), datos)
	var camara := Camera3D.new()
	camara.fov = 38.0
	_toma.add_child(camara)
	camara.position = CALLE + Vector3(-1.9, 1.75, 13.4)
	camara.look_at(CALLE + Vector3(-1.2, 2.15, 0.0))
	for ejercito in EJERCITOS:
		await _tomar(ejercito)
	quit()


func _tomar(ejercito: Dictionary) -> void:
	var faccion: DatosFaccion = load(ejercito.faccion)
	var escena := Node3D.new()
	_toma.add_child(escena)
	escena.add_child(_ambiente(ejercito))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = ejercito.sol
	sol.light_color = ejercito.luz
	sol.light_energy = ejercito.fuerza
	sol.shadow_enabled = true
	sol.directional_shadow_max_distance = 90.0
	escena.add_child(sol)
	# Un relleno suave de frente, para que se les vea la cara.
	var relleno := DirectionalLight3D.new()
	relleno.rotation_degrees = Vector3(-12, -20, 0)
	relleno.light_color = ejercito.niebla
	relleno.light_energy = 0.75
	escena.add_child(relleno)
	for quien in GENTE:
		var datos: DatosUnidad = load("res://datos/unidades/%s%s.tres" % [quien[0], ejercito.sufijo])
		var modelo: ModeloUnidad = datos.modelo.instantiate()
		escena.add_child(modelo)
		modelo.pintar(faccion.color)
		modelo.asomar(true)
		modelo.position = CALLE + quien[1]
		modelo.rotation_degrees.y = quien[2]
		if quien[3]:
			modelo.call(quien[3], true)
		for i in 40:
			modelo.animar(0.0, 0.03)
	_volar(escena, faccion, Aviacion.CATALOGO[Aviacion.HELICOPTERO], Vector3(-2.6, 13.5, -34.0), Vector3(-6, 158, 8))
	_volar(escena, faccion, Aviacion.CATALOGO[Aviacion.AVION], Vector3(9.5, 17.5, -44.0), Vector3(4, 205, -16))
	for i in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	var foto := _toma.get_texture().get_image()
	foto.resize(FINAL.x, FINAL.y, Image.INTERPOLATE_LANCZOS)
	foto.save_webp(DESTINO + ejercito.nombre + ".webp", true, 0.9)
	print(ejercito.nombre)
	escena.free()


func _volar(en: Node3D, faccion: DatosFaccion, datos: DatosAereo, donde: Vector3, giro: Vector3) -> void:
	var escena := faccion.modelo_de(datos.modelo)
	var raiz := escena.instantiate()
	var nave := Node3D.new()
	for pieza: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla := MeshInstance3D.new()
		malla.mesh = Figuras.malla(escena, pieza.name, faccion.color)
		malla.material_override = Figuras.material_de_asomado()
		malla.transform = pieza.transform
		nave.add_child(malla)
	raiz.free()
	en.add_child(nave)
	nave.position = CALLE + donde
	nave.rotation_degrees = giro


func _ambiente(ejercito: Dictionary) -> WorldEnvironment:
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = ejercito.cielo.darkened(0.35)
	cielo.sky_horizon_color = ejercito.niebla
	cielo.ground_horizon_color = ejercito.niebla
	cielo.ground_bottom_color = ejercito.niebla.darkened(0.5)
	cielo.sun_angle_max = 12.0
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = Sky.new()
	ambiente.sky.sky_material = cielo
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = 1.0
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.tonemap_exposure = 1.0
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = 1.2
	ambiente.ssao_intensity = 2.2
	ambiente.ssil_enabled = true
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.35
	ambiente.fog_enabled = true
	ambiente.fog_light_color = ejercito.niebla
	ambiente.fog_density = 0.0075
	ambiente.fog_sky_affect = 0.4
	var nodo := WorldEnvironment.new()
	nodo.environment = ambiente
	return nodo
