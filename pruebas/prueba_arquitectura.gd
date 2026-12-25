extends Caso
## La simulación no puede depender de gráficos, entrada, reloj ni azar global.

## Lo que va tras un punto se permite: "_azar.randf()" usa un generador con semilla.
const PROHIBIDO := "(?<!\\.)\\b(Node|Node2D|Node3D|Input|Time|OS|Engine|DisplayServer|RenderingServer|PhysicsServer3D|" \
	+ "Camera3D|SceneTree|get_tree|get_node|randf|randi|randf_range|randi_range|randomize|shuffle|pick_random|" \
	+ "CamaraRts|VistaMapa|Acciones)\\b"


func prueba_sim_es_independiente() -> void:
	var patron := RegEx.create_from_string(PROHIBIDO)
	verificar(patron.search("var x := randf()") != null, "detecta el azar global")
	verificar(patron.search("_azar.randf()") == null, "permite el azar con semilla")
	var revisados := _revisar("res://sim", patron)
	verificar(revisados > 0, "se revisó al menos un archivo")


func _revisar(carpeta: String, patron: RegEx) -> int:
	var revisados := 0
	for archivo in DirAccess.get_files_at(carpeta):
		if not archivo.ends_with(".gd"):
			continue
		revisados += 1
		var lineas := FileAccess.get_file_as_string(carpeta.path_join(archivo)).split("\n")
		for i in lineas.size():
			var hallado := patron.search(lineas[i].get_slice("#", 0))
			if hallado:
				verificar(false, "%s:%d usa %s" % [archivo, i + 1, hallado.get_string()])
	for sub in DirAccess.get_directories_at(carpeta):
		revisados += _revisar(carpeta.path_join(sub), patron)
	return revisados
