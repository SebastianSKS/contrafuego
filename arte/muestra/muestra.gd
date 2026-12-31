extends Node3D
## Vitrina de modelos: los soldados y, con las flechas, los vehículos de cada ejército.
## Arrastrar: girar. Rueda: acercar. Espacio: otra postura.

const TAMANO_MINIMO := 1.6
const TAMANO_MAXIMO := 30.0
const FACCIONES: Array[DatosFaccion] = [preload("res://datos/facciones/guardia_litoral.tres"), preload("res://datos/facciones/mando_interior.tres")]
const PAGINAS: Array[String] = ["Guardia del Litoral a la izquierda y Mando Interior a la derecha", "Vehículos de la Guardia del Litoral", "Vehículos del Mando Interior"]
const TAMANOS: Array[float] = [7.5, 22.0, 22.0]
## Los vehículos van en filas de tantos, separados estos metros a lo ancho y a lo hondo de la pantalla.
const POR_FILA := 4
const LUGAR := Vector2(8.2, 9.0)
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
var _pagina := 0
## Por página, lo que se ve en ella.
var _cosas: Array[Array] = [[], [], []]

@onready var _camara: Camera3D = $Camara
@onready var _texto: Label = $Interfaz/Texto


func _ready() -> void:
	for modelo: ModeloUnidad in $Modelos.get_children():
		modelo.pintar(FACCIONES[0 if modelo.position.x - modelo.position.z < 0.1 else 1].color)
		_cosas[0].append(modelo)
	for lado in FACCIONES.size():
		_estacionar(lado)
	posar(0)
	hojear(0)


## Todos los vehículos que fabrica ese ejército, cada uno con su nombre.
func _estacionar(lado: int) -> void:
	var taller: DatosEdificio = FACCIONES[lado].edificios.filter(func(e: DatosEdificio) -> bool: return e.repara)[0]
	var derecha := Vector3(1.0, 0.0, -1.0).normalized()
	var fondo := Vector3(-1.0, 0.0, -1.0).normalized()
	for i in taller.recluta.size():
		var fila := i / POR_FILA
		var en_fila := mini(POR_FILA, taller.recluta.size() - fila * POR_FILA)
		var lugar := derecha * (i % POR_FILA - (en_fila - 1) / 2.0) * LUGAR.x + fondo * (1 - fila) * LUGAR.y
		var modelo: ModeloUnidad = taller.recluta[i].modelo.instantiate()
		$Modelos.add_child(modelo)
		modelo.pintar(FACCIONES[lado].color)
		modelo.position = lugar
		modelo.rotation_degrees.y = 175.0
		var letrero := Label3D.new()
		letrero.text = taller.recluta[i].nombre
		letrero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		letrero.no_depth_test = true
		letrero.font_size = 48
		letrero.outline_size = 14
		letrero.pixel_size = 0.012
		letrero.position = lugar - fondo * 3.6
		$Letreros.add_child(letrero)
		_cosas[lado + 1].append_array([modelo, letrero])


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
	elif evento is InputEventKey and evento.pressed and not evento.echo:
		match evento.keycode:
			KEY_SPACE:
				posar(_postura + 1)
			KEY_RIGHT:
				hojear(_pagina + 1)
			KEY_LEFT:
				hojear(_pagina - 1)


func posar(cual: int) -> void:
	_postura = cual % POSTURAS.size()
	_escribir()


## Los soldados o los vehículos de un ejército.
func hojear(cual: int) -> void:
	_pagina = posmod(cual, PAGINAS.size())
	for i in _cosas.size():
		for cosa: Node3D in _cosas[i]:
			cosa.visible = i == _pagina
	_camara.size = TAMANOS[_pagina]
	# Los soldados están más cerca de la cámara: así quedan a media pantalla.
	_camara.v_offset = -1.3 if _pagina == 0 else 0.0
	_escribir()


func _escribir() -> void:
	_texto.text = "%s.\n%sFlechas: soldados o vehículos     Arrastrar: girar     Rueda: acercar" % [PAGINAS[_pagina],
		"Postura: %s     Espacio: otra postura     " % POSTURAS[_postura].nombre if _pagina == 0 else ""]


func acercar(factor: float) -> void:
	_camara.size = clampf(_camara.size * factor, TAMANO_MINIMO, TAMANO_MAXIMO)
