extends Node3D
## Propuesta de estilo para el soldado definitivo. Todavía no se usa en el juego.
## Cada pieza es una serie de anillos de ocho lados unidos entre sí, con color plano.

const UNIFORME := Color("77785a")
const UNIFORME_OSCURO := Color("5f6049")
const CHALECO := Color("454a3c")
const CORREA := Color("33372e")
const PIEL := Color("cf9f7b")
const METAL := Color("26292d")
const POLIMERO := Color("3a3d3b")
const BOTA := Color("35302a")
const LENTE := Color("1c2a33")

@export var color_bando := Color(0.12, 0.62, 0.66)

var _forma := SurfaceTool.new()


func _ready() -> void:
	_forma.begin(Mesh.PRIMITIVE_TRIANGLES)
	_piernas()
	_torso()
	_mochila()
	_cabeza()
	_brazos()
	_fusil()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.9
	_forma.generate_normals()
	var malla := _forma.commit()
	malla.surface_set_material(0, material)
	var nodo := MeshInstance3D.new()
	nodo.mesh = malla
	add_child(nodo)


func triangulos() -> int:
	var malla: ArrayMesh = (get_child(0) as MeshInstance3D).mesh
	return malla.surface_get_array_len(0) / 3


func _piernas() -> void:
	for lado: float in [-1.0, 1.0]:
		var paso := -0.09 * lado
		var cadera := Vector3(0.11 * lado, 0.9, 0.0)
		var rodilla := Vector3(0.15 * lado, 0.5, paso - 0.05)
		var tobillo := Vector3(0.17 * lado, 0.14, paso + 0.03)
		_miembro(cadera, rodilla, 0.125, 0.09, UNIFORME_OSCURO)
		_miembro(rodilla, tobillo, 0.09, 0.075, UNIFORME_OSCURO)
		_caja(Vector3(0.14, 0.15, 0.07), rodilla + Vector3(0.0, 0.0, -0.075), CORREA)
		# Caña y pie de la bota.
		_anillos([[0.08, 0.085, 0.09], [0.24, 0.085, 0.09]], tobillo * Vector3(1, 0, 1), BOTA)
		_anillos([[0.0, 0.085, 0.16], [0.07, 0.085, 0.16], [0.13, 0.07, 0.1]],
			Vector3(tobillo.x, 0.0, tobillo.z - 0.06), BOTA)
	# Funda en el muslo derecho.
	_caja(Vector3(0.07, 0.2, 0.12), Vector3(0.25, 0.72, -0.05), CORREA)


func _torso() -> void:
	_anillos([[0.82, 0.17, 0.12], [0.95, 0.19, 0.13], [1.2, 0.21, 0.14], [1.38, 0.24, 0.14],
		[1.46, 0.15, 0.1]], Vector3.ZERO, UNIFORME)
	_anillos([[0.9, 0.205, 0.145], [0.96, 0.205, 0.145]], Vector3.ZERO, CORREA)
	_anillos([[1.0, 0.215, 0.165], [1.12, 0.225, 0.175], [1.34, 0.225, 0.175], [1.41, 0.17, 0.13]],
		Vector3.ZERO, CHALECO)
	for x: float in [-0.13, 0.0, 0.13]:
		_caja(Vector3(0.105, 0.17, 0.07), Vector3(x, 1.1, -0.195), CORREA)
		_caja(Vector3(0.105, 0.045, 0.08), Vector3(x, 1.175, -0.197), CHALECO)
	# Radio en el pecho, con su antena.
	_caja(Vector3(0.075, 0.14, 0.05), Vector3(-0.13, 1.3, -0.18), POLIMERO)
	_miembro(Vector3(-0.155, 1.36, -0.17), Vector3(-0.17, 1.6, -0.14), 0.009, 0.006, METAL)


