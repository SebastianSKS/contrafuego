extends ModeloUnidad
## Soldado con esqueleto. Malla y animaciones salen de herramientas/blender/soldado.py.

## Metros por segundo a los que se grabó la carrera: 1.9 m de zancada en 0.8 s.
const VELOCIDAD_GRABADA := 1.9 / 0.8
const VELOCIDAD_A_RASTRAS := 0.9 / 0.7
const VELOCIDAD_DE_PRESO := 1.3 / 0.6
## Segundos que tarda en pasar de una postura a otra.
const MEZCLA := 0.18
const RETROCESO := 0.05
const COLOR_CAIDO := Color(0.66, 0.66, 0.66)
const CARRERAS: Array[StringName] = [&"correr", &"avanzar"]
const EN_CICLO: Array[StringName] = [&"quieto", &"apuntar", &"agachado", &"correr", &"avanzar",
	&"herido", &"atender", &"pilotar", &"trabajar", &"arrastrar", &"rendido", &"preso"]
## Segundos que tarda en ponerse de pie quien estaba herido.
const LEVANTARSE := 0.8
## El preso ya no trae arma. Se encoge en vez de solo enterrarla: lo tapado se dibuja en silueta.
const SIN_ARMA := Vector3.ONE * 0.001

static var _material_caido: StandardMaterial3D

var _cuerpo: Node3D
var _malla: MeshInstance3D
var _esqueleto: Skeleton3D
var _animador: AnimationPlayer
var _boca := -1
var _arma := -1
var _agachado := false
var _con_blanco := false
var _tendido := false
var _atiende := false
var _pilota := false
var _arrastra := false
var _rendido := false
var _trabaja := false
var _empuje := 0.0


func pintar(color_bando: Color) -> void:
	if _cuerpo == null:
		_preparar()
	_malla.mesh = Figuras.malla(figura, _malla.name, color_bando)
	_malla.material_override = Figuras.material_de_unidad()


func _preparar() -> void:
	_cuerpo = figura.instantiate()
	add_child(_cuerpo)
	_malla = _cuerpo.find_child("figura", true, false)
	_esqueleto = _cuerpo.find_child("Skeleton3D", true, false)
	_animador = _cuerpo.find_child("AnimationPlayer", true, false)
	_boca = _esqueleto.find_bone("boca")
	_arma = _esqueleto.find_bone("arma")
	# Avanza a mano desde animar(): así respeta la pausa y no gasta si no se ve.
	_animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for nombre in EN_CICLO:
		# Atender, pilotar y trabajar solo los sabe quien los necesita.
		if _animador.has_animation(nombre):
			_animador.get_animation(nombre).loop_mode = Animation.LOOP_LINEAR
	_animador.play(&"quieto")
	# Cada quien respira a su tiempo.
	_animador.seek(fmod(get_instance_id() * 0.37, 4.0), true)


func animar(velocidad: float, delta: float) -> void:
	if not visible:
		return
	if _tendido:
		_animador.advance(delta)
		return
	var corre := velocidad > 0.1
	var postura := &"quieto"
	var grabada := VELOCIDAD_GRABADA
	if _rendido:
		postura = &"preso" if corre else &"rendido"
		grabada = VELOCIDAD_DE_PRESO
	elif _arrastra:
		postura = &"arrastrar"
		grabada = VELOCIDAD_A_RASTRAS
	elif corre:
		postura = &"avanzar" if _con_blanco else &"correr"
	elif _atiende:
		postura = &"atender"
	elif _pilota:
		postura = &"pilotar"
	elif _trabaja:
		postura = &"trabajar"
	elif _agachado:
		postura = &"agachado"
	elif _con_blanco:
		postura = &"apuntar"
	var anterior := StringName(_animador.current_animation)
	if anterior != postura:
		var paso := _animador.current_animation_position
		_animador.play(postura, MEZCLA)
		if corre and anterior in CARRERAS:
			# Levanta el arma sin perder el paso.
			_animador.seek(paso)
	_animador.speed_scale = velocidad / grabada if corre else 1.0
	_animador.advance(delta)
	_esqueleto.set_bone_pose_scale(_arma, SIN_ARMA if postura == &"preso" else Vector3.ONE)
	_empuje = move_toward(_empuje, 0.0, delta * 9.0)
	_cuerpo.position.z = RETROCESO * _empuje


func agachar(agachado: bool) -> void:
	_agachado = agachado


func encarar(con_blanco: bool) -> void:
	_con_blanco = con_blanco


func atender(atiende: bool) -> void:
	_atiende = atiende


func arrastrar(arrastra: bool) -> void:
	_arrastra = arrastra


func rendir(se_rindio: bool) -> void:
	_rendido = se_rindio


func pilotar(pilotando: bool) -> void:
	_pilota = pilotando


func trabajar(trabaja: bool) -> void:
	_trabaja = trabaja


func asomar(de_frente: bool) -> void:
	var material := Figuras.material_de_asomado() if de_frente else Figuras.material_de_unidad()
	if _malla.material_override != material:
		_malla.material_override = material


func tender(herido: bool) -> void:
	if herido == _tendido:
		return
	_tendido = herido
	_animador.speed_scale = 1.0
	if herido:
		_animador.play(&"caer_atras", 0.08)
		_animador.queue(&"herido")
	else:
		_animador.clear_queue()
		_animador.play(&"quieto", LEVANTARSE)


func disparar() -> void:
	_empuje = 1.0


func postura() -> StringName:
	return _animador.current_animation


func caer() -> void:
	# Un caído no se ve a través de las casas: esa silueta es solo para los vivos.
	if _material_caido == null:
		_material_caido = Figuras.nuevo_material(COLOR_CAIDO)
	_malla.material_override = _material_caido
	if _tendido:
		# Ya estaba en el suelo.
		_animador.pause()
		return
	_animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_animador.speed_scale = 1.0
	_animador.play(&"caer_adelante" if get_instance_id() % 2 else &"caer_atras", 0.08)


func boca_del_arma() -> Vector3:
	return _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_boca).origin
