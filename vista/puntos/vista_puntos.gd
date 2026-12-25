class_name VistaPuntos
extends Node3D
## Los puntos de suministro: un círculo que marca su alcance y una bandera del
## color de quien los domina, que sube según avanza la captura. Se ven siempre.

const COLOR_NADIE := Color(0.82, 0.82, 0.78)
const ALTO_ASTA := 4.2
const BANDERA_ABAJO := 1.3
const BANDERA_ARRIBA := 3.7

## Uno por punto: {bandera, color (material), aro (material)}.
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
		var asta := CylinderMesh.new()
		asta.top_radius = 0.05
		asta.bottom_radius = 0.07
		asta.height = ALTO_ASTA
		asta.radial_segments = 6
		asta.material = _mate(Color("4a4d4f"))
		_pieza(base, asta, Vector3(0.0, ALTO_ASTA / 2.0, 0.0), true)
		# Cajas de suministros al pie. Son bajas y no estorban el paso.
		for i in 3:
			var caja := BoxMesh.new()
			caja.size = Vector3(0.55, 0.32, 0.4)
			caja.material = _mate(Color("7d6a45"))
			_pieza(base, caja, Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 3.0) * 0.5
				+ Vector3.UP * 0.16, true).rotation.y = i * 1.1
		var tela := BoxMesh.new()
		tela.size = Vector3(1.3, 0.8, 0.05)
		var material_tela := _mate(COLOR_NADIE)
		tela.material = material_tela
		_piezas.append({bandera = _pieza(base, tela, Vector3(0.68, BANDERA_ABAJO, 0.0), true),
			color = material_tela, aro = material_aro})


func actualizar(puntos: Array[PuntoSuministro], facciones: Array[DatosFaccion]) -> void:
	for i in puntos.size():
		var punto := puntos[i]
		var color := COLOR_NADIE
		if punto.dominio != 0.0:
			color = facciones[0 if punto.dominio > 0.0 else 1].color
		_piezas[i].bandera.position.y = lerpf(BANDERA_ABAJO, BANDERA_ARRIBA, absf(punto.dominio))
		_piezas[i].color.albedo_color = color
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


func _mate(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material