func _mochila() -> void:
	_anillos([[1.0, 0.15, 0.09], [1.06, 0.17, 0.11], [1.36, 0.16, 0.1], [1.43, 0.12, 0.06]],
		Vector3(0.0, 0.0, 0.25), UNIFORME_OSCURO)
	_caja(Vector3(0.22, 0.15, 0.07), Vector3(0.0, 1.13, 0.37), CHALECO)
	_miembro(Vector3(-0.19, 1.46, 0.24), Vector3(0.19, 1.46, 0.24), 0.055, 0.055, UNIFORME)
	for x: float in [-0.09, 0.09]:
		_caja(Vector3(0.03, 0.14, 0.13), Vector3(x, 1.45, 0.24), CORREA)


func _cabeza() -> void:
	_anillos([[1.42, 0.075, 0.075], [1.54, 0.075, 0.075]], Vector3.ZERO, PIEL)
	_anillos([[1.49, 0.075, 0.08], [1.55, 0.12, 0.13], [1.7, 0.145, 0.15]],
		Vector3(0.0, 0.0, -0.02), PIEL)
	_caja(Vector3(0.05, 0.05, 0.05), Vector3(0.0, 1.61, -0.17), PIEL)
	# Lentes: una sola banda oscura que se lee desde lejos.
	_caja(Vector3(0.25, 0.07, 0.06), Vector3(0.0, 1.665, -0.15), LENTE)
	for lado: float in [-1.0, 1.0]:
		_caja(Vector3(0.05, 0.11, 0.09), Vector3(0.155 * lado, 1.63, 0.0), POLIMERO)
		_miembro(Vector3(0.14 * lado, 1.6, -0.04), Vector3(0.05 * lado, 1.51, -0.1), 0.012, 0.012, CORREA)
	# El casco lleva el color del bando: es lo que más se ve desde arriba.
	_anillos([[1.67, 0.185, 0.2], [1.72, 0.195, 0.21], [1.81, 0.175, 0.19], [1.88, 0.115, 0.125],
		[1.905, 0.04, 0.05]], Vector3(0.0, 0.0, 0.005), color_bando)
	_anillos([[1.665, 0.19, 0.205], [1.69, 0.2, 0.215]], Vector3(0.0, 0.0, 0.005), color_bando.darkened(0.35))
	_caja(Vector3(0.09, 0.06, 0.05), Vector3(0.0, 1.76, -0.2), POLIMERO)


func _brazos() -> void:
	# Derecho en el gatillo, izquierdo bajo el cañón.
	var hombros: Array[Vector3] = [Vector3(0.26, 1.36, 0.0), Vector3(-0.26, 1.36, -0.02)]
	var codos: Array[Vector3] = [Vector3(0.36, 1.1, 0.02), Vector3(-0.27, 1.12, -0.22)]
	var manos: Array[Vector3] = [Vector3(0.13, 1.17, -0.22), Vector3(0.05, 1.21, -0.52)]
	for i in 2:
		_miembro(hombros[i], codos[i], 0.085, 0.068, UNIFORME)
		_miembro(codos[i], manos[i], 0.068, 0.05, UNIFORME)
		_caja(Vector3(0.085, 0.095, 0.1), manos[i], CORREA)
		_anillos([[1.27, 0.09, 0.1], [1.36, 0.105, 0.115], [1.44, 0.06, 0.075]],
			Vector3(hombros[i].x * 1.06, 0.0, hombros[i].z), color_bando)


func _fusil() -> void:
	var x := 0.1
	_caja(Vector3(0.05, 0.12, 0.2), Vector3(x, 1.24, -0.05), POLIMERO)
	_caja(Vector3(0.045, 0.05, 0.12), Vector3(x, 1.27, -0.19), METAL)
	_caja(Vector3(0.06, 0.11, 0.26), Vector3(x, 1.26, -0.33), METAL)
	_caja(Vector3(0.045, 0.11, 0.05), Vector3(x, 1.17, -0.25), POLIMERO)
	_caja(Vector3(0.04, 0.19, 0.075), Vector3(x, 1.13, -0.37), METAL)
	_caja(Vector3(0.065, 0.085, 0.28), Vector3(x, 1.265, -0.59), POLIMERO)
	_miembro(Vector3(x, 1.27, -0.7), Vector3(x, 1.27, -0.93), 0.017, 0.017, METAL)
	_miembro(Vector3(x, 1.27, -0.91), Vector3(x, 1.27, -1.0), 0.028, 0.028, METAL)
	_caja(Vector3(0.045, 0.06, 0.12), Vector3(x, 1.35, -0.32), POLIMERO)


