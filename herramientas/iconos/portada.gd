extends SceneTree
## Toma las portadas del menú, una por ejército: una calle partida hecha para esto, con los
## modelos del juego, y su gente caminando hacia el humo. Deja en arte/portada/ la imagen de
## cada una, qué tan lejos está cada cosa (lejos.png: con eso el menú le mueve el humo) y las
## tarjetas con que se elige ejército.
##
## Uso, desde la raíz:  godot --path . -s herramientas/iconos/portada.gd
## Hace falta ventana: sin gráficos no hay qué tomar.

const DESTINO := "res://arte/portada/"
const TAMANO := Vector2i(2880, 1620)
const FINAL := Vector2i(1920, 1080)
const TARJETA := Vector2i(860, 240)
## La calle, de sur a norte. "a" y "b" son casas de los dos lados, "d" departamentos.
const ANCHO := 72
const LARGO := 150
const EJE := 36.0
## Dónde se para la cámara y hacia dónde mira. Lejos es hacia el norte.
const CAMARA := Vector3(33.0, 1.35, 126.0)
const MIRA := Vector3(35.3, 3.6, 100.0)
const LENTE := 40.0
const EJERCITOS: Array[Dictionary] = [
	{faccion = "res://datos/facciones/guardia_litoral.tres", nombre = "litoral", sufijo = "", tanque = "tanque_interior"},
	{faccion = "res://datos/facciones/mando_interior.tres", nombre = "interior", sufijo = "_interior", tanque = "tanque"},
]
## Zonas de cada casa: qué tanto le queda de vida, de 0 a 1.
const CASAS: Dictionary[Rect2i, float] = {
	Rect2i(19, 92, 9, 20): 0.4, Rect2i(20, 80, 8, 9): 0.0, Rect2i(19, 58, 9, 19): 0.9, Rect2i(20, 46, 8, 8): 0.4,
	Rect2i(19, 18, 9, 22): 0.4, Rect2i(20, 115, 8, 8): 0.4,
	Rect2i(44, 108, 8, 9): 0.4, Rect2i(44, 82, 9, 20): 0.4, Rect2i(44, 66, 8, 9): 0.0, Rect2i(44, 42, 9, 18): 0.4,
	Rect2i(44, 14, 9, 20): 0.9, Rect2i(44, 121, 8, 8): 0.9,
}
## Quién va por la calle: de quién es, dónde, hacia dónde (grados) y a qué paso. Van de espaldas.
const GENTE: Array[Array] = [
	["fusilero", Vector2(38.5, 116.6), 6.0, 1.1, 0.35], ["ametrallador", Vector2(36.9, 111.6), -6.0, 1.1, 0.9],
	["fusilero", Vector2(39.7, 108.6), 8.0, 1.1, 1.45], ["medico", Vector2(38.0, 103.0), 2.0, 1.1, 0.1],
	["tirador", Vector2(40.3, 98.0), -4.0, 1.1, 0.7], ["fusilero", Vector2(38.2, 92.0), 0.0, 1.1, 1.2],
	["antiblindaje", Vector2(39.6, 85.0), 5.0, 1.1, 0.5],
]
const CAIDOS: Array[Array] = [["fusilero", Vector2(34.0, 113.4), 70.0], ["fusilero", Vector2(35.6, 99.0), 200.0]]
const TANQUE := Vector2(33.0, 103.4)
## Los postes de luz, los de un lado y los del otro: con cuánta caída cuelga cada cable.
const POSTES: Array[Vector3] = [Vector3(30.2, 0, 115), Vector3(30.2, 0, 91), Vector3(30.2, 0, 67), Vector3(30.2, 0, 43)]

var _toma := SubViewport.new()
var _camara := Camera3D.new()
var _particulas := Particulas.new()
var _azar := RandomNumberGenerator.new()


func _initialize() -> void:
	_todas.call_deferred()


