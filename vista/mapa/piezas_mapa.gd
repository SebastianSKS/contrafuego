class_name PiezasMapa
extends RefCounted
## Junta copias de las piezas de Blender y las dibuja con una sola orden a la
## tarjeta gráfica por cada pieza distinta.

const FIGURAS := preload("res://arte/entorno/entorno.glb")

## Copias por dibujar de cada pieza: [sitio, tinte].
var _copias: Dictionary[String, Array] = {}


func poner(pieza: String, sitio: Transform3D, tinte := Color.WHITE) -> void:
	if not _copias.has(pieza):
		_copias[pieza] = []
	_copias[pieza].append([sitio, tinte])


## Cuántas copias hay de cada pieza hasta ahora.
func cuentas() -> Dictionary[String, int]:
	var resultado: Dictionary[String, int] = {}
	for pieza in _copias:
		resultado[pieza] = _copias[pieza].size()
	return resultado


## Las cuelga de ese nodo y empieza de cero. Devuelve el grupo de cada pieza.
func volcar(padre: Node3D) -> Dictionary[String, MultiMesh]:
	var grupos: Dictionary[String, MultiMesh] = {}
	for pieza in _copias:
		var grupo := MultiMesh.new()
		grupo.transform_format = MultiMesh.TRANSFORM_3D
		grupo.use_colors = true
		grupo.mesh = Figuras.malla(FIGURAS, pieza)
		grupo.instance_count = _copias[pieza].size()
		for i in _copias[pieza].size():
			grupo.set_instance_transform(i, _copias[pieza][i][0])
			grupo.set_instance_color(i, _copias[pieza][i][1])
		var nodo := MultiMeshInstance3D.new()
		nodo.name = pieza
		nodo.multimesh = grupo
		padre.add_child(nodo)
		grupos[pieza] = grupo
	_copias.clear()
	return grupos