## Une anillos horizontales. Cada uno es [altura, medio ancho, medio fondo].
func _anillos(niveles: Array, lugar: Vector3, color: Color) -> void:
	var anillos: Array[PackedVector3Array] = []
	for nivel: Array in niveles:
		anillos.append(_octagono(lugar + Vector3(0.0, nivel[0], 0.0),
			Vector3(nivel[1], 0.0, 0.0), Vector3(0.0, 0.0, nivel[2])))
	_unir(anillos, color)


## Prisma que se adelgaza de un punto a otro: brazos, piernas y cañones.
func _miembro(desde: Vector3, hasta: Vector3, radio_desde: float, radio_hasta: float, color: Color) -> void:
	var eje := (hasta - desde).normalized()
	var lado := eje.cross(Vector3.RIGHT if absf(eje.x) < 0.8 else Vector3.UP).normalized()
	var otro := lado.cross(eje)
	_unir([_octagono(desde, lado * radio_desde, otro * radio_desde),
		_octagono(hasta, lado * radio_hasta, otro * radio_hasta)], color)


func _octagono(centro: Vector3, ancho: Vector3, fondo: Vector3) -> PackedVector3Array:
	var puntos: PackedVector3Array = []
	# Esquinas recortadas: se ve robusto, no redondo.
	for p: Vector2 in [Vector2(1, 0.5), Vector2(0.6, 1), Vector2(-0.6, 1), Vector2(-1, 0.5),
			Vector2(-1, -0.5), Vector2(-0.6, -1), Vector2(0.6, -1), Vector2(1, -0.5)]:
		puntos.append(centro + ancho * p.x + fondo * p.y)
	return puntos


func _unir(anillos: Array[PackedVector3Array], color: Color) -> void:
	var centro := Vector3.ZERO
	for anillo in anillos:
		for punto in anillo:
			centro += punto / (anillos.size() * 8.0)
	for n in anillos.size() - 1:
		for i in 8:
			var j := (i + 1) % 8
			_cara([anillos[n][i], anillos[n][j], anillos[n + 1][j], anillos[n + 1][i]], centro, color)
	for tapa: PackedVector3Array in [anillos[0], anillos[-1]]:
		_cara(tapa, centro, color)


func _caja(tamano: Vector3, centro: Vector3, color: Color) -> void:
	var m := tamano / 2.0
	for eje in 3:
		for signo: float in [-1.0, 1.0]:
			var cara: PackedVector3Array = []
			for esquina: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var punto := Vector3.ZERO
				punto[eje] = signo * m[eje]
				punto[(eje + 1) % 3] = esquina.x * m[(eje + 1) % 3]
				punto[(eje + 2) % 3] = esquina.y * m[(eje + 2) % 3]
				cara.append(centro + punto)
			_cara(cara, centro, color)


## Una cara plana y convexa que mira hacia afuera de "centro".
func _cara(puntos: PackedVector3Array, centro: Vector3, color: Color) -> void:
	for i in range(1, puntos.size() - 1):
		var a := puntos[0]
		var b := puntos[i]
		var c := puntos[i + 1]
		# Godot dibuja las caras cuyos vértices van en el sentido del reloj.
		if (c - a).cross(b - a).dot((a + b + c) / 3.0 - centro) < 0.0:
			var otro := b
			b = c
			c = otro
		for punto: Vector3 in [a, b, c]:
			_forma.set_smooth_group(-1)
			_forma.set_color(color)
			_forma.add_vertex(punto)