func _todas() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	_azar.seed = 4
	root.add_child(_toma)
	_toma.size = TAMANO
	_toma.own_world_3d = true
	_toma.msaa_3d = Viewport.MSAA_4X
	_toma.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_toma.positional_shadow_atlas_size = 4096
	RenderingServer.global_shader_parameter_set(&"mojado", 0.5)
	RenderingServer.global_shader_parameter_set(&"lluvia", 0.0)
	RenderingServer.global_shader_parameter_set(&"viento", Vector2(0.9, -0.25))
	var datos := _calle()
	var mapa := MapaSim.desde_datos(datos)
	var vista := VistaMapa.new()
	_toma.add_child(vista)
	vista.dibujar(mapa, datos)
	var casas := Casa.de_mapa(mapa)
	for casa in casas:
		casa.vida = casa.vida_maxima() * CASAS.get(casa.zona, 1.0)
	vista.casas.actualizar(casas, false)
	var crateres := Crateres.new()
	var manchas := Manchas.new()
	_toma.add_child(crateres)
	_toma.add_child(manchas)
	for hoyo: Vector3 in [Vector3(36.2, 119.4, 1.3), Vector3(39.4, 104.8, 1.9), Vector3(35.4, 109.2, 1.1), Vector3(37.0, 88.0, 2.2), Vector3(33.0, 78.0, 1.6)]:
		crateres.marcar(mapa, Vector2(hoyo.x, hoyo.y), hoyo.z)
	for caido in CAIDOS:
		manchas.charco(mapa, caido[1] + Vector2(0.3, 0.1), 0.85, 0.0)
	manchas.actualizar(10.0)
	_toma.add_child(_particulas)
	_poner_postes()
	_camara.fov = LENTE
	_toma.add_child(_camara)
	_camara.position = CAMARA
	_camara.look_at(MIRA)
	_toma.add_child(_ambiente())
	for luz: Array in [[Vector3(-24, 163, 0), Color(0.93, 0.9, 0.84), 1.5, true], [Vector3(-35, -30, 0), Color(0.6, 0.63, 0.68), 0.1, false]]:
		var sol := DirectionalLight3D.new()
		sol.rotation_degrees = luz[0]
		sol.light_color = luz[1]
		sol.light_energy = luz[2]
		sol.shadow_enabled = luz[3]
		sol.directional_shadow_max_distance = 90.0
		_toma.add_child(sol)
	# Algo arde al fondo y junto al tanque.
	for foco: Array in [[Vector3(43.0, 13.0, 56.0), 26.0, 8.0], [Vector3(TANQUE.x, 3.2, TANQUE.y), 9.0, 1.6]]:
		var lumbre := OmniLight3D.new()
		lumbre.position = foco[0]
		lumbre.omni_range = foco[1]
		lumbre.light_color = Color(1.0, 0.5, 0.2)
		lumbre.light_energy = foco[2]
		lumbre.light_specular = 0.0
		_toma.add_child(lumbre)
	await process_frame
	await process_frame
	_columnas()
	for ejercito in EJERCITOS:
		await _tomar(ejercito)
	quit()


## La calle, como si fuera un mapa más.
func _calle() -> DatosMapa:
	var datos := DatosMapa.new()
	var filas: PackedStringArray = []
	for y in LARGO:
		var fila := ""
		for x in ANCHO:
			fila += ":" if x >= 32 and x < 40 else ","
		filas.append(fila)
	var poner := func(zona: Rect2i, letra: String) -> void:
		for y in range(zona.position.y, zona.end.y):
			filas[y] = filas[y].substr(0, zona.position.x) + letra.repeat(zona.size.x) + filas[y].substr(zona.end.x)
	for zona in CASAS:
		poner.call(zona, "B")
	for celda: Vector2i in [Vector2i(29, 107), Vector2i(42, 105), Vector2i(29, 90), Vector2i(42, 78), Vector2i(29, 66), Vector2i(29, 52)]:
		poner.call(Rect2i(celda, Vector2i.ONE), "T")
	for zona: Rect2i in [Rect2i(41, 100, 1, 4), Rect2i(30, 84, 1, 4)]:
		poner.call(zona, "+")
	datos.filas = filas
	datos.arboles = ["arbol_seco", "arbol_partido", "arbol_quemado", "arbol_seco"]
	datos.marcas = "chusco"
	datos.adornos = {
		"coche_1": PackedVector3Array([Vector3(41.4, 112.6, 98), Vector3(31.6, 84.0, 84)]),
		"coche_3": PackedVector3Array([Vector3(41.2, 90.0, 82)]),
		"maletas": PackedVector3Array([Vector3(31.0, 117.0, 20)]),
		"bicicleta": PackedVector3Array([Vector3(31.4, 111.0, 40)]),
		"erizo": PackedVector3Array([Vector3(33.6, 93.0, 20), Vector3(36.0, 92.4, 70), Vector3(34.6, 82.0, 10)]),
		"cascajo_1": PackedVector3Array([Vector3(30.0, 107.0, 30), Vector3(42.4, 95.0, 130), Vector3(30.4, 100.4, 200), Vector3(42.2, 117.4, 260)]),
		"cascajo_2": PackedVector3Array([Vector3(31.2, 103.0, 80), Vector3(41.6, 86.0, 10), Vector3(30.0, 115.2, 300)]),
		"cascajo_3": PackedVector3Array([Vector3(38.6, 121.4, 40), Vector3(40.6, 106.4, 170), Vector3(34.2, 88.0, 100)]),
		"losa_caida": PackedVector3Array([Vector3(30.2, 95.0, 25), Vector3(42.0, 99.0, 200)]),
	}
	return datos


