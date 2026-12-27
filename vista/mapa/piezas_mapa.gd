class_name PiezasMapa
extends RefCounted
## Junta copias de las piezas de Blender y las dibuja con una sola orden a la
## tarjeta gráfica por cada pieza distinta de cada cuadra.

const FIGURAS := preload("res://arte/entorno/entorno.glb")

## Metros por lado de cada cuadra.
const CUADRA := 32.0
## Lo que en todo el mapa suma pocos triángulos va en cuadras más grandes: ahí cuesta
## más pedir el dibujo que dibujar de más.
const CUADRA_LIGERA := 128.0
const TRIANGULOS_LIGEROS := 60000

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


func cuantas(pieza: String) -> int:
	return _copias[pieza].size() if _copias.has(pieza) else 0


## Los sitios de cada pieza, en el orden en que se pusieron: [sitio, tinte].
func copias_de(pieza: String) -> Array:
	return _copias[pieza]


## Las cuelga de ese nodo y empieza de cero. Cada cuadra se dibuja aparte, para que
## lo que queda fuera de la pantalla no cueste. Devuelve, de cada pieza y en el
## orden en que se pusieron, dónde quedó cada copia: [grupo, lugar en el grupo].
func volcar(padre: Node3D) -> Dictionary[String, Array]:
	var lugares: Dictionary[String, Array] = {}
	for pieza in _copias:
		var malla := Figuras.malla(FIGURAS, pieza)
		var lado := CUADRA_LIGERA if _triangulos(malla) * _copias[pieza].size() < TRIANGULOS_LIGEROS else CUADRA
		var cuadras: Dictionary[Vector2i, Array] = {}
		for copia: Array in _copias[pieza]:
			var origen: Vector3 = copia[0].origin
			var cuadra := Vector2i(floori(origen.x / lado), floori(origen.z / lado))
			if not cuadras.has(cuadra):
				cuadras[cuadra] = []
			cuadras[cuadra].append(copia)
		var grupos: Dictionary[Vector2i, MultiMesh] = {}
		for cuadra in cuadras:
			grupos[cuadra] = _colgar(padre, pieza, malla, cuadras[cuadra])
		var usadas: Dictionary[Vector2i, int] = {}
		lugares[pieza] = []
		for copia: Array in _copias[pieza]:
			var origen: Vector3 = copia[0].origin
			var cuadra := Vector2i(floori(origen.x / lado), floori(origen.z / lado))
			var lugar: int = usadas.get(cuadra, 0)
			usadas[cuadra] = lugar + 1
			lugares[pieza].append([grupos[cuadra], lugar])
	_copias.clear()
	return lugares


static func _triangulos(malla: Mesh) -> int:
	return malla.surface_get_array_index_len(0) / 3


## Deja de dibujar una copia. Se encoge ahí mismo: lejos agrandaría lo que ocupa su cuadra.
static func esconder(grupo: MultiMesh, lugar: int) -> void:
	var sitio := grupo.get_instance_transform(lugar)
	grupo.set_instance_transform(lugar, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), sitio.origin + Vector3.DOWN))


func _colgar(padre: Node3D, pieza: String, malla: Mesh, copias: Array) -> MultiMesh:
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_colors = true
	grupo.mesh = malla
	grupo.instance_count = copias.size()
	for i in copias.size():
		grupo.set_instance_transform(i, copias[i][0])
		grupo.set_instance_color(i, copias[i][1])
	var nodo := MultiMeshInstance3D.new()
	nodo.name = pieza
	nodo.set_meta(&"pieza", pieza)
	nodo.multimesh = grupo
	padre.add_child(nodo)
	return grupo
