class_name VistaDrones
extends Node3D
## Dibuja los drones en vuelo y, en el suelo, la marca de por dónde pasan.

const ALTURA := 8.5
## A menos de esto de su blanco, o de su operador, va bajando.
const DISTANCIA_PICADA := 12.0
const RAPIDEZ_VERTICAL := 9.0
const ALTURA_FINAL := 1.0
const GIRO_HELICE := 38.0
const BRAZO := 0.42
const CAIDA := 0.9
const OPACIDAD_MARCA := 0.75
const COLOR_CAIDO := Color(0.66, 0.66, 0.66)

static var _material_caido: StandardMaterial3D

## {modelo, helices, marca}
var _drones: Dictionary[int, Dictionary] = {}


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], fraccion: float, delta: float) -> void:
	for id: int in _drones.keys():
		if simulacion.dron(id) == null:
			quitar(id)
	for dron in simulacion.drones:
		if not _drones.has(dron.id):
			_crear(simulacion, dron, facciones[dron.bando])
		var piezas := _drones[dron.id]
		var modelo: Node3D = piezas.modelo
		modelo.visible = lo_ve_el_jugador(simulacion, dron)
		piezas.marca.visible = modelo.visible
		var lugar := dron.posicion_anterior.lerp(dron.posicion, fraccion)
		var alto := move_toward(modelo.position.y, _altura(simulacion, dron), RAPIDEZ_VERTICAL * delta)
		modelo.position = Vector3(lugar.x, alto, lugar.y)
		piezas.marca.position = Vector3(lugar.x, 0.07, lugar.y)
		var paso := dron.posicion - dron.posicion_anterior
		var avanza := paso.length() > 0.01
		if avanza:
			modelo.rotation.y = lerp_angle(modelo.rotation.y, atan2(-paso.x, -paso.y), 1.0 - exp(-8.0 * delta))
		# Se inclina hacia donde va; si ataca, se clava de nariz.
		var nariz := 0.0 if not avanza else (-0.55 if dron.objetivo else -0.25)
		modelo.rotation.x = lerpf(modelo.rotation.x, nariz, 1.0 - exp(-6.0 * delta))
		for helice: Node3D in piezas.helices:
			helice.rotation.y += GIRO_HELICE * delta


static func lo_ve_el_jugador(simulacion: Simulacion, dron: Dron) -> bool:
	return dron.bando == 0 or dron.visto_hasta >= simulacion.tick


func modelo_de(id: int) -> Node3D:
	return _drones[id].modelo if _drones.has(id) else null


## Lo derribaron: cae girando. Devuelve si el jugador lo estaba viendo.
func derribar(id: int) -> bool:
	var modelo := modelo_de(id)
	if modelo == null or not modelo.visible:
		quitar(id)
		return false
	_drones[id].marca.queue_free()
	_drones.erase(id)
	# La silueta que se ve a través de las cosas es solo para los que vuelan.
	if _material_caido == null:
		_material_caido = Figuras.nuevo_material(COLOR_CAIDO)
	for pieza: MeshInstance3D in modelo.get_children():
		pieza.material_override = _material_caido
	var caida := create_tween().set_parallel()
	caida.tween_property(modelo, ^"position:y", 0.2, CAIDA).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	caida.tween_property(modelo, ^"rotation", modelo.rotation + Vector3(2.6, 7.0, 1.3), CAIDA)
	caida.chain().tween_interval(6.0)
	caida.chain().tween_callback(modelo.queue_free)
	return true


func quitar(id: int) -> void:
	if _drones.has(id):
		_drones[id].modelo.queue_free()
		_drones[id].marca.queue_free()
		_drones.erase(id)


func _altura(simulacion: Simulacion, dron: Dron) -> float:
	var hacia := simulacion.punto_de_mira(dron.operador if dron.regresa else dron.objetivo, dron.posicion)
	if hacia == Vector2.INF or (dron.objetivo == 0 and not dron.regresa):
		return ALTURA
	return lerpf(ALTURA_FINAL, ALTURA, clampf(dron.posicion.distance_to(hacia) / DISTANCIA_PICADA, 0.0, 1.0))


func _crear(simulacion: Simulacion, dron: Dron, faccion: DatosFaccion) -> void:
	var escena := faccion.modelo_de(dron.datos.modelo)
	var color := faccion.color
	var modelo := Node3D.new()
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = Figuras.malla(escena, "cuerpo", color)
	cuerpo.material_override = Figuras.material_de_unidad(color)
	modelo.add_child(cuerpo)
	var helices: Array[Node3D] = []
	for x: float in [-BRAZO, BRAZO]:
		for z: float in [-BRAZO, BRAZO]:
			var helice := MeshInstance3D.new()
			helice.mesh = Figuras.malla(escena, "helice", color)
			helice.material_override = Figuras.material_de_unidad(color)
			helice.position = Vector3(x, 0.09, z)
			modelo.add_child(helice)
			helices.append(helice)
	# Uno recién lanzado sale de las manos; el de una partida cargada ya va arriba.
	var operador := simulacion.unidad(dron.operador)
	var cerca := operador != null and operador.posicion.distance_to(dron.posicion) < 3.0
	modelo.position.y = ALTURA_FINAL if cerca else ALTURA
	add_child(modelo)
	var marca := MeshInstance3D.new()
	var aro := TorusMesh.new()
	aro.inner_radius = 0.5
	aro.outer_radius = 0.66
	aro.rings = 24
	aro.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color.lightened(0.35), OPACIDAD_MARCA)
	material.no_depth_test = true
	material.render_priority = 9
	aro.material = material
	marca.mesh = aro
	marca.scale.y = 0.1
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marca)
	_drones[dron.id] = {modelo = modelo, helices = helices, marca = marca}
