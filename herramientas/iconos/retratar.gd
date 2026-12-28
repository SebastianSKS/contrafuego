extends SceneTree
## Saca el retrato de cada unidad, edificio, aeronave y defensa a partir de su modelo.
## Los deja en arte/iconos/retratos/, uno por bando, con fondo transparente.
##
## Uso, desde la raíz:  godot --path . -s herramientas/iconos/retratar.gd
## Con  -- nombre  solo saca los que lo llevan en el suyo, por ejemplo  -- mejora_
## Hace falta ventana: sin gráficos no hay qué retratar.

const DESTINO := "res://arte/iconos/retratos/"
const TOMA := 640
const LADO := 192
const MARGEN := 0.03
## Los blancos y los colores de bando, apagados: el botón no debe brillar más que la guerra.
const BRILLO := 0.8
const SATURACION := 0.72
const BANDOS := ["res://datos/facciones/guardia_litoral.tres", "res://datos/facciones/mando_interior.tres"]
## Del soldado se ve de la cintura para arriba: a este tamaño, lo que lo distingue.
const ALTO_SOLDADO := 1.12
const MIRA_SOLDADO := 1.36
## Estos cargan lo suyo a la espalda o más abajo: se abre la toma.
const DE_LEJOS: Dictionary[String, float] = {"morterista": 1.5, "tirador": 1.3, "antiblindaje": 1.3}

## Hacia dónde mira quien se tapa la cara con lo que carga.
const GIROS: Dictionary[String, float] = {"antiblindaje_interior": 150.0, "medico": 168.0}
## Las mejoras son iguales en los dos bandos.
const COLOR_MEJORAS := Color(0.62, 0.55, 0.32)
## De frente, el médico se confunde con los demás.
const CON_CRUZ := ["medico", "medico_interior"]

var _toma := SubViewport.new()
var _camara := Camera3D.new()
var _puesto := Node3D.new()
var _filo: DirectionalLight3D


func _initialize() -> void:
	_todos.call_deferred()


func _todos() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	_armar_estudio()
	var cuantos := 0
	for lado in 2:
		var faccion: DatosFaccion = load(BANDOS[lado])
		var sufijo: String = ["", "_interior"][lado]
		# El filo de luz lleva el color de su ejército.
		_filo.light_color = faccion.color.lightened(0.7)
		for archivo in ResourceLoader.list_directory("res://datos/unidades"):
			if archivo.ends_with(".tres") and archivo.contains("_interior") == (lado == 1):
				await _unidad(load("res://datos/unidades/" + archivo), faccion.color, archivo.get_basename())
				cuantos += 1
		var edificios := faccion.edificios.duplicate()
		edificios.append(faccion.puesto)
		for datos: DatosEdificio in edificios:
			var modelo: ModeloEdificio = datos.modelo.instantiate()
			modelo.color_bando = faccion.color
			await _retratar(modelo, datos.resource_path.get_file().get_basename().trim_suffix("_interior").trim_suffix("_litoral") + sufijo, 34.0, 215.0)
			cuantos += 1
		for datos in Aviacion.CATALOGO:
			await _aeronave(datos, faccion, datos.resource_path.get_file().get_basename() + sufijo)
			cuantos += 1
		for archivo in ResourceLoader.list_directory("res://datos/defensas"):
			var defensa: DatosDefensa = load("res://datos/defensas/" + archivo) if archivo.ends_with(".tres") else null
			# Los restos de un vehículo no se construyen: no llevan retrato.
			if defensa and defensa.pieza:
				await _defensa(defensa, faccion.color, archivo.get_basename() + sufijo)
				cuantos += 1
	for pieza: String in _piezas(ModeloEdificio.MEJORAS).map(func(m: MeshInstance3D) -> String: return m.name):
		var suelta := MeshInstance3D.new()
		suelta.mesh = Figuras.malla(ModeloEdificio.MEJORAS, pieza, COLOR_MEJORAS)
		suelta.material_override = Figuras.material()
		await _retratar(suelta, "mejora_" + pieza, 24.0, 208.0)
		cuantos += 1
	print("%d retratos" % cuantos)
	quit()


func _armar_estudio() -> void:
	root.add_child(_toma)
	_toma.size = Vector2i(TOMA, TOMA)
	_toma.own_world_3d = true
	_toma.transparent_bg = true
	_toma.msaa_3d = Viewport.MSAA_8X
	_toma.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ambiente := Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.background_color = Color.BLACK
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.ambient_light_color = Color(0.74, 0.76, 0.78)
	ambiente.ambient_light_energy = 0.7
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.tonemap_exposure = 1.12
	ambiente.adjustment_enabled = true
	ambiente.adjustment_saturation = 0.55
	ambiente.adjustment_contrast = 1.08
	var aire := WorldEnvironment.new()
	aire.environment = ambiente
	_toma.add_child(aire)
	_luz(Vector3(-38, 155, 0), Color(0.97, 0.94, 0.88), 2.3).shadow_enabled = true
	_filo = _luz(Vector3(-18, -35, 0), Color.WHITE, 1.9)
	_toma.add_child(_puesto)
	_camara.projection = Camera3D.PROJECTION_PERSPECTIVE
	_camara.fov = 16.0
	_toma.add_child(_camara)


func _luz(giro: Vector3, color: Color, fuerza: float) -> DirectionalLight3D:
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = giro
	luz.light_color = color
	luz.light_energy = fuerza
	_toma.add_child(luz)
	return luz


