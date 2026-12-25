class_name VistaEdificios
extends Node3D
## Dibuja los edificios de la simulación. Se ven siempre, aunque los cubra la
## niebla: los dos bandos conocen el mapa y dónde está la base rival.

var _modelos: Dictionary[int, ModeloEdificio] = {}


func dibujar(edificio: Edificio, color: Color) -> void:
	var modelo: ModeloEdificio = edificio.datos.modelo.instantiate()
	modelo.pintar(color)
	modelo.position = Vector3(edificio.centro().x, 0.0, edificio.centro().y)
	add_child(modelo)
	_modelos[edificio.id] = modelo


func derrumbar(id: int) -> void:
	_modelos[id].derrumbar()
