extends Node3D
## Vitrina para aprobar el estilo. Rueda: acercar. Arrastrar: girar.

const TAMANO_MINIMO := 1.6
const TAMANO_MAXIMO := 24.0

var _arrastrando := false

@onready var _camara: Camera3D = $Camara
@onready var _giratorios: Array[Node3D] = [$Azul, $Naranja, $Actual]


func _ready() -> void:
	var actual: ModeloUnidad = $Actual
	actual.pintar($Azul.color_bando)


func _process(delta: float) -> void:
	if not _arrastrando:
		_girar(delta * 0.5)


func _unhandled_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton:
		if boton.button_index == MOUSE_BUTTON_LEFT:
			_arrastrando = boton.pressed
		elif boton.pressed and boton.button_index == MOUSE_BUTTON_WHEEL_UP:
			acercar(0.88)
		elif boton.pressed and boton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			acercar(1.0 / 0.88)
	elif evento is InputEventMouseMotion and _arrastrando:
		_girar(evento.relative.x * 0.01)


func acercar(factor: float) -> void:
	_camara.size = clampf(_camara.size * factor, TAMANO_MINIMO, TAMANO_MAXIMO)


func _girar(angulo: float) -> void:
	for modelo in _giratorios:
		modelo.rotation.y += angulo
