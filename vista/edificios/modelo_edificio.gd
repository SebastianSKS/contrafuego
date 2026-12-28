class_name ModeloEdificio
extends Node3D
## Un edificio hecho en Blender (herramientas/blender/edificios.py). El origen es el
## centro de su base. Trae dos piezas: "base", y "alto", que se cae al derrumbarse. Y puntos con
## nombre: "asta" lleva una bandera; "radar", una antena que gira; y por "chimenea" y
## "soldadura" salen humo y chispas mientras prepara algo.

const QUEMADO := Color(0.36, 0.33, 0.3)
const DURACION_DERRUMBE := 0.9
## Las ruinas se quedan este tiempo y luego se hunden.
const DURACION_RUINA := 6.0

const MEJORAS := preload("res://arte/edificios/mejoras.glb")
## A cuánto de la esquina del edificio se paran sus mejoras, y de qué altura sale un disparo
## de ahí o, si el edificio es una torre, de lo alto.
const FUERA := 0.75
const ALTO_NIDO := 0.7
const ALTO_TORRE := 5.2
## Desde esta altura un edificio cuenta como torre.
const ES_TORRE := 5.0

const CERRADA := preload("res://vista/mapa/superficie.gdshader")
const ABIERTA := preload("res://vista/mapa/superficie_abierta.gdshader")
const TELA := preload("res://vista/edificios/tela.gdshader")
## Desde este daño se ven los boquetes de lado a lado.
const DANO_ABRE := 0.35
## Lo que ya mide una obra recién empezada, y hasta qué parte de ella solo suben los muros.
const PRIMERA_HILADA := 0.16
const MUROS := 0.85
## Hacia dónde se va la tela de las banderas, en radianes, y vueltas por segundo del radar.
const VIENTO := 0.5
const GIRO_RADAR := 0.22

static var _material_tela: ShaderMaterial

@export var figura: PackedScene

var color_bando := Color.WHITE
## Prepara algo: hay gente trabajando adentro.
var trabaja := false
## Hasta qué altura se ve, en una obra.
var corte := INF

var _avance := 1.0
var _tope := 0.0
var _radares: Array[MeshInstance3D] = []
## Lo que no se pone hasta el final.
var _al_final: Array[MeshInstance3D] = []
var _dano := 0.0
var _alto: MeshInstance3D
var _material := Figuras.nueva_superficie()
var _puestas: Dictionary[int, MeshInstance3D] = {}
## De dónde sale su disparo, desde su origen.
var _boca := Vector3.UP * 2.0


func _ready() -> void:
	_tope = _poner("base").mesh.get_aabb().end.y
	_alto = _poner("alto")
	_tope = maxf(_tope, _alto.mesh.get_aabb().end.y)
	for lugar in Figuras.marcas(figura, "asta"):
		# Aunque el edificio esté girado, el viento sopla hacia el mismo lado.
		_colgar("tela", lugar, _tela(), VIENTO - rotation.y)
	for lugar in Figuras.marcas(figura, "radar"):
		_radares.append(_colgar("radar", lugar, Figuras.material_de_asomado(), 0.0))


## Va con lo de arriba: si se derrumba, cae junto.
func _colgar(pieza: String, lugar: Vector3, material: Material, giro: float) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = Figuras.malla(Obra.PIEZAS, pieza, color_bando)
	nodo.material_override = material
	nodo.position = lugar
	nodo.rotation.y = giro
	_alto.add_child(nodo)
	_al_final.append(nodo)
	return nodo


static func _tela() -> ShaderMaterial:
	if _material_tela == null:
		_material_tela = ShaderMaterial.new()
		_material_tela.shader = TELA
	return _material_tela


## Cuánto va de la obra: los muros suben y, al final, lo que sobresale del techo.
func levantar(edificio: Edificio) -> void:
	if edificio.avance == _avance:
		return
	_avance = edificio.avance
	var muros := edificio.datos.altura + 0.2
	corte = INF if _avance >= 1.0 else lerpf(PRIMERA_HILADA, muros, _avance / MUROS) if _avance < MUROS \
		else lerpf(muros, maxf(_tope, muros) + 0.5, (_avance - MUROS) / (1.0 - MUROS))
	for nodo in _al_final:
		nodo.visible = _avance >= 1.0
	_revisar_material()


