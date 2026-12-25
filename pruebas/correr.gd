extends SceneTree
## Corre todas las pruebas sin abrir ventana:
##   godot --headless --path . -s pruebas/correr.gd
## Termina con código 1 si alguna falla.


func _initialize() -> void:
	_correr.call_deferred()


func _correr() -> void:
	var vigia := Vigia.new()
	OS.add_logger(vigia)
	var total := 0
	var fallidas := 0
	for archivo in DirAccess.get_files_at("res://pruebas"):
		if not (archivo.begins_with("prueba_") and archivo.ends_with(".gd")):
			continue
		var guion: GDScript = load("res://pruebas/" + archivo)
		if guion == null or not guion.can_instantiate():
			print("FALLA  %s no compila" % archivo)
			fallidas += 1
			continue
		for metodo in guion.get_script_method_list():
			var nombre: String = metodo.name
			if not nombre.begins_with("prueba_"):
				continue
			var caso: Caso = guion.new()
			caso.arbol = self
			vigia.errores.clear()
			await caso.call(nombre)
			total += 1
			var problemas := caso.fallos + vigia.errores
			if caso.comprobaciones == 0:
				problemas.append("no comprobó nada")
			if problemas.is_empty():
				print("  ok   ", nombre)
			else:
				fallidas += 1
				print("FALLA  %s\n         %s" % [nombre, "\n         ".join(problemas)])
	print("\n%d pruebas, %d fallidas" % [total, fallidas])
	quit(1 if fallidas > 0 or total == 0 else 0)
