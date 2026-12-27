class_name VistaEdificios
extends Node3D
## Dibuja los edificios de la simulación y la silueta del que se va a colocar.
## Los del rival aparecen al descubrirlos y desde entonces se ven siempre.

const COLOR_PERMITIDO := Color(0.45, 1.0, 0.6, 0.4)
const COLOR_IMPEDIDO := Color(1.0, 0.35, 0.28, 0.4)
const COLOR_ALCANCE := Color(0.6, 1.0, 0.75, 0.35)
## Altura visible de una obra recién empezada.
const ALTURA_INICIAL := 0.12
## Desde este daño, de 0 a 1, el edificio echa humo. Y desde este otro, arde.
const DANO_HUMO := 0.25
const DANO_FUEGO := 0.6

var _modelos: Dictionary[int, ModeloEdificio] = {}
var _silueta := MeshInstance3D.new()
var _material_silueta := _translucido(COLOR_PERMITIDO)
var _alcances: Array[MeshInstance3D] = []


func _ready() -> void:
	var malla := BoxMesh.new()
	malla.material = _material_silueta
	_silueta.mesh = malla
	_silueta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_silueta.hide()
	add_child(_silueta)


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion]) -> void:
	for edificio in simulacion.edificios:
		if edificio.vida <= 0.0:
			continue
		if not _modelos.has(edificio.id):
			_crear(edificio, facciones[edificio.bando].color)
		var modelo := _modelos[edificio.id]
		if modelo.color_bando != facciones[edificio.bando].color:
			# Cambió de manos.
			modelo.queue_free()
			_crear(edificio, facciones[edificio.bando].color)
			modelo = _modelos[edificio.id]
		modelo.visible = lo_conoce_el_jugador(edificio)
		modelo.scale.y = lerpf(ALTURA_INICIAL, 1.0, edificio.avance)
		modelo.danar(dano_de(edificio))
		modelo.mejorar(edificio)
		var fortin := modelo as ModeloFortin
		if fortin:
			var blanco := simulacion.unidad(edificio.objetivo)
			fortin.guarnecer(Fortines.gente(edificio), blanco.posicion - edificio.centro() if blanco else Vector2.ZERO,
				get_process_delta_time())


func derrumbar(id: int) -> void:
	var modelo: ModeloEdificio = _modelos.get(id)
	if modelo == null:
		return
	_modelos.erase(id)
	if modelo.visible:
		modelo.derrumbar()
	else:
		modelo.queue_free()


func modelo_de(id: int) -> ModeloEdificio:
	return _modelos.get(id)


static func lo_conoce_el_jugador(edificio: Edificio) -> bool:
	return edificio.bando == ControlOrdenes.BANDO or edificio.descubierto


## Parte de la vida que ha perdido, de 0 a 1. A una obra no se le cuenta lo que le
## falta por construir.
static func dano_de(edificio: Edificio) -> float:
	var entera := edificio.datos.vida * lerpf(Economia.VIDA_DE_OBRA, 1.0, edificio.avance)
	return clampf(1.0 - edificio.vida / entera, 0.0, 1.0)


## Enseña dónde quedaría el edificio y hasta dónde se puede construir.
func mostrar_silueta(simulacion: Simulacion, datos: DatosEdificio, esquina: Vector2i, permitido: bool) -> void:
	var tamano := Vector3(datos.tamano.x, datos.altura, datos.tamano.y)
	(_silueta.mesh as BoxMesh).size = tamano
	_silueta.position = Vector3(esquina.x, 0.05, esquina.y) + tamano / 2.0
	_material_silueta.albedo_color = COLOR_PERMITIDO if permitido else COLOR_IMPEDIDO
	_silueta.show()
	var centros: PackedVector2Array = []
	if datos.dotacion > 0:
		for edificio in simulacion.edificios:
			if edificio.bando == ControlOrdenes.BANDO and Fortines.sostiene(edificio, datos):
				centros.append(edificio.centro())
	elif datos.avanzada:
		for punto in simulacion.economia.puntos:
			if punto.bando == ControlOrdenes.BANDO:
				centros.append(punto.lugar)
	else:
		for edificio in simulacion.edificios:
			if edificio.bando == ControlOrdenes.BANDO and edificio.vida > 0.0 and edificio.terminado() and edificio.datos.deja_construir():
				centros.append(edificio.centro())
	if datos.junto_a_punto:
		for punto in simulacion.economia.puntos:
			if punto.bando == ControlOrdenes.BANDO:
				centros.append(punto.lugar)
	var radio := Fortines.RADIO if datos.dotacion > 0 else Simulacion.RADIO_AVANZADA if datos.avanzada else Simulacion.RADIO_OBRA + 2.0
	for i in centros.size():
		if i == _alcances.size():
			_alcances.append(_crear_alcance())
		(_alcances[i].mesh as TorusMesh).outer_radius = radio
		(_alcances[i].mesh as TorusMesh).inner_radius = (_alcances[i].mesh as TorusMesh).outer_radius - 0.25
		_alcances[i].position = Vector3(centros[i].x, 0.06, centros[i].y)
		_alcances[i].show()
	for i in range(centros.size(), _alcances.size()):
		_alcances[i].hide()


func ocultar_silueta() -> void:
	_silueta.hide()
	for alcance in _alcances:
		alcance.hide()


func silueta_visible() -> bool:
	return _silueta.visible


func _crear(edificio: Edificio, color: Color) -> void:
	var modelo: ModeloEdificio = edificio.datos.modelo.instantiate()
	modelo.color_bando = color
	modelo.position = Vector3(edificio.centro().x, 0.0, edificio.centro().y)
	add_child(modelo)
	_modelos[edificio.id] = modelo


func _crear_alcance() -> MeshInstance3D:
	var malla := TorusMesh.new()
	malla.rings = 72
	malla.ring_segments = 4
	malla.material = _translucido(COLOR_ALCANCE)
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.scale.y = 0.1
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return nodo


static func _translucido(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.render_priority = 6
	return material