## Cortar y perforar cuesta: solo mientras hace falta.
func _revisar_material() -> void:
	var abierta := _avance < 1.0 or _dano > DANO_ABRE
	_material.shader = ABIERTA if abierta else CERRADA
	if abierta:
		_material.set_shader_parameter(&"corte", 1000.0 if corte == INF else corte)


func animar(delta: float) -> void:
	for radar in _radares:
		radar.rotation.y += GIRO_RADAR * TAU * delta


## Dónde están esos puntos ahora, en el mundo.
func marcas(nombre: String) -> PackedVector3Array:
	return global_transform * Figuras.marcas(figura, nombre)


func _poner(pieza: String) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = Figuras.malla(figura, pieza, color_bando)
	nodo.material_override = _material
	add_child(nodo)
	return nodo


## Junto a él aparece lo que se le va comprando. Mientras lo preparan, va creciendo.
func mejorar(edificio: Edificio) -> void:
	for cual in _puestas.keys():
		if cual != edificio.mejora and not edificio.mejoras.has(cual):
			_puestas[cual].queue_free()
			_puestas.erase(cual)
	for cual in edificio.mejoras:
		_plantar(edificio, cual).scale = Vector3.ONE
	if edificio.mejora != -1:
		_plantar(edificio, edificio.mejora).scale = Vector3(1.0, lerpf(0.15, 1.0, edificio.avance_mejora), 1.0)


func _plantar(edificio: Edificio, cual: int) -> MeshInstance3D:
	if not _puestas.has(cual):
		var suya := edificio.datos.mejoras[cual]
		var nodo := MeshInstance3D.new()
		nodo.mesh = Figuras.malla(MEJORAS, suya.pieza, color_bando)
		nodo.material_override = _material
		var esquina := Vector3([-1, 1, 1, -1][cual % 4], 0.0, [1, 1, -1, -1][cual % 4])
		var medio := Vector3(edificio.datos.tamano.x, 0.0, edificio.datos.tamano.y) / 2.0
		nodo.position = esquina * (medio + Vector3(FUERA, 0.0, FUERA))
		# Dan la espalda al edificio.
		nodo.rotation.y = atan2(-esquina.x, -esquina.z)
		add_child(nodo)
		_puestas[cual] = nodo
		if suya.arma:
			_boca = Vector3.UP * ALTO_TORRE if edificio.datos.altura > ES_TORRE else nodo.position + Vector3.UP * ALTO_NIDO
	return _puestas[cual]


## Dispara lo que tenga. Devuelve de dónde sale.
func disparar(_turno: int) -> Vector3:
	return to_global(_boca)


## Cuánto daño enseña, de 0 a 1: hollín, boquetes y todo más oscuro.
func danar(cuanto: float) -> void:
	if absf(cuanto - _dano) > 0.005 or (cuanto == 0.0 and _dano > 0.0):
		var abria := _dano > DANO_ABRE
		_dano = cuanto
		_material.set_shader_parameter(&"dano", cuanto)
		_material.set_shader_parameter(&"tinte", Color.WHITE.lerp(QUEMADO, cuanto * cuanto * 0.45))
		if abria != (_dano > DANO_ABRE):
			_revisar_material()


## Lo destruyeron: queda en ruinas un rato y desaparece.
func derrumbar() -> void:
	danar(1.0)
	_material.set_shader_parameter(&"tinte", QUEMADO)
	var caida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caida.tween_property(_alto, ^"position", Vector3(0.5, -1.9, 0.4), DURACION_DERRUMBE)
	caida.tween_property(_alto, ^"rotation", Vector3(0.28, 0.2, -0.32), DURACION_DERRUMBE)
	for puesta in _puestas.values():
		caida.tween_property(puesta, ^"rotation:x", 1.2, DURACION_DERRUMBE)
	caida.tween_property(self, ^"scale", Vector3(1.0, 0.62 * scale.y, 1.0), DURACION_DERRUMBE)
	caida.chain().tween_property(self, ^"position:y", -4.0, 2.5).set_delay(DURACION_RUINA)
	caida.chain().tween_callback(queue_free)