func _tomar(ejercito: Dictionary) -> void:
	var faccion: DatosFaccion = load(ejercito.faccion)
	var rival: DatosFaccion = load(EJERCITOS[0].faccion if ejercito.sufijo else EJERCITOS[1].faccion)
	# Aquí nadie se busca detrás de una casa: sin siluetas.
	for bando: DatosFaccion in [faccion, rival]:
		Figuras.material_de_unidad(bando.color).next_pass = null
	var escena := Node3D.new()
	_toma.add_child(escena)
	for quien in GENTE:
		var modelo := _poner(escena, "%s%s" % [quien[0], ejercito.sufijo], faccion, quien[1], quien[2])
		for i in 40 + int(quien[4] * 30.0):
			modelo.animar(quien[3], 0.033)
	for quien in CAIDOS:
		var modelo := _poner(escena, quien[0] + ("" if ejercito.sufijo else "_interior"), rival, quien[1], quien[2])
		modelo.caer(Vector2.ZERO)
	_poner(escena, ejercito.tanque, rival, TANQUE, 152.0).caer()
	for vuelta in 16:
		for i in 3:
			_particulas.llama(Vector3(TANQUE.x + _azar.randf_range(-0.7, 0.7), 1.5, TANQUE.y + _azar.randf_range(-0.6, 0.6)), 0.9, _azar.randf_range(0.5, 1.1))
			_particulas.llama(Vector3(44.4 + _azar.randf_range(0.0, 7.0), 12.2, 59.6 - _azar.randf_range(0.0, 12.0)), 1.2, _azar.randf_range(1.4, 3.0))
		_particulas.actualizar(1.0)
		await create_timer(0.06).timeout
	await RenderingServer.frame_post_draw
	var foto := _toma.get_texture().get_image()
	foto.resize(FINAL.x, FINAL.y, Image.INTERPOLATE_LANCZOS)
	foto.save_webp(DESTINO + ejercito.nombre + ".webp", true, 0.92)
	if ejercito == EJERCITOS[0]:
		await _medir_lejos()
	await _tarjeta(escena, ejercito, faccion)
	print(ejercito.nombre)
	escena.free()


func _poner(en: Node3D, tipo: String, faccion: DatosFaccion, lugar: Vector2, giro: float) -> ModeloUnidad:
	var modelo: ModeloUnidad = (load("res://datos/unidades/%s.tres" % tipo) as DatosUnidad).modelo.instantiate()
	en.add_child(modelo)
	modelo.pintar(faccion.color)
	modelo.position = Vector3(lugar.x, 0.0, lugar.y)
	modelo.rotation_degrees.y = giro
	return modelo


## Columnas de humo ya formadas: desde dónde salen, su alto, lo gruesas que son abajo y arriba y
## cuánto las tumba el viento. Duran lo que dure la toma.
func _columnas() -> void:
	for columna: Array in [[Vector3(48.0, 12.0, 55.0), 46.0, 2.6, 10.0, -0.5, 300, 0.05], [Vector3(24.0, 7.0, 34.0), 60.0, 2.4, 12.0, 0.42, 260, 0.08],
			[Vector3(TANQUE.x, 1.5, TANQUE.y), 13.0, 0.3, 2.3, 0.5, 220, 0.035], [Vector3(60.0, 5.0, 12.0), 70.0, 3.0, 15.0, 0.4, 220, 0.11]]:
		for i: int in columna[5]:
			var parte := pow(_azar.randf(), 0.8)
			var alto: float = parte * columna[1]
			var radio: float = lerpf(columna[2], columna[3], pow(parte, 0.75))
			var lugar: Vector3 = columna[0] + Vector3(alto * columna[4] + _azar.randfn(0.0, radio * 0.42), alto, _azar.randfn(0.0, radio * 0.42))
			var tono: float = columna[6] + parte * 0.07 + _azar.randf_range(-0.015, 0.015)
			_particulas.bocanada(lugar, 900.0, Color(tono, tono * 0.97, tono * 0.94, lerpf(0.75, 0.22, parte)), radio * 0.62, radio * 0.66)


