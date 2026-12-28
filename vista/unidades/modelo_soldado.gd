class_name ModeloSoldado
extends ModeloUnidad
## Soldado con esqueleto. Malla y animaciones salen de herramientas/blender/soldado.py.

## Terminó de caer y ya no se va a mover.
signal quedo_quieto

## Metros por segundo a los que se grabó la carrera: 1.9 m de zancada en 0.8 s.
const VELOCIDAD_GRABADA := 1.9 / 0.8
const VELOCIDAD_AGAZAPADO := 1.45 / 0.6
const VELOCIDAD_A_RASTRAS := 0.9 / 0.7
const VELOCIDAD_DE_PRESO := 1.3 / 0.6
## Segundos que tarda en pasar de una postura a otra.
const MEZCLA := 0.18
## Lo mismo para echarse al suelo o levantarse, y para pasar a un gesto.
const MEZCLA_AL_SUELO := 0.32
const MEZCLA_DE_GESTO := 0.08
const RETROCESO := 0.05
const COLOR_CAIDO := Color(0.66, 0.66, 0.66)
## Lo que sube y lo que tarda en caer a quien avienta una explosión, por cada metro que lo mueve.
const SUBE := 0.42
const EN_EL_AIRE := 0.3
const CARRERAS: Array[StringName] = [&"correr", &"avanzar", &"agazapado"]
const EN_CICLO: Array[StringName] = [&"quieto", &"apuntar", &"agachado", &"correr", &"avanzar", &"agazapado", &"pecho_tierra",
	&"herido", &"herido_de_lado", &"atender", &"pilotar", &"trabajar", &"arrastrar", &"rendido", &"preso"]
## Del tobillo a la punta y al talón de la bota.
const PUNTA := Vector3(0, 0, -0.2)
const TALON := Vector3(0, 0, 0.08)
const CAIDAS: Array[StringName] = [&"caer_adelante", &"caer_atras", &"caer_de_rodillas", &"caer_de_lado"]
## Lo que tarda en aflojarse quien muere ya tirado.
const SE_AFLOJA := 0.7
## Segundos que tarda en ponerse de pie quien estaba herido.
const LEVANTARSE := 0.8
## Quien se tira al suelo se queda ahí al menos esto, para no andar subiendo y bajando.
const TIRADO := 1.6
## Segundos en que la granada sale de la mano.
const SUELTA := 0.36
## Tras estos tiros cambia el cargador, en cuanto lleva un momento sin a quién tirarle.
const CARGADOR := 12
const ANTES_DE_RECARGAR := 0.5
## El preso ya no trae arma. Se encoge en vez de solo enterrarla: lo tapado se dibuja en silueta.
const SIN_ARMA := Vector3.ONE * 0.001

static var _material_caido: StandardMaterial3D
## Por malla y manera de caer, la figura ya sin esqueleto.
static var _quietas: Dictionary[Array, ArrayMesh] = {}

var _cuerpo: Node3D
var _malla: MeshInstance3D
var _color := Color.WHITE
var _esqueleto: Skeleton3D
var _animador: AnimationPlayer
var _boca := -1
var _arma := -1
var _torso := -1
var _cabeza := -1
var _caida := &""
## De cada pie: su hueso, y dónde le quedan la punta y el talón.
var _pies: Array[Array] = []
## Cuánto falta para que termine de echarse al suelo o de levantarse.
var _acostandose := 0.0
var _agachado := false
var _con_blanco := false
var _tendido := false
var _atiende := false
var _pilota := false
var _arrastra := false
var _rendido := false
var _trabaja := false
var _tirado := 0.0
var _apurado := false
var _brinco := 0.0
## Lo que hace una sola vez, como lanzar o recargar, y cuánto le falta.
var _gesto := &""
var _falta_gesto := 0.0
var _tiros := 0
var _espera_recarga := 0.0
var _empuje := 0.0


func pintar(color_bando: Color) -> void:
	if _cuerpo == null:
		_preparar()
	_malla.mesh = Figuras.malla(figura, _malla.name, color_bando)
	_color = color_bando
	_malla.material_override = Figuras.material_de_unidad(_color)


