extends Node3D
## Vitrina de modelos. Arrastrar: girar. Rueda: acercar. Espacio: otra postura.

const TAMANO_MINIMO := 1.6
const TAMANO_MAXIMO := 30.0
const COLORES: Array[Color] = [Color(0.1, 0.52, 0.56), Color(0.78, 0.42, 0.1)]
const VELOCIDAD := 3.8
## {nombre, corre, agachado, blanco}
const POSTURAS: Array[Dictionary] = [
	{nombre = "quieto", corre = false, agachado = false, blanco = false},
	{nombre = "apuntando", corre = false, agachado = false, blanco = true},
	{nombre = "agachado", corre = false, agachado = true, blanco = true},
	{nombre = "corriendo", corre = true, agachado = false, blanco = false},
	{nombre = "corriendo y apuntando", corre = true, agachado = false, blanco = true},
	{nombre = "manejando el dron", corre = false, agachado = false, blanco = false, pilota = true},
	{nombre = "ingeniero trabajando", corre = false, agachado = false, blanco = false, trabaja = true},
	{nombre = "herido, y el médico atendiendo", corre = false, agachado = false, blanco = false, herido = true},
]

var _arrastrando := false
var _postura := 0

@onready var _camara: Camera3D = $Camara
@onready var _texto: Label = $Interfaz/Texto


func _ready() -> void:
	for modelo: Node3D in $Modelos.get_children():
		var color := COLORES[0 if modelo.position.x - modelo.position.z < 0.1 else 1]
		if modelo is ModeloUnidad:
			modelo.pintar(color)
	posar(0)


func _process(delta: float) -> void:
	var postura := POSTURAS[_postura]
	for modelo: Node3D in $Modelos.get_children():
		if not _arrastrando:
			modelo.rotation.y += delta * 0.4
		if modelo is ModeloUnidad:
			modelo.encarar(postura.blanco)
			modelo.agachar(postura.agachado)
			var herido: bool = postura.has("herido")
			var medico: bool = "Medico" in modelo.name
			modelo.tender(herido and not medico)
			modelo.atender(herido and medico)
			modelo.cargar(postura.corre)
			modelo.pilotar(postura.has("pilota") and "Operador" in modelo.name)
			modelo.trabajar(postura.has("trabaja") and "Ingeniero" in modelo.name)
			modelo.animar(VELOCIDAD if postura.corre else 0.0, delta)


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
		for modelo: Node3D in $Modelos.get_children():
			modelo.rotation.y += evento.relative.x * 0.01
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_SPACE:
		posar(_postura + 1)


func posar(cual: int) -> void:
	_postura = cual % POSTURAS.size()
	_texto.text = "Guardia del Litoral a la izquierda y Mando Interior a la derecha.\nFusilero, ametrallador, antiblindaje, médico, tirador, operador de dron, ingeniero, mortero, blindado, camioneta, camión, tanque y obús. Postura: %s\n" % POSTURAS[_postura].nombre \
		+ "Arrastrar: girar     Rueda: acercar     Espacio: otra postura"


func acercar(factor: float) -> void:
	_camara.size = clampf(_camara.size * factor, TAMANO_MINIMO, TAMANO_MAXIMO)
