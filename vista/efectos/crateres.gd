class_name Crateres
extends MultiMeshInstance3D
## Marcas que dejan las explosiones en el suelo. Se quedan toda la partida; al
## llenarse, la más vieja deja su lugar. Son adorno: no estorban ni dan cobertura.

const MAXIMO := 256
const ALTURA := 0.03

var _puestos := 0


func _init() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = preload("res://arte/texturas/crater.png")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 1.0
	# Debajo de los anillos de selección y del humo.
	material.render_priority = -5
	var plano := PlaneMesh.new()
	plano.size = Vector2(2, 2)
	plano.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = plano
	multimesh.instance_count = MAXIMO
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3(-500, -5, -500), Vector3(1500, 50, 1500))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func marcar(mapa: MapaSim, lugar: Vector2, radio: float) -> void:
	var celda := Vector2i(lugar.floor())
	if not mapa.contiene(celda) or mapa.tipo(celda) in [MapaSim.Celda.AGUA, MapaSim.Celda.PUENTE, MapaSim.Celda.VADO, MapaSim.Celda.HIELO]:
		return
	# Cada uno un poco más arriba que el anterior, para que no parpadeen al encimarse.
	var alto := ALTURA + (_puestos % MAXIMO) * 0.00005
	multimesh.set_instance_transform(_puestos % MAXIMO, Transform3D(
		Basis(Vector3.UP, _puestos * 2.4).scaled(Vector3(radio, 1.0, radio)), Vector3(lugar.x, alto, lugar.y)))
	_puestos += 1
	multimesh.visible_instance_count = mini(_puestos, MAXIMO)


func cuantos() -> int:
	return multimesh.visible_instance_count
