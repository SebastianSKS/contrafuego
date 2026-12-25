extends Node3D
## Arranque: carga el mapa, lo dibuja y prepara la cámara.

@export var datos_mapa: DatosMapa

var mapa: MapaSim

@onready var _camara: CamaraRts = $Camara
@onready var _sol: DirectionalLight3D = $Sol
@onready var _vista_mapa: VistaMapa = $VistaMapa


func _enter_tree() -> void:
	Acciones.registrar()


func _ready() -> void:
	mapa = MapaSim.desde_datos(datos_mapa)
	if mapa == null:
		var detalle := "\n".join(MapaSim.problemas_de(datos_mapa))
		push_error("Mapa inválido: " + detalle)
		OS.alert(detalle, "El mapa no se puede cargar")
		get_tree().quit(1)
		return
	_vista_mapa.dibujar(mapa)
	_camara.preparar(Rect2(0, 0, mapa.ancho, mapa.alto), Vector2(mapa.inicio_jugador))


func _process(_delta: float) -> void:
	# Sombras nítidas de cerca y completas de lejos.
	_sol.directional_shadow_max_distance = _camara.far


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"pantalla_completa"):
		var ventana := get_window()
		ventana.mode = Window.MODE_MAXIMIZED if ventana.mode == Window.MODE_FULLSCREEN \
			else Window.MODE_FULLSCREEN
