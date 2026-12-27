class_name VistaAire
extends Node3D
## Dibuja los aviones y helicópteros. Su sombra en el suelo la hace el sol.

const GIRO_ROTOR := 26.0
const GIRO_COLA := 40.0
## Dónde van las hélices del helicóptero y la boca de su ametralladora.
const ROTOR := Vector3(0.0, 1.66, 0.0)
const ROTOR_COLA := Vector3(0.2, 1.3, 5.5)
const BOCA := Vector3(0.0, -0.8, -3.4)
## La del avión que la tenga, en la nariz.
const HELICE := Vector3(0.0, 0.0, -4.75)
const GIRO_HELICE := 34.0
const CAIDA := 1.5
## Metros que avanza mientras cae.
const AVANCE_AL_CAER := {true: 22.0, false: 4.0}
const RESTOS := 9.0

## {modelo, rotores, helice}
var _naves: Dictionary[int, Dictionary] = {}
var _reloj := 0.0


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion], fraccion: float, delta: float) -> void:
	_reloj += delta
	for id: int in _naves.keys():
		if simulacion.aviacion.nave(id) == null:
			quitar(id)
	for nave in simulacion.aviacion.naves:
		if not _naves.has(nave.id):
			_crear(nave, facciones[nave.bando])
		var piezas := _naves[nave.id]
		var modelo: Node3D = piezas.modelo
		var lugar := nave.posicion_anterior.lerp(nave.posicion, fraccion)
		modelo.visible = la_ve_el_jugador(simulacion, nave)
		modelo.position = Vector3(lugar.x, nave.datos.altura, lugar.y)
		var antes := modelo.rotation.y
		modelo.rotation.y = lerp_angle(antes, atan2(-nave.rumbo.x, -nave.rumbo.y), 1.0 if delta == 0.0 else 1.0 - exp(-8.0 * delta))
		if piezas.helice:
			piezas.helice.rotation.z += GIRO_HELICE * delta
		if nave.datos.bombas == 0:
			# Se inclina hacia donde avanza y nunca está del todo quieto.
			var paso := (nave.posicion - nave.posicion_anterior) * Simulacion.TICKS_POR_SEGUNDO
			modelo.position.y += sin(_reloj * 1.7 + nave.id) * 0.25
			modelo.rotation.x = lerpf(modelo.rotation.x, -0.016 * paso.dot(nave.rumbo), 1.0 - exp(-3.0 * delta))
			modelo.rotation.z = lerpf(modelo.rotation.z, 0.012 * paso.cross(nave.rumbo), 1.0 - exp(-3.0 * delta))
			piezas.rotores[0].rotation.y += GIRO_ROTOR * delta
			piezas.rotores[1].rotation.x += GIRO_COLA * delta


static func la_ve_el_jugador(simulacion: Simulacion, nave: Aeronave) -> bool:
	return nave.bando == 0 or nave.visto_hasta >= simulacion.tick


func modelo_de(id: int) -> Node3D:
	return _naves[id].modelo if _naves.has(id) else null


## De dónde sale su disparo.
func boca(id: int) -> Vector3:
	return _naves[id].modelo.to_global(BOCA)


## La derribaron: cae girando y "al_tocar" recibe dónde. Devuelve si el jugador la veía.
func derribar(id: int, al_tocar: Callable) -> bool:
	var modelo := modelo_de(id)
	if modelo == null or not modelo.visible:
		quitar(id)
		return false
	var rotores: Array = _naves[id].rotores
	_naves.erase(id)
	var hasta := modelo.position - modelo.basis.z * float(AVANCE_AL_CAER[rotores.is_empty()])
	hasta.y = 0.5
	var caida := create_tween().set_parallel()
	caida.tween_property(modelo, ^"position:x", hasta.x, CAIDA)
	caida.tween_property(modelo, ^"position:z", hasta.z, CAIDA)
	caida.tween_property(modelo, ^"position:y", hasta.y, CAIDA).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	caida.tween_property(modelo, ^"rotation", modelo.rotation + (Vector3(-0.5, 0.4, 1.3) if rotores.is_empty() else Vector3(-0.35, 9.0, 0.5)), CAIDA)
	caida.chain().tween_callback(func() -> void:
		for pieza: MeshInstance3D in modelo.get_children():
			pieza.material_override = Figuras.nuevo_material(Color(0.2, 0.19, 0.18))
		al_tocar.call(Vector2(hasta.x, hasta.z)))
	caida.chain().tween_interval(RESTOS)
	caida.chain().tween_property(modelo, ^"position:y", -3.0, 2.0)
	caida.chain().tween_callback(modelo.queue_free)
	return true


func quitar(id: int) -> void:
	if _naves.has(id):
		_naves[id].modelo.queue_free()
		_naves.erase(id)


func _crear(nave: Aeronave, faccion: DatosFaccion) -> void:
	var escena := faccion.modelo_de(nave.datos.modelo)
	var color := faccion.color
	var modelo := Node3D.new()
	_pieza(modelo, escena, "cuerpo", color)
	var rotores: Array[Node3D] = []
	if nave.datos.bombas == 0:
		rotores = [_pieza(modelo, escena, "rotor", color), _pieza(modelo, escena, "rotor_cola", color)]
		rotores[0].position = ROTOR
		rotores[1].position = ROTOR_COLA
		rotores[1].rotation.z = PI / 2.0
	var helice: MeshInstance3D = null
	if Figuras.tiene(escena, "helice"):
		helice = _pieza(modelo, escena, "helice", color)
		helice.position = HELICE
	modelo.rotation.y = atan2(-nave.rumbo.x, -nave.rumbo.y)
	add_child(modelo)
	_naves[nave.id] = {modelo = modelo, rotores = rotores, helice = helice}


func _pieza(modelo: Node3D, escena: PackedScene, cual: String, color: Color) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.mesh = Figuras.malla(escena, cual, color)
	pieza.material_override = Figuras.material_de_unidad()
	modelo.add_child(pieza)
	return pieza