## Postes de luz con los cables colgando; uno se reventó.
func _poner_postes() -> void:
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.16, 0.15, 0.14)
	gris.roughness = 0.95
	for i in POSTES.size():
		var palo := MeshInstance3D.new()
		var tubo := CylinderMesh.new()
		tubo.top_radius = 0.09
		tubo.bottom_radius = 0.15
		tubo.height = 8.4
		tubo.material = gris
		palo.mesh = tubo
		_toma.add_child(palo)
		palo.position = POSTES[i] + Vector3(0, 4.2, 0)
		palo.rotation_degrees = Vector3([1.5, -2.0, 6.0, 0.0][i], 0, [-2.0, 3.0, -4.0, 2.0][i])
		for alto: float in [3.7, 3.1]:
			var cruz := MeshInstance3D.new()
			var barra := BoxMesh.new()
			barra.size = Vector3(1.7, 0.1, 0.1)
			barra.material = gris
			cruz.mesh = barra
			palo.add_child(cruz)
			cruz.position.y = alto
	for tramo in POSTES.size() - 1:
		for hilo in 5:
			var de := POSTES[tramo] + Vector3([-0.75, -0.3, 0.3, 0.75, 0.0][hilo], [7.95, 7.95, 7.95, 7.95, 7.3][hilo], 0)
			var hasta := POSTES[tramo + 1] + (de - POSTES[tramo])
			# Los reventados llegan al suelo a media cuadra.
			var roto := tramo == 0 and hilo in [1, 3] or tramo == 1 and hilo == 2
			if roto:
				hasta = de.lerp(hasta, 0.45) * Vector3(1, 0, 1) + Vector3(_azar.randf_range(0.6, 2.4), 0.05, 0)
			_cable(de, hasta, 0.6 if roto else _azar.randf_range(0.7, 1.5), gris)


func _cable(de: Vector3, hasta: Vector3, cuelga: float, material: Material) -> void:
	const TRAMOS := 18
	var arma := SurfaceTool.new()
	arma.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in TRAMOS + 1:
		var parte := float(i) / TRAMOS
		var punto := de.lerp(hasta, parte) - Vector3.UP * cuelga * 4.0 * parte * (1.0 - parte)
		for lado: float in [-0.016, 0.016]:
			arma.set_normal(Vector3.UP)
			arma.add_vertex(punto + Vector3(lado, lado * 0.6, 0.0))
	var cable := MeshInstance3D.new()
	cable.mesh = arma.commit()
	var suyo: StandardMaterial3D = material.duplicate()
	suyo.cull_mode = BaseMaterial3D.CULL_DISABLED
	cable.material_override = suyo
	_toma.add_child(cable)


## La misma vista en gris: negro es cerca y blanco, a 120 metros o más.
func _medir_lejos() -> void:
	var cristal := MeshInstance3D.new()
	var hoja := QuadMesh.new()
	hoja.size = Vector2(2, 2)
	var pinta := Shader.new()
	pinta.code = "shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
