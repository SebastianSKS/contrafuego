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
## Donde el avión trae más de una, dónde va cada cual. Por el nombre de su modelo.
const HELICES: Dictionary[String, Array] = {
	"carguero_aereo": [Vector3(-2.7, 0.95, -2.35), Vector3(2.7, 0.95, -2.35)],
	"carguero_aereo_interior": [Vector3(0.0, 0.0, -4.35)],
}
## Metros sobre el suelo a los que se abre el paracaídas y lo que se mece quien cuelga.
const MECE := 0.12
const PARACAIDAS := preload("res://arte/unidades/carguero_aereo.glb")
const CAIDA := 1.5
## Metros que avanza mientras cae.
const AVANCE_AL_CAER := {true: 22.0, false: 4.0}
const RESTOS := 9.0

## {modelo, rotores, helices}
var _naves: Dictionary[int, Dictionary] = {}
## Uno por paracaidista que se ve caer, y su tela.
var _colgados: Array[Node3D] = []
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
		for helice: Node3D in piezas.helices:
			helice.rotation.z += GIRO_HELICE * delta
		if nave.datos.es_helicoptero():
			# Se inclina hacia donde avanza y nunca está del todo quieto.
			var paso := (nave.posicion - nave.posicion_anterior) * Simulacion.TICKS_POR_SEGUNDO
			modelo.position.y += sin(_reloj * 1.7 + nave.id) * 0.25
			modelo.rotation.x = lerpf(modelo.rotation.x, -0.016 * paso.dot(nave.rumbo), 1.0 - exp(-3.0 * delta))
			modelo.rotation.z = lerpf(modelo.rotation.z, 0.012 * paso.cross(nave.rumbo), 1.0 - exp(-3.0 * delta))
			piezas.rotores[0].rotation.y += GIRO_ROTOR * delta
			piezas.rotores[1].rotation.x += GIRO_COLA * delta


## Bajan meciéndose hasta el punto donde van a aparecer.
func bajar(simulacion: Simulacion, facciones: Array[DatosFaccion], fraccion: float) -> void:
	var usados := 0
	for salto in simulacion.aviacion.saltos:
		if salto.bando != 0 and not _alguien_ve(simulacion, salto.lugar):
			continue
		if usados == _colgados.size():
			_colgados.append(_colgar())
		var nodo := _colgados[usados]
		usados += 1
		var datos: DatosUnidad = simulacion.aviacion.gente(salto.bando)[salto.cual]
		var color := facciones[salto.bando].color
		if not nodo.has_meta(&"datos") or nodo.get_meta(&"datos") != datos:
			nodo.set_meta(&"datos", datos)
			for hijo in nodo.get_children():
				hijo.free()
			_pieza(nodo, PARACAIDAS, "paracaidas", color)
			var soldado: ModeloUnidad = datos.modelo.instantiate()
			nodo.add_child(soldado)
			soldado.pintar(color)
			soldado.animar(0.0, 0.1)
		var falta := clampf((salto.hasta - simulacion.tick - fraccion) / float(salto.hasta - salto.desde), 0.0, 1.0)
		nodo.show()
		nodo.position = Vector3(salto.lugar.x, falta * Aviacion.CATALOGO[Aviacion.PARACAIDISTAS].altura, salto.lugar.y)
		nodo.rotation = Vector3(sin(_reloj * 1.9 + salto.cual) * MECE * falta, salto.cual * 1.3, cos(_reloj * 1.6 + salto.cual) * MECE * falta)
		# Se abre en el primer cuarto de la caída.
		nodo.get_child(0).scale = Vector3(1.0, 1.0, 1.0) * clampf((1.0 - falta) * 4.0, 0.15, 1.0)
	for i in range(usados, _colgados.size()):
		_colgados[i].hide()


func colgados_visibles() -> int:
	return _colgados.filter(func(nodo: Node3D) -> bool: return nodo.visible).size()


func _colgar() -> Node3D:
	var nodo := Node3D.new()
	add_child(nodo)
	return nodo


static func _alguien_ve(simulacion: Simulacion, lugar: Vector2) -> bool:
	return simulacion.unidades.any(func(u: Unidad) -> bool:
		return u.bando == 0 and u.posicion.distance_to(lugar) <= Aviacion.SE_NOTA)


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
	if nave.datos.es_helicoptero():
		rotores = [_pieza(modelo, escena, "rotor", color), _pieza(modelo, escena, "rotor_cola", color)]
		rotores[0].position = ROTOR
		rotores[1].position = ROTOR_COLA
		rotores[1].rotation.z = PI / 2.0
	var helices: Array[Node3D] = []
	if Figuras.tiene(escena, "helice"):
		for lugar: Vector3 in HELICES.get(escena.resource_path.get_file().get_basename(), [HELICE]):
			helices.append(_pieza(modelo, escena, "helice", color))
			helices[-1].position = lugar
	modelo.rotation.y = atan2(-nave.rumbo.x, -nave.rumbo.y)
	add_child(modelo)
	_naves[nave.id] = {modelo = modelo, rotores = rotores, helices = helices}


func _pieza(modelo: Node3D, escena: PackedScene, cual: String, color: Color) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	pieza.mesh = Figuras.malla(escena, cual, color)
	pieza.material_override = Figuras.material_de_unidad(color)
	modelo.add_child(pieza)
	return pieza