func _preparar() -> void:
	_cuerpo = figura.instantiate()
	add_child(_cuerpo)
	_malla = _cuerpo.find_child("figura", true, false)
	_esqueleto = _cuerpo.find_child("Skeleton3D", true, false)
	_animador = _cuerpo.find_child("AnimationPlayer", true, false)
	_boca = _esqueleto.find_bone("boca")
	_arma = _esqueleto.find_bone("arma")
	_torso = _esqueleto.find_bone("torso")
	_cabeza = _esqueleto.find_bone("cabeza")
	for nombre: String in ["pie_d", "pie_i"]:
		var hueso := _esqueleto.find_bone(nombre)
		var reposo := _esqueleto.get_bone_global_rest(hueso)
		var suela := Vector3(reposo.origin.x, 0.0, reposo.origin.z)
		_pies.append([hueso, reposo.affine_inverse() * (suela + PUNTA), reposo.affine_inverse() * (suela + TALON)])
	# Avanza a mano desde animar(): así respeta la pausa y no gasta si no se ve.
	_animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for nombre in EN_CICLO:
		# Atender y pilotar solo los sabe quien los necesita.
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
	var corre := velocidad > 0.1 and _brinco == 0.0
	var postura := &"quieto"
	var grabada := VELOCIDAD_GRABADA
	_tirado = 0.0 if corre else maxf(_tirado - delta, 0.0)
	_revisar_gesto(corre, delta)
	if _rendido:
		postura = &"preso" if corre else &"rendido"
		grabada = VELOCIDAD_DE_PRESO
	elif _arrastra:
		postura = &"arrastrar"
		grabada = VELOCIDAD_A_RASTRAS
	elif _brinco > 0.0:
		postura = &"brincar"
	elif corre:
		postura = &"avanzar" if _con_blanco else (&"agazapado" if _apurado else &"correr")
		if postura == &"agazapado":
			grabada = VELOCIDAD_AGAZAPADO
	elif _gesto != &"":
		postura = _gesto
	elif _atiende:
		postura = &"atender"
	elif _pilota:
		postura = &"pilotar"
	elif _trabaja:
		postura = &"trabajar"
	elif _tirado > 0.0:
		postura = &"pecho_tierra"
	elif _agachado:
		postura = &"agachado"
	elif _con_blanco:
		postura = &"apuntar"
	var anterior := StringName(_animador.current_animation)
	if anterior != postura:
		var paso := _animador.current_animation_position
		var mezcla := MEZCLA
		if postura == &"pecho_tierra" or anterior == &"pecho_tierra":
			mezcla = MEZCLA_AL_SUELO
			_acostandose = MEZCLA_AL_SUELO
		elif postura == _gesto or postura == &"brincar":
			mezcla = MEZCLA_DE_GESTO
		_animador.play(postura, mezcla)
		if corre and anterior in CARRERAS:
			# Levanta el arma sin perder el paso.
			_animador.seek(paso)
	_animador.speed_scale = velocidad / grabada if corre else 1.0
	if postura == &"brincar":
		_animador.speed_scale = _animador.current_animation_length / _brinco
	_animador.advance(delta)
	_esqueleto.set_bone_pose_scale(_arma, SIN_ARMA if postura == &"preso" else Vector3.ONE)
	_empuje = move_toward(_empuje, 0.0, delta * 9.0)
	_cuerpo.position.z = RETROCESO * _empuje
	if _acostandose > 0.0:
		_acostandose -= delta
		_cuerpo.position.y = -_pie_mas_bajo() if _acostandose > 0.0 else 0.0


## Entre de pie y tirado, los pies cruzarían el suelo. Dice cuánto, en negativo.
func _pie_mas_bajo() -> float:
	var altura := 0.0
	for pie in _pies:
		var lugar := _esqueleto.get_bone_global_pose(pie[0])
		altura = minf(altura, minf((lugar * (pie[1] as Vector3)).y, (lugar * (pie[2] as Vector3)).y))
	return altura


## Lleva la cuenta de lo que hace una sola vez y decide cuándo recarga.
func _revisar_gesto(corre: bool, delta: float) -> void:
	_falta_gesto -= delta
	if _gesto != &"" and (_falta_gesto <= 0.0 or corre or (_con_blanco and _gesto == &"recargar" and not tiro_a_tiro)):
		_gesto = &""
		mira_a = Vector2.INF
	if _tiros == 0 or corre or _gesto != &"" or not _animador.has_animation(&"recargar"):
		_espera_recarga = 0.0
	elif tiro_a_tiro or (_tiros >= CARGADOR and not _con_blanco):
		_espera_recarga += delta
		if _espera_recarga > ANTES_DE_RECARGAR and _tirado == 0.0:
			_tiros = 0
			_hacer(&"recargar")


