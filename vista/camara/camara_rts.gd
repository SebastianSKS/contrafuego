class_name CamaraRts
extends Camera3D
## Cámara isométrica: flechas, bordes de pantalla, arrastre con el botón central,
## rueda para acercar hacia el cursor y giro de 90 grados con Q y E.

const INCLINACION := deg_to_rad(40.0)
const GIRO_INICIAL := deg_to_rad(45.0)
const ZOOM_CERCA := 14.0
const ZOOM_LEJOS := 80.0
const PASO_ZOOM := 1.15
const MARGEN_BORDE := 10.0
## Pantallas por segundo que recorre la cámara, con cualquier zoom.
const VELOCIDAD := 1.1
## Rapidez con la que el movimiento alcanza su objetivo. Más alto, más seco.
const SUAVIZADO := 14.0
## Lo más que la mueve una explosión, en metros, y lo que se le quita por segundo.
const SACUDIDA := 0.42
const SE_CALMA := 1.9

## Lo que el jugador elige en las opciones.
static var con_bordes := true
static var rapidez := 1.0
static var con_sacudidas := true

## Se apaga en las mediciones, para que el ratón real no mueva la cámara.
var bordes_activos := true

var _limites := Rect2(0, 0, 1, 1)
var _inicio := Vector2.ZERO
var _foco := Vector2.ZERO
var _foco_meta := Vector2.ZERO
var _zoom_meta := 40.0
var _giro := GIRO_INICIAL
var _cuartos := 0
var _arrastrando := false
## Al abrir, Godot dice que el ratón está en (0, 0) aunque no sea cierto.
var _raton_dentro := false
## De 0 a 1.
var _sacudida := 0.0


func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = _zoom_meta
	_colocar()


## Prepara la cámara para un mapa: hasta dónde llega y dónde empieza.
func preparar(limites: Rect2, inicio: Vector2) -> void:
	_limites = limites
	_inicio = inicio
	_foco_meta = _acotar(inicio)
	_foco = _foco_meta
	_colocar()


func ir_a(punto: Vector2) -> void:
	_foco_meta = _acotar(punto)


func foco() -> Vector2:
	return _foco


## Algo tronó en ese lugar: 1 es un cohete. Se siente más entre más cerca del centro.
func sacudir(lugar: Vector2, fuerza: float) -> void:
	if con_sacudidas:
		_sacudida = minf(_sacudida + fuerza * 0.3 * maxf(1.0 - lugar.distance_to(_foco) / size, 0.0), 1.0)


## Hacia dónde mira, en radianes.
func giro() -> float:
	return _giro


## Metros de suelo que abarca la pantalla, a lo ancho y hacia el fondo.
func a_la_vista() -> Vector2:
	var pantalla := get_viewport().get_visible_rect().size
	return Vector2(size * pantalla.x / pantalla.y, size / sin(INCLINACION))


func girar(cuartos: int) -> void:
	_cuartos += cuartos


## Acerca (pasos > 0) o aleja (pasos < 0) dejando quieto el punto bajo el cursor.
func acercar(pasos: float, en_pantalla: Vector2) -> void:
	var antes := _zoom_meta
	_zoom_meta = clampf(_zoom_meta * pow(PASO_ZOOM, -pasos), ZOOM_CERCA, ZOOM_LEJOS)
	var hacia := punto_en_suelo(en_pantalla) - _foco
	# Lo que hay bajo el cursor queda a "hacia" del centro con el tamaño actual.
	_foco_meta = _acotar(_foco_meta + hacia * (antes - _zoom_meta) / size)


## Punto del suelo (en metros del mapa) que se ve en esa posición de la pantalla.
func punto_en_suelo(en_pantalla: Vector2) -> Vector2:
	var origen := project_ray_origin(en_pantalla)
	var direccion := project_ray_normal(en_pantalla)
	var punto := origen - direccion * (origen.y / direccion.y)
	return Vector2(punto.x, punto.z)


