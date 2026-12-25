extends ModeloEdificio
## Taller: nave con portones, chimenea y grúa. Ocupa 6 x 6 m.

const LAMINA := Color("7a8286")
const AVISO := Color("c9a227")


func _armar() -> void:
	caja(self, Vector3(5.8, 2.4, 5.8), Vector3(0.0, 1.2, 0.0), LAMINA)
	caja(self, Vector3(5.86, 0.3, 5.86), Vector3(0.0, 2.1, 0.0), color_bando)
	for giro in 4:
		var lado := Node3D.new()
		lado.rotation.y = giro * PI / 2.0
		add_child(lado)
		caja(lado, Vector3(3.0, 1.8, 0.08), Vector3(0.0, 0.9, 2.91), METAL)
		for y: float in [0.45, 0.9, 1.35]:
			caja(lado, Vector3(3.0, 0.05, 0.1), Vector3(0.0, y, 2.92), CONCRETO_OSCURO)
		for x: float in [-1.6, 1.6]:
			caja(lado, Vector3(0.18, 1.9, 0.12), Vector3(x, 0.95, 2.91), AVISO)
	for x: float in [-1.9, 0.0, 1.9]:
		# Techo en dientes de sierra, como una fábrica.
		caja(alto, Vector3(1.95, 0.14, 5.9), Vector3(x, 2.75, 0.0), CONCRETO_OSCURO).rotation.z = 0.35
		caja(alto, Vector3(0.1, 0.7, 5.8), Vector3(x + 0.88, 2.75, 0.0), HUECO)
	caja(alto, Vector3(0.5, 1.9, 0.5), Vector3(-2.2, 3.4, -2.2), CONCRETO)
	caja(alto, Vector3(0.56, 0.25, 0.56), Vector3(-2.2, 4.2, -2.2), color_bando)