uniform sampler2D hondo : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }
void fragment() {
	vec4 punto = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(hondo, SCREEN_UV).r, 1.0);
	ALBEDO = vec3(pow(clamp(-punto.z / punto.w / 120.0, 0.0, 1.0), 2.2));
}"
	var material := ShaderMaterial.new()
	material.shader = pinta
	material.render_priority = 100
	hoja.material = material
	cristal.mesh = hoja
	cristal.extra_cull_margin = 16000.0
	_toma.add_child(cristal)
	cristal.global_position = CAMARA + (MIRA - CAMARA).normalized() * 2.0
	var entorno: Environment = (_toma.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var antes := entorno.duplicate()
	entorno.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	entorno.tonemap_exposure = 1.0
	entorno.adjustment_enabled = false
	entorno.glow_enabled = false
	entorno.ssao_enabled = false
	entorno.ssil_enabled = false
	entorno.volumetric_fog_enabled = false
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var foto := _toma.get_texture().get_image()
	foto.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	foto.convert(Image.FORMAT_L8)
	foto.save_png(DESTINO + "lejos.png")
	cristal.free()
	(_toma.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment = antes


## Su gente de cerca, en fila, para la tarjeta.
func _tarjeta(escena: Node3D, ejercito: Dictionary, faccion: DatosFaccion) -> void:
	for hijo in escena.get_children():
		if hijo is ModeloUnidad and not is_equal_approx((hijo as Node3D).position.x, TANQUE.x):
			(hijo as Node3D).hide()
	var fila := Node3D.new()
	escena.add_child(fila)
	const FILA: Array[Array] = [["ametrallador", 36.9, 100.0, 168.0], ["fusilero", 38.0, 101.0, 184.0], ["medico", 39.2, 100.2, 200.0], ["antiblindaje", 34.6, 101.4, 160.0],
		["tirador", 35.7, 100.6, 176.0], ["tanque", 41.0, 93.0, 200.0], ["camioneta", 34.6, 92.0, 170.0]]
	for quien in FILA:
		var modelo := _poner(fila, "%s%s" % [quien[0], ejercito.sufijo], faccion, Vector2(quien[1], quien[2]), quien[3])
		for i in 30 + int(quien[1] * 7.0) % 30:
			modelo.animar(0.0, 0.033)
	_camara.position = Vector3(37.6, 1.5, 108.4)
	_camara.look_at(Vector3(37.9, 1.12, 100.0))
	_camara.fov = 31.0
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var foto := _toma.get_texture().get_image()
	var alto := foto.get_width() * TARJETA.y / TARJETA.x
	foto = foto.get_region(Rect2i(0, (foto.get_height() - alto) / 2, foto.get_width(), alto))
	foto.resize(TARJETA.x, TARJETA.y, Image.INTERPOLATE_LANCZOS)
	foto.save_webp(DESTINO + "tarjeta_%s.webp" % ejercito.nombre, true, 0.9)
	_camara.position = CAMARA
	_camara.look_at(MIRA)
	_camara.fov = LENTE


func _ambiente() -> WorldEnvironment:
	var cielo := ShaderMaterial.new()
	cielo.shader = Shader.new()
	cielo.shader.code = "shader_type sky;
uniform sampler2D nubes : repeat_enable, filter_linear_mipmap;
void sky() {
	float alto = max(EYEDIR.y, 0.0);
	vec2 p = EYEDIR.xz / (alto + 0.35);
	float n = textureLod(nubes, p * 0.021 + 0.13, 4.0).r * 0.62 + textureLod(nubes, p * 0.05 + 0.4, 3.5).r * 0.28 + textureLod(nubes, p * 0.12, 3.0).r * 0.1;
	vec3 techo = mix(vec3(0.045, 0.047, 0.05), vec3(0.27, 0.272, 0.275), smoothstep(0.3, 0.72, n));
	COLOR = mix(vec3(0.62, 0.59, 0.54), techo, smoothstep(-0.02, 0.36, alto));
}"
	cielo.set_shader_parameter(&"nubes", preload("res://arte/texturas/desgaste.png"))
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = Sky.new()
	ambiente.sky.sky_material = cielo
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = 0.8
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.tonemap_exposure = 0.95
	ambiente.ssao_enabled = true
	ambiente.ssao_radius = 1.4
	ambiente.ssao_intensity = 2.6
	ambiente.ssil_enabled = true
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.3
	ambiente.volumetric_fog_enabled = true
	ambiente.volumetric_fog_density = 0.016
	ambiente.volumetric_fog_albedo = Color(0.6, 0.59, 0.57)
	ambiente.volumetric_fog_anisotropy = 0.45
	ambiente.volumetric_fog_length = 110.0
	ambiente.volumetric_fog_sky_affect = 0.55
	ambiente.adjustment_enabled = true
	ambiente.adjustment_contrast = 1.1
	ambiente.adjustment_saturation = 0.5
	var nodo := WorldEnvironment.new()
	nodo.environment = ambiente
	return nodo
