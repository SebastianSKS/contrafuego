class_name ModeloVehiculo
extends ModeloUnidad
## Vehículo de ruedas o de orugas. El casco sigue el camino y se mece sobre sus resortes:
## levanta la trompa al arrancar, la clava al frenar y se ladea en las curvas. La torreta, si
## la tiene, apunta por su cuenta, y la carga, si la lleva, se ve cuando va lleno. Las piezas
## salen de herramientas/blender/(uno por vehículo; los del Interior, en vehiculos_interior.py).

## Segundos que tarda el metal en dejar de brillar tras estallar.
const SE_ENFRIA := 16.0
const RAPIDEZ_TORRETA := 6.0
const RETROCESO := 0.07
## Altura sobre la que se mece el casco.
const ALTURA_EJE := 0.45
## Radianes que se inclina por cada m/s² al arrancar o frenar, y de lado en una curva.
const CABECEO := 0.011
const LADEO := 0.0065
const INCLINACION_MAXIMA := 0.075
## Rapidez y freno de los resortes: con menos freno se mecen más veces.
const RESORTE := 9.0
const AMORTIGUADOR := 0.38
## Lo que brinca el casco al ir a toda velocidad.
const BRINCO := 0.014
## Uno de cada tantos con torreta la pierde de un estallido por dentro: lo que sube y lo que tarda.
const VUELA_CADA := 2
const SUBE_LA_TORRETA := 4.5
const VUELO := 1.25
## Lo más que doblan las ruedas de adelante.
const DOBLA_MAXIMO := 0.6

@export var radio_rueda := 0.44
## Metros del centro a cada rueda, hacia los lados.
@export var via := 1.0
## Lo mismo para el primer par, si es distinto. Con 0, una sola rueda al centro.
@export var via_adelante := -1.0
## Dónde va cada par de ruedas, de adelante hacia atrás.
@export var ejes: PackedFloat32Array
## Cuántos pares de ruedas doblan, contando desde adelante. Con 0, es de orugas.
@export var doblan := 1
## Dónde va sentado cada uno de los que lleva encima, y hacia dónde mira. Vacío: atrás de la torreta.
@export var asientos: PackedVector3Array
@export var miran: PackedFloat32Array
## Qué tan blandos son sus resortes.
@export var blandura := 1.0

## Lo que se mece: todo menos las ruedas.
var _cuerpo: Node3D
var _casco: MeshInstance3D
## Sin silueta: ver asomar().
var _asomado := false
var _color := Color.WHITE
var _torreta: MeshInstance3D
var _boca: Node3D
var _carga: MeshInstance3D
static var _quemado: ShaderMaterial
var _ruedas: Array[MeshInstance3D] = []
var _lugar_torreta := Vector3.ZERO
var _rodado := 0.0
var _empuje := 0.0
## Su velocidad sin saltos: la diferencia con la de verdad es cuánto arranca o frena.
var _suave := 0.0
var _giro_antes := INF
var _dobla := 0.0
## x cabecea, y se ladea: cuánto está inclinado y qué tan rápido se inclina.
var _inclinado := Vector2.ZERO
var _se_inclina := Vector2.ZERO


func pintar(color_bando: Color) -> void:
	if _casco == null:
		_preparar()
	_casco.mesh = Figuras.malla(figura, "casco", color_bando)
	if _torreta:
		_torreta.mesh = Figuras.malla(figura, "torreta", color_bando)
	if _carga:
		_carga.mesh = Figuras.malla(figura, "carga", color_bando)
	for rueda in _ruedas:
		rueda.mesh = Figuras.malla(figura, "rueda", color_bando)
	_color = color_bando
	_cubrir(Figuras.material_de_vehiculo(_color))


func _preparar() -> void:
	var piezas := figura.instantiate()
	add_child(piezas)
	_casco = piezas.find_child("casco", true, false)
	_torreta = piezas.find_child("torreta", true, false)
	_boca = piezas.find_child("boca", true, false)
	_carga = piezas.find_child("carga", true, false)
	_cuerpo = Node3D.new()
	piezas.add_child(_cuerpo)
	_cuerpo.position.y = ALTURA_EJE
	for pieza: MeshInstance3D in [_casco, _torreta, _carga]:
		if pieza and pieza.get_parent() == piezas:
			var lugar := pieza.position
			pieza.owner = null
			piezas.remove_child(pieza)
			_cuerpo.add_child(pieza)
			pieza.position = lugar - _cuerpo.position
	if _torreta:
		_lugar_torreta = _torreta.position
	cargar(false)
	var modelo: MeshInstance3D = piezas.find_child("rueda", true, false)
	for i in ejes.size() * 2:
		var rueda: MeshInstance3D = modelo if i == 0 else modelo.duplicate()
		if i > 0:
			modelo.get_parent().add_child(rueda)
		var lejos := via_adelante if i < 2 and via_adelante >= 0.0 else via
		rueda.position = Vector3(-lejos if i % 2 else lejos, radio_rueda, ejes[i / 2])
		_ruedas.append(rueda)


func asomar(de_frente: bool) -> void:
	if de_frente != _asomado:
		_asomado = de_frente
		_cubrir(Figuras.material_de_vehiculo_asomado() if de_frente else Figuras.material_de_vehiculo(_color))