func _unidad(datos: DatosUnidad, color: Color, nombre: String) -> void:
	var modelo: ModeloUnidad = datos.modelo.instantiate()
	_puesto.add_child(modelo)
	modelo.pintar(color)
	modelo.asomar(true)
	for i in 30:
		modelo.animar(0.0, 0.03)
	if datos.es_vehiculo:
		await _retratar(modelo, nombre, 20.0, 218.0)
		return
	modelo.rotation_degrees.y = GIROS.get(nombre, 200.0)
	var alto: float = DE_LEJOS.get(nombre.trim_suffix("_interior"), ALTO_SOLDADO)
	_apuntar(Vector3(0.0, MIRA_SOLDADO - (alto - ALTO_SOLDADO) * 0.35, 0.0), alto, 6.0)
	await _tomar(nombre, false)
	modelo.free()


func _aeronave(datos: DatosAereo, faccion: DatosFaccion, nombre: String) -> void:
	var escena := faccion.modelo_de(datos.modelo)
	var nodo := Node3D.new()
	for pieza: MeshInstance3D in _piezas(escena):
		if pieza.name == "paracaidas":
			continue
		var malla := MeshInstance3D.new()
		malla.mesh = Figuras.malla(escena, pieza.name, faccion.color)
		malla.material_override = Figuras.material_de_asomado()
		malla.transform = pieza.transform
		nodo.add_child(malla)
	await _retratar(nodo, nombre, 24.0, 222.0)


func _defensa(datos: DatosDefensa, color: Color, nombre: String) -> void:
	const ENTORNO := preload("res://arte/entorno/entorno.glb")
	var nodo := Node3D.new()
	# Tres seguidas, para que se lea como una línea.
	for i in 3:
		var malla := MeshInstance3D.new()
		malla.mesh = Figuras.malla(ENTORNO, datos.pieza, color)
		malla.material_override = Figuras.material()
		malla.position = Vector3(i - 1.0, 0.0, 0.0) if not datos.es_mina() else Vector3([-0.55, 0.5, 0.0][i], 0.0, [0.1, 0.2, -0.45][i])
		nodo.add_child(malla)
		if datos.sobre_zanja:
			var abajo := MeshInstance3D.new()
			abajo.mesh = Figuras.malla(ENTORNO, "trinchera", color)
			abajo.material_override = Figuras.material()
			abajo.position = malla.position * 1.6
			abajo.scale.x = 1.6
			nodo.add_child(abajo)
	if Figuras.tiene(ENTORNO, datos.pieza + "_punta"):
		for lado: float in [0.0, PI]:
			var punta := MeshInstance3D.new()
			punta.mesh = Figuras.malla(ENTORNO, datos.pieza + "_punta", color)
			punta.material_override = Figuras.material()
			punta.basis = Basis(Vector3.UP, lado)
			punta.position = punta.basis * Vector3(1.0, 0.0, 0.0)
			nodo.add_child(punta)
	await _retratar(nodo, nombre, 32.0, 208.0)


func _piezas(escena: PackedScene) -> Array:
	var raiz := escena.instantiate()
	var salen := raiz.find_children("*", "MeshInstance3D", true, false)
	raiz.queue_free()
	return salen


## De cuerpo entero, encuadrado a su tamaño.
func _retratar(modelo: Node3D, nombre: String, altura: float, giro: float) -> void:
	if not modelo.get_parent():
		_puesto.add_child(modelo)
	modelo.rotation_degrees.y = giro
	var caja := AABB()
	var mallas := modelo.find_children("*", "MeshInstance3D", true, false)
	if modelo is MeshInstance3D:
		mallas.append(modelo)
	for malla: MeshInstance3D in mallas:
		if malla.mesh and malla.is_visible_in_tree():
			var suya := malla.global_transform * malla.mesh.get_aabb()
			caja = suya if caja.size == Vector3.ZERO else caja.merge(suya)
	_apuntar(caja.get_center(), caja.size.length() * 1.05, altura)
	await _tomar(nombre, true)
	modelo.free()


## La cámara a la distancia en la que ese alto llena la toma.
func _apuntar(centro: Vector3, alto: float, altura: float) -> void:
	var lejos := alto / 2.0 / tan(deg_to_rad(_camara.fov / 2.0))
	_camara.position = centro + Vector3(0.0, sin(deg_to_rad(altura)), cos(deg_to_rad(altura))) * lejos
	_camara.look_at(centro)
	_camara.far = lejos * 3.0


func _tomar(nombre: String, ajustar: bool) -> void:
	var piden := OS.get_cmdline_user_args()
	if not piden.is_empty() and not nombre.contains(piden[0]):
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var foto := _toma.get_texture().get_image()
	foto.convert(Image.FORMAT_RGBA8)
	if ajustar:
		var usado := foto.get_used_rect()
		var lado := ceili(maxi(usado.size.x, usado.size.y) * (1.0 + MARGEN * 2.0))
		var cuadro := Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
		cuadro.blit_rect(foto, usado, (Vector2i(lado, lado) - usado.size) / 2)
		foto = cuadro
	foto.fix_alpha_edges()
	foto.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	foto.adjust_bcs(BRILLO, 1.04, SATURACION)
	if nombre in CON_CRUZ:
		foto.fill_rect(Rect2i(134, 8, 50, 50), Color(0.55, 0.1, 0.09))
		foto.fill_rect(Rect2i(152, 14, 14, 38), Color(0.87, 0.85, 0.79))
		foto.fill_rect(Rect2i(140, 26, 38, 14), Color(0.87, 0.85, 0.79))
	foto.save_png(DESTINO + nombre + ".png")