func _hacer(gesto: StringName) -> void:
	_gesto = gesto
	_falta_gesto = _animador.get_animation(gesto).length


func lanzar(hacia: Vector2) -> float:
	if _tendido or _brinco > 0.0 or StringName(_animador.current_animation) in CARRERAS:
		return 0.0
	_hacer(&"lanzar")
	mira_a = hacia
	return SUELTA


func tirarse(en_el_suelo: bool) -> void:
	if en_el_suelo:
		_tirado = TIRADO


func apurar(le_tiran: bool) -> void:
	_apurado = le_tiran


func brincar(dura: float) -> void:
	_brinco = dura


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
	var material := Figuras.material_de_asomado() if de_frente else Figuras.material_de_unidad(_color)
	if _malla.material_override != material:
		_malla.material_override = material


func tender(herido: bool) -> void:
	if herido == _tendido:
		return
	_tendido = herido
	_animador.speed_scale = 1.0
	if herido:
		# Unos quedan boca arriba y otros de lado.
		_caida = [&"caer_atras", &"caer_de_lado"].pick_random()
		_animador.play(_caida, 0.08)
		_animador.queue(&"herido" if _caida == &"caer_atras" else &"herido_de_lado")
	else:
		_animador.clear_queue()
		_animador.play(&"quieto", LEVANTARSE)


func disparar() -> void:
	_empuje = 1.0
	_tiros += 1


func postura() -> StringName:
	return _animador.current_animation


## Con "empuje", los metros que lo avienta una explosión: cae hacia allá, de espaldas o de cara.
func caer(empuje := Vector2.ZERO) -> void:
	# Un caído no se ve a través de las casas: esa silueta es solo para los vivos.
	if _material_caido == null:
		_material_caido = Figuras.nuevo_material(COLOR_CAIDO)
	_malla.material_override = _material_caido
	_animador.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_animador.speed_scale = 1.0
	if _tendido:
		# Ya estaba en el suelo: solo se le aflojan los brazos.
		_animador.play(_caida, SE_AFLOJA)
		_animador.seek(_animador.get_animation(_caida).length)
		_avisar_en(SE_AFLOJA)
		return
	_caida = (CAIDAS if empuje == Vector2.ZERO else CAIDAS.slice(0, 2) as Array[StringName]).pick_random()
	_animador.play(_caida, 0.08)
	var dura := _animador.get_animation(_caida).length
	if empuje == Vector2.ZERO:
		_avisar_en(dura)
		return
	_avisar_en(maxf(dura, EN_EL_AIRE + 0.12 * empuje.length()))
	rotation.y = atan2(empuje.x, empuje.y) + (PI if _caida == &"caer_adelante" else 0.0)
	var desde := position
	var hasta := Vector3(desde.x + empuje.x, 0.0, desde.z + empuje.y)
	var alto := empuje.length() * SUBE
	create_tween().tween_method(func(parte: float) -> void:
		position = desde.lerp(hasta, parte) + Vector3.UP * alto * 4.0 * parte * (1.0 - parte), 0.0, 1.0, EN_EL_AIRE + 0.12 * empuje.length())


func _avisar_en(segundos: float) -> void:
	var espera := create_tween()
	espera.tween_interval(segundos + 0.1)
	espera.tween_callback(quedo_quieto.emit)


## Su figura tal como cayó, sin esqueleto. La comparten todos los que cayeron igual.
func quieta() -> ArrayMesh:
	var clave := [_malla.mesh, _caida]
	if not _quietas.has(clave):
		_quietas[clave] = _malla.bake_mesh_from_current_skeleton_pose()
	return _quietas[clave]


func lugar_de_la_malla() -> Transform3D:
	return _malla.global_transform


## Dónde le queda el pecho.
func pecho() -> Vector3:
	return _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_torso).origin.lerp(_esqueleto.get_bone_global_pose(_cabeza).origin, 0.4)


func boca_del_arma() -> Vector3:
	return _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_boca).origin
