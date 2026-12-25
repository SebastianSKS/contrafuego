extends ModeloEdificio
## Puesto de Mando: búnker de dos niveles con antena y bandera. Ocupa 5 x 5 m.


func _armar() -> void:
	caja(self, Vector3(4.9, 1.7, 4.9), Vector3(0.0, 0.85, 0.0), CONCRETO)
	caja(self, Vector3(4.96, 0.35, 4.96), Vector3(0.0, 1.45, 0.0), color_bando)
	caja(self, Vector3(5.0, 0.2, 5.0), Vector3(0.0, 1.75, 0.0), CONCRETO_OSCURO)
	for giro in 4:
		# Una puerta por fachada: se ve igual desde cualquier ángulo de cámara.
		var lado := Node3D.new()
		lado.rotation.y = giro * PI / 2.0
		add_child(lado)
		caja(lado, Vector3(1.0, 1.2, 0.1), Vector3(0.0, 0.6, 2.45), METAL)
		for x: float in [-1.6, 1.6]:
			caja(lado, Vector3(0.9, 0.22, 0.1), Vector3(x, 0.95, 2.45), HUECO)
	caja(alto, Vector3(2.8, 1.3, 2.8), Vector3(-0.5, 2.5, -0.5), CONCRETO)
	caja(alto, Vector3(2.86, 0.4, 2.86), Vector3(-0.5, 2.55, -0.5), HUECO)
	caja(alto, Vector3(3.0, 0.22, 3.0), Vector3(-0.5, 3.25, -0.5), color_bando)
	caja(alto, Vector3(0.08, 2.6, 0.08), Vector3(-1.4, 4.6, -1.4), METAL)
	caja(alto, Vector3(0.7, 0.05, 0.05), Vector3(-1.4, 5.3, -1.4), METAL)
	caja(alto, Vector3(0.07, 2.4, 0.07), Vector3(1.7, 3.0, 1.7), METAL)
	caja(alto, Vector3(1.1, 0.65, 0.05), Vector3(1.15, 3.85, 1.7), color_bando)