func _cubrir(material: Material) -> void:
	for pieza: MeshInstance3D in [_casco, _torreta, _carga] + _ruedas:
		if pieza:
			pieza.material_override = material


## Con velocidad menor que 0 va en reversa.
func animar(velocidad: float, delta: float) -> void:
	var gira := 0.0 if _giro_antes == INF or delta <= 0.0 else angle_difference(_giro_antes, rotation.y) / delta
	_giro_antes = rotation.y
	_rodado = fmod(_rodado + velocidad * delta / radio_rueda, TAU)
	if absf(velocidad) > 0.3 and doblan:
		_dobla = lerpf(_dobla, clampf(atan(gira * (ejes[-1] - ejes[0]) / velocidad), -DOBLA_MAXIMO, DOBLA_MAXIMO),
			1.0 - exp(-10.0 * delta))
	for i in _ruedas.size():
		# Las del segundo par doblan menos que las primeras.
		_ruedas[i].rotation = Vector3(-_rodado, _dobla / (1.0 + 0.7 * (i / 2)) if i / 2 < doblan else 0.0, 0.0)
	_mecer(velocidad, gira, delta)
	if _torreta == null:
		return
	_empuje = move_toward(_empuje, 0.0, delta * 8.0)
	_torreta.position = _lugar_torreta + _torreta.basis.z * RETROCESO * _empuje


## El casco sobre sus resortes. Nada de esto existe en la simulación.
func _mecer(velocidad: float, gira: float, delta: float) -> void:
	# En un tirón largo los resortes darían un salto.
	var paso := minf(delta, 0.033)
	var arranca := (velocidad - _suave) * 8.0
	_suave = lerpf(_suave, velocidad, 1.0 - exp(-8.0 * delta))
	var meta := (Vector2(arranca * CABECEO, -velocidad * gira * LADEO) * blandura).clampf(
		-INCLINACION_MAXIMA, INCLINACION_MAXIMA)
	_se_inclina += ((meta - _inclinado) * RESORTE * RESORTE - _se_inclina * 2.0 * AMORTIGUADOR * RESORTE) * paso
	_inclinado += _se_inclina * paso
	_cuerpo.rotation = Vector3(_inclinado.x, 0.0, _inclinado.y)
	_cuerpo.position.y = ALTURA_EJE + sin(_rodado * 1.7) * BRINCO * blandura * minf(absf(velocidad) / 5.0, 1.0)


func apuntar(giro: float, delta: float) -> void:
	if _torreta:
		_torreta.rotation.y = lerp_angle(_torreta.rotation.y, giro - rotation.y,
		1.0 - exp(-RAPIDEZ_TORRETA * delta))


func disparar() -> void:
	_empuje = 1.0


func cargar(lleno: bool) -> void:
	if _carga:
		_carga.visible = lleno


## Queda quemado donde estaba, vencido hacia un lado. La torreta se le ladea o sale volando y
## cae junto al casco: siempre igual para el mismo lugar, que es lo que se guarda en la partida.
func caer(_empuje := Vector2.ZERO) -> void:
	if _quemado == null:
		_quemado = ShaderMaterial.new()
		_quemado.shader = preload("res://vista/unidades/quemado.gdshader")
		_quemado.set_shader_parameter(&"desgaste", preload("res://arte/texturas/desgaste.png"))
	_cubrir(_quemado)
	cargar(false)
	var suerte := absi(hash(Vector2i((Vector2(position.x, position.z) * 4.0).round())))
	var hacia := 1.0 if suerte % 2 else -1.0
	var caida := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	caida.tween_property(self, ^"position:y", -0.22, 0.5)
	caida.tween_property(_cuerpo, ^"rotation:z", 0.09 * hacia, 0.5)
	if _torreta == null:
		return
	if suerte / 2 % VUELA_CADA or doblan:
		caida.tween_property(_torreta, ^"rotation:z", 0.35 * hacia, 0.5)
		caida.tween_property(_torreta, ^"position", _lugar_torreta + Vector3(0.35 * hacia, -0.12, 0.2), 0.5)
		return
	# Cae de lado, con el cañón apuntando a donde sea.
	var desde := _torreta.position
	var hasta := Vector3(hacia * (2.3 + suerte / 4 % 10 * 0.08), 0.35 - _cuerpo.position.y + 0.22, (suerte / 40 % 10 - 5) * 0.28)
	var giro := _torreta.rotation
	var gira := Vector3(PI * 0.93, giro.y + 1.0 + suerte / 400 % 5, hacia * 0.3)
	caida.tween_method(func(parte: float) -> void:
		_torreta.position = desde.lerp(hasta, parte) + Vector3.UP * SUBE_LA_TORRETA * 4.0 * parte * (1.0 - parte)
		_torreta.rotation = giro.lerp(gira, minf(parte * 1.08, 1.0)), 0.0, 1.0, VUELO).set_trans(Tween.TRANS_LINEAR)


## Recién quemado: el metal queda al rojo y se va enfriando.
func brillar() -> void:
	for pieza: MeshInstance3D in [_casco, _torreta] + _ruedas:
		if pieza:
			create_tween().tween_method(func(cuanto: float) -> void: pieza.set_instance_shader_parameter(&"al_rojo", cuanto), 1.0, 0.0, SE_ENFRIA)


func boca_del_arma() -> Vector3:
	return _boca.global_position if _boca else super()
