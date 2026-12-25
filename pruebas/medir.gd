extends SceneTree
## Abre el juego, mide los FPS sin límite y guarda capturas:
##   godot --path . -s pruebas/medir.gd -- carpeta_de_capturas

const TOMAS: Array[Dictionary] = [
	{nombre = "1_seleccion", foco = Vector2(24, 107), pasos = 5, giro = 0},
	{nombre = "2_en_marcha", foco = Vector2(28, 100), pasos = 2, giro = 0},
	{nombre = "3_tras_la_casa", foco = Vector2(39, 73), pasos = 4, giro = 0},
	{nombre = "4_100_soldados", foco = Vector2(40, 90), pasos = -2, giro = 0},
	{nombre = "5_100_y_mapa_lejos", foco = Vector2(64, 64), pasos = -9, giro = 0},
]


func _initialize() -> void:
	_medir.call_deferred()


func _medir() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var carpeta := argumentos[0] if argumentos else "user://capturas"
	DirAccess.make_dir_recursive_absolute(carpeta)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var juego: Node3D = load("res://principal.tscn").instantiate()
	root.add_child(juego)
	var camara: CamaraRts = juego.get_node("Camara")
	camara.bordes_activos = false
	print("GPU: %s, ventana %s" % [RenderingServer.get_video_adapter_name(), root.size])
	for toma in TOMAS:
		camara.preparar(Rect2(0, 0, juego.mapa.ancho, juego.mapa.alto), toma.foco)
		camara.acercar(-100.0, root.size / 2.0)
		camara.acercar(100.0, root.size / 2.0)
		camara.acercar(toma.pasos - 7.5, root.size / 2.0)
		camara.ir_a(toma.foco)
		camara.girar(toma.giro)
		_preparar_toma(juego, toma.nombre)
		await create_timer(1.5).timeout
		var cuadros: PackedFloat64Array = []
		var fin := Time.get_ticks_msec() + 3000
		var antes := Time.get_ticks_usec()
		while Time.get_ticks_msec() < fin:
			await process_frame
			var ahora := Time.get_ticks_usec()
			cuadros.append((ahora - antes) / 1000.0)
			antes = ahora
		root.get_texture().get_image().save_png(carpeta.path_join(toma.nombre + ".png"))
		cuadros.sort()
		print("%-13s FPS medio %4d   1%% peor %4d" % [toma.nombre,
			cuadros.size() / 3.0, 1000.0 / cuadros[int(cuadros.size() * 0.99)]])
	quit()


func _preparar_toma(juego: Node3D, nombre: String) -> void:
	var sim: Simulacion = juego.simulacion
	match nombre:
		"1_seleccion":
			juego.seleccion.elegir([1, 2, 3, 5, 7])
		"2_en_marcha":
			for punto: Vector2 in [Vector2(42, 100), Vector2(30, 86), Vector2(24, 96)]:
				sim.ordenar(Orden.mover(0, juego.seleccion.ids(), punto, true))
		"3_tras_la_casa":
			for i in 6:
				sim.crear_unidad(juego.unidades_iniciales[i + 2], 0, Vector2(36.5 + i * 1.5, 70.5))
		"4_100_soldados":
			juego.seleccion.elegir([])
			while sim.unidades.size() < 100:
				sim.crear_unidad(juego.unidades_iniciales[sim.unidades.size() % 8], 0, Vector2(38, 92))
			var azar := RandomNumberGenerator.new()
			azar.seed = 3
			for unidad in sim.unidades:
				for vuelta in 6:
					sim.ordenar(Orden.mover(0, [unidad.id],
						Vector2(azar.randf_range(8, 60), azar.randf_range(76, 120)), true))
			juego.seleccion.elegir(range(1, 101))
