class_name VistaPuntos
extends Node3D
## Los puntos de suministro: un círculo que marca su alcance y una bandera del
## color de quien los domina, que sube según avanza la captura. Se ven siempre.

const COLOR_NADIE := Color(0.82, 0.82, 0.78)
const FIGURAS := preload("res://arte/entorno/entorno.glb")
const BANDERA_ABAJO := 1.3
const BANDERA_ARRIBA := 3.7

## Uno por punto: {bandera, tela (material), aro (material)}.
var _piezas: Array[Dictionary] = []


func preparar(puntos: Array[PuntoSuministro]) -> void:
	for punto in puntos:
		var base := Node3D.new()
		base.position = Vector3(punto.lugar.x, 0.0, punto.lugar.y)
		add_child(base)
		var aro := TorusMesh.new()
		aro.outer_radius = PuntoSuministro.RADIO
		aro.inner_radius = PuntoSuministro.RADIO - 0.22
		aro.rings = 48
		aro.ring_segments = 4
		var material_aro := StandardMaterial3D.new()
		material_aro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material_aro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		aro.material = material_aro
		_pieza(base, aro, Vector3(0.0, 0.05, 0.0), false).scale.y = 0.1
		_pieza(base, Figuras.malla(FIGURAS, "punto_base"), Vector3.ZERO, true)
		var material_tela := ShaderMaterial.new()
		material_tela.shader = ModeloEdificio.TELA
		var bandera := _pieza(base, Figuras.malla(FIGURAS, "punto_bandera"), Vector3(0.05, BANDERA_ABAJO, 0.0), true)
		bandera.material_override = material_tela
		_piezas.append({bandera = bandera, tela = material_tela, aro = material_aro})


func actualizar(puntos: Array[PuntoSuministro], facciones: Array[DatosFaccion]) -> void:
	for i in puntos.size():
		var punto := puntos[i]
		var color := COLOR_NADIE
		if punto.dominio != 0.0:
			color = facciones[0 if punto.dominio > 0.0 else 1].color
		_piezas[i].bandera.position.y = lerpf(BANDERA_ABAJO, BANDERA_ARRIBA, absf(punto.dominio))
		_piezas[i].tela.set_shader_parameter(&"tinte", color)
		_piezas[i].aro.albedo_color = Color(COLOR_NADIE if punto.bando == PuntoSuministro.NADIE
			else facciones[punto.bando].color, 0.85)


func _pieza(padre: Node3D, malla: Mesh, lugar: Vector3, con_sombra: bool) -> MeshInstance3D:
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	nodo.position = lugar
	if not con_sombra:
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(nodo)
	return nodo
