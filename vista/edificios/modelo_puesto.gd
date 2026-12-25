extends ModeloEdificio
## Puesto de Mando provisional: búnker de dos niveles con antena y bandera.
## Ocupa 5 x 5 m. El definitivo llega en la Entrega 8a.

const CONCRETO := Color("8d8b80")
const CONCRETO_OSCURO := Color("6b6a62")
const METAL := Color("3a3f42")
const HUECO := Color("1d2326")
const QUEMADO := Color("33302c")
const DURACION_DERRUMBE := 0.9

var _color := Color.WHITE
var _alto := Node3D.new()
var _materiales: Array[StandardMaterial3D] = []


func _ready() -> void:
	add_child(_alto)
	_caja(self, Vector3(4.9, 1.7, 4.9), Vector3(0.0, 0.85, 0.0), CONCRETO)
	_caja(self, Vector3(4.96, 0.35, 4.96), Vector3(0.0, 1.45, 0.0), _color)
	_caja(self, Vector3(5.0, 0.2, 5.0), Vector3(0.0, 1.75, 0.0), CONCRETO_OSCURO)
	for giro in 4:
		# Una puerta por fachada: se ve igual desde cualquier ángulo de cámara.
		var lado := Node3D.new()
		lado.rotation.y = giro * PI / 2.0
		add_child(lado)
		_caja(lado, Vector3(1.0, 1.2, 0.1), Vector3(0.0, 0.6, 2.45), METAL)
		for x: float in [-1.6, 1.6]:
			_caja(lado, Vector3(0.9, 0.22, 0.1), Vector3(x, 0.95, 2.45), HUECO)
	_caja(_alto, Vector3(2.8, 1.3, 2.8), Vector3(-0.5, 2.5, -0.5), CONCRETO)
	_caja(_alto, Vector3(2.86, 0.4, 2.86), Vector3(-0.5, 2.55, -0.5), HUECO)
	_caja(_alto, Vector3(3.0, 0.22, 3.0), Vector3(-0.5, 3.25, -0.5), _color)
	_caja(_alto, Vector3(0.08, 2.6, 0.08), Vector3(-1.4, 4.6, -1.4), METAL)
	_caja(_alto, Vector3(0.7, 0.05, 0.05), Vector3(-1.4, 5.3, -1.4), METAL)
	_caja(_alto, Vector3(0.07, 2.4, 0.07), Vector3(1.7, 3.0, 1.7), METAL)
	_caja(_alto, Vector3(1.1, 0.65, 0.05), Vector3(1.15, 3.85, 1.7), _color)


## Hay que llamarlo antes de agregarlo al árbol.
func pintar(color_bando: Color) -> void:
	_color = color_bando


func derrumbar() -> void:
	for material in _materiales:
		material.albedo_color = material.albedo_color.lerp(QUEMADO, 0.75)
	var caida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caida.tween_property(_alto, ^"position", Vector3(0.5, -1.9, 0.4), DURACION_DERRUMBE)
	caida.tween_property(_alto, ^"rotation", Vector3(0.28, 0.2, -0.32), DURACION_DERRUMBE)
	caida.tween_property(self, ^"scale", Vector3(1.0, 0.62, 1.0), DURACION_DERRUMBE)


func _caja(padre: Node3D, tamano: Vector3, lugar: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	_materiales.append(material)
	var malla := BoxMesh.new()
	malla.size = tamano
	malla.material = material
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.position = lugar
	padre.add_child(nodo)
