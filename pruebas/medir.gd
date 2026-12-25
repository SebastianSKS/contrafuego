extends SceneTree
## Abre el juego, mide los FPS sin límite y guarda capturas:
##   godot --path . -s pruebas/medir.gd -- carpeta_de_capturas

const TOMAS: Array[Dictionary] = [
	{nombre = "1_base", foco = Vector2(22, 106), pasos = 0, giro = 0},
	{nombre = "2_puente", foco = Vector2(64, 64), pasos = 4, giro = 0},
	{nombre = "3_mapa_lejos", foco = Vector2(64, 64), pasos = -9, giro = 0},
	{nombre = "4_girado", foco = Vector2(50, 78), pasos = 5, giro = 1},
	{nombre = "5_esquina", foco = Vector2(0, 128), pasos = 0, giro = 0},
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