## Hacia dónde empuja el ratón al tocar un borde. Fuera de la ventana no empuja.
static func direccion_borde(raton: Vector2, pantalla: Vector2) -> Vector2:
	if not Rect2(Vector2.ZERO, pantalla).has_point(raton):
		return Vector2.ZERO
	var direccion := Vector2.ZERO
	if raton.x < MARGEN_BORDE:
		direccion.x = -1.0
	elif raton.x >= pantalla.x - MARGEN_BORDE:
		direccion.x = 1.0
	if raton.y < MARGEN_BORDE:
		direccion.y = -1.0
	elif raton.y >= pantalla.y - MARGEN_BORDE:
		direccion.y = 1.0
	return direccion


func _process(delta: float) -> void:
	var direccion := Input.get_vector(
		&"camara_izquierda", &"camara_derecha", &"camara_arriba", &"camara_abajo")
	if bordes_activos and con_bordes and _raton_dentro and not _arrastrando and get_window().has_focus():
		direccion += direccion_borde(
			get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size)
	if direccion != Vector2.ZERO:
		var paso := direccion.limit_length() * VELOCIDAD * rapidez * size * delta
		_foco_meta = _acotar(_foco_meta + paso.rotated(-_giro))
	var avance := 1.0 - exp(-SUAVIZADO * delta)
	_foco = _foco.lerp(_foco_meta, avance)
	size = lerpf(size, _zoom_meta, avance)
	_giro = lerpf(_giro, GIRO_INICIAL + _cuartos * PI / 2.0, avance)
	_sacudida = maxf(_sacudida - SE_CALMA * delta, 0.0)
	_colocar()


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		_raton_dentro = true


func _unhandled_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	var movimiento := evento as InputEventMouseMotion
	if boton:
		if boton.button_index == MOUSE_BUTTON_MIDDLE:
			_arrastrando = boton.pressed
		elif boton.pressed and boton.button_index == MOUSE_BUTTON_WHEEL_UP:
			acercar(1.0, boton.position)
		elif boton.pressed and boton.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			acercar(-1.0, boton.position)
	elif movimiento and _arrastrando:
		# El suelo sigue al cursor: sin suavizado, para que no se sienta con retraso.
		var salto := punto_en_suelo(movimiento.position - movimiento.relative) \
			- punto_en_suelo(movimiento.position)
		_foco_meta = _acotar(_foco + salto)
		_foco = _foco_meta
		_colocar()
	elif evento.is_action_pressed(&"camara_girar_izquierda"):
		girar(-1)
	elif evento.is_action_pressed(&"camara_girar_derecha"):
		girar(1)
	elif evento.is_action_pressed(&"camara_inicio"):
		ir_a(_inicio)


func _notification(que: int) -> void:
	# Si la ventana pierde el foco a mitad de un arrastre, nunca llega el "soltar".
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_arrastrando = false
	elif que == NOTIFICATION_WM_MOUSE_EXIT:
		_raton_dentro = false


func _acotar(punto: Vector2) -> Vector2:
	return punto.clamp(_limites.position, _limites.end)


func _colocar() -> void:
	var lejos := size + 30.0
	far = lejos * 2.5
	basis = Basis.from_euler(Vector3(-INCLINACION, _giro, 0.0))
	position = Vector3(_foco.x, 0.0, _foco.y) + basis.z * lejos
	if _sacudida > 0.0:
		# Al cuadrado: las chicas casi no se notan y las grandes se apagan suave.
		var cuanto := SACUDIDA * _sacudida * _sacudida
		position += (basis.x * randf_range(-1.0, 1.0) + basis.y * randf_range(-1.0, 1.0)) * cuanto


## Para guardar la partida.
func estado() -> Dictionary:
	return {foco = _foco_meta, zoom = _zoom_meta, cuartos = _cuartos}


## Aparece ya colocada, sin recorrer el camino.
func restaurar(guardado: Dictionary) -> void:
	_zoom_meta = clampf(guardado.zoom, ZOOM_CERCA, ZOOM_LEJOS)
	size = _zoom_meta
	_cuartos = guardado.cuartos
	_giro = GIRO_INICIAL + _cuartos * PI / 2.0
	_foco_meta = _acotar(guardado.foco)
	_foco = _foco_meta
	_colocar()
