class_name ModeloUnidad
extends Node3D
## Lo que toda unidad visible debe saber hacer. Mira hacia -Z.


func pintar(_color_bando: Color) -> void:
	pass


## Velocidad en metros por segundo; 0 es quieto.
func animar(_velocidad: float, _delta: float) -> void:
	pass


## Si se agacha para cubrirse. Lo aplica poco a poco animar().
func agachar(_agachado: bool) -> void:
	pass


## Murió: cae al suelo y ya no se actualiza más.
func caer() -> void:
	pass


## De dónde salen sus disparos, en coordenadas del mundo.
func boca_del_arma() -> Vector3:
	return global_position + Vector3.UP * 1.2
