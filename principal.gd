extends Node3D
## Arranque y ritmo de la partida: avanza la simulación a pasos fijos y
## le pide a la vista que la dibuje en cada cuadro.

## Si la PC se traba, se pierde tiempo de juego en vez de congelarse para alcanzarlo.
const TICKS_MAXIMOS_POR_CUADRO := 5

@export var datos_mapa: DatosMapa
## Una por bando. El bando 0 es el del jugador.
@export var facciones: Array[DatosFaccion]
@export var unidades_iniciales: Array[DatosUnidad]

var mapa: MapaSim
var simulacion: Simulacion
var seleccion := Seleccion.new()
var pausado := false

var _acumulado := 0.0

@onready var _camara: CamaraRts = $Camara
@onready var _sol: DirectionalLight3D = $Sol
@onready var _vista_mapa: VistaMapa = $VistaMapa
@onready var _vista_unidades: VistaUnidades = $VistaUnidades
@onready var _vista_ordenes: VistaOrdenes = $VistaOrdenes
@onready var _control: ControlOrdenes = $Interfaz/Control
@onready var _panel_seleccion: PanelContainer = $Interfaz/PanelSeleccion
@onready var _aviso_pausa: Label = $Interfaz/Pausa


func _enter_tree() -> void:
	Acciones.registrar()


func _ready() -> void:
	mapa = MapaSim.desde_datos(datos_mapa)
	if mapa == null:
		var detalle := "\n".join(MapaSim.problemas_de(datos_mapa))
		push_error("Mapa inválido: " + detalle)
		OS.alert(detalle, "El mapa no se puede cargar")
		set_process(false)
		get_tree().quit(1)
		return
	simulacion = Simulacion.new(mapa)
	_vista_mapa.dibujar(mapa)
	_camara.preparar(Rect2(0, 0, mapa.ancho, mapa.alto), Vector2(mapa.inicio_jugador))
	_control.preparar(simulacion, seleccion, _camara, _vista_ordenes)
	for i in unidades_iniciales.size():
		# En dos filas, con espacio para distinguirlos.
		var lugar := Vector2(mapa.inicio_jugador) + Vector2(i % 4 - 1.5, floorf(i / 4.0)) * 2.0
		simulacion.crear_unidad(unidades_iniciales[i], ControlOrdenes.BANDO, lugar)


func _process(delta: float) -> void:
	# Sombras nítidas de cerca y completas de lejos.
	_sol.directional_shadow_max_distance = _camara.far
	if not pausado:
		_acumulado = minf(_acumulado + delta, TICKS_MAXIMOS_POR_CUADRO * Simulacion.DURACION_TICK)
	while _acumulado >= Simulacion.DURACION_TICK:
		_acumulado -= Simulacion.DURACION_TICK
		simulacion.avanzar()
	var fraccion := _acumulado / Simulacion.DURACION_TICK
	var delta_vista := 0.0 if pausado else delta
	_control.actualizar(fraccion)
	_vista_unidades.actualizar(simulacion, facciones, seleccion, fraccion, delta_vista)
	_vista_ordenes.actualizar(simulacion, seleccion, fraccion, delta)
	_panel_seleccion.actualizar(simulacion, seleccion)


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"pausa"):
		pausado = not pausado
		_aviso_pausa.visible = pausado
	elif evento.is_action_pressed(&"pantalla_completa"):
		var ventana := get_window()
		ventana.mode = Window.MODE_MAXIMIZED if ventana.mode == Window.MODE_FULLSCREEN \
			else Window.MODE_FULLSCREEN
