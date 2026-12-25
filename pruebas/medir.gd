extends SceneTree
## Abre el juego, mide los FPS sin límite y guarda capturas:
##   godot --path . -s pruebas/medir.gd -- carpeta_de_capturas

const TOMAS: Array[Dictionary] = [
	{nombre = "1_seleccion", foco = Vector2(24, 107), pasos = 5, giro = 0},
	{nombre = "2_en_marcha", foco = Vector2(28, 100), pasos = 2, giro = 0},
	{nombre = "3_tras_la_casa", foco = Vector2(39, 73), pasos = 4, giro = 0},
	{nombre = "4_100_al_puente", foco = Vector2(58, 72), pasos = 0, giro = 0},
	{nombre = "5_100_llegando", foco = Vector2(84, 54), pasos = 1, giro = 0},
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
	_cronometrar_ticks(juego)
	quit()


## Costo de la simulación sola, con 100 soldados yendo y viniendo por el puente.
func _cronometrar_ticks(juego: Node3D) -> void:
	var sim: Simulacion = juego.simulacion
	var ids: PackedInt32Array = range(1, 101)
	var tiempos: PackedFloat64Array = []
	for i in 600:
		if i % 200 == 0:
			sim.ordenar(Orden.mover(0, ids, Vector2(52, 78) if i % 400 == 0 else Vector2(84, 54)))
		var antes := Time.get_ticks_usec()
		sim.avanzar()
		tiempos.append((Time.get_ticks_usec() - antes) / 1000.0)
	tiempos.sort()
	print("Tick con %d soldados: mediana %.1f ms, 1%% peor %.1f ms, máximo %.1f ms"
		% [sim.unidades.size(), tiempos[300], tiempos[594], tiempos[-1]])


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
		"4_100_al_puente":
			while sim.unidades.size() < 100:
				sim.crear_unidad(juego.unidades_iniciales[sim.unidades.size() % 8], 0, Vector2(52, 78))
			juego.seleccion.elegir(range(9, 101))
			sim.ordenar(Orden.mover(0, juego.seleccion.ids(), Vector2(84, 54)))
		"5_100_llegando":
			juego.seleccion.elegir([])
