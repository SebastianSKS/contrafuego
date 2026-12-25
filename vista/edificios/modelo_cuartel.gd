extends ModeloEdificio
## Cuartel: barraca larga con techo de dos aguas. Ocupa 6 x 4 m.

const LONA := Color("6f7258")
const MADERA := Color("8a7354")


func _armar() -> void:
	caja(self, Vector3(5.8, 1.7, 3.8), Vector3(0.0, 0.85, 0.0), MADERA)
	caja(self, Vector3(5.86, 0.3, 3.86), Vector3(0.0, 1.35, 0.0), color_bando)
	for z: float in [-1.91, 1.91]:
		for x: float in [-2.0, 2.0]:
			caja(self, Vector3(0.9, 0.5, 0.08), Vector3(x, 0.85, z), HUECO)
		caja(self, Vector3(1.0, 1.25, 0.08), Vector3(0.0, 0.62, z), METAL)
	for lado: float in [-1.0, 1.0]:
		caja(alto, Vector3(6.1, 0.16, 2.35), Vector3(0.0, 2.2, 1.0 * lado), LONA).rotation.x = 0.48 * lado
	caja(alto, Vector3(6.14, 0.18, 0.5), Vector3(0.0, 2.74, 0.0), color_bando)
	for x: float in [-2.8, 2.8]:
		caja(alto, Vector3(0.12, 0.95, 1.6), Vector3(x, 2.1, 0.0), MADERA)
