extends SceneTree
## Abre el juego, mide los FPS sin límite y guarda capturas:
##   godot --path . -s pruebas/medir.gd -- carpeta_de_capturas [toma] [ciudad]
## Con el nombre de una toma, o parte de él, hace solo esa. Varias, con comas.
## "ticks" mide solo el costo de la simulación. La ciudad es el nombre de su
## archivo, como puerto_coral. Sin ella, y para casi todas las tomas, Paso de Varn.

const TOMAS: Array[Dictionary] = [
	{nombre = "1_seleccion", foco = Vector2(24, 107), pasos = 5, giro = 0},
	{nombre = "2_en_marcha", foco = Vector2(28, 100), pasos = 2, giro = 0},
	{nombre = "3_tras_la_casa", foco = Vector2(39, 73), pasos = 4, giro = 0},
	{nombre = "4_100_al_puente", foco = Vector2(58, 72), pasos = 0, giro = 0},
	{nombre = "5_niebla", foco = Vector2(62, 76), pasos = -5, giro = 0},
	{nombre = "6_cobertura", foco = Vector2(63, 58), pasos = 6, giro = 0},
	{nombre = "7_se_cubren_solos", foco = Vector2(63, 56), pasos = 6, giro = 0},
	{nombre = "8_captura", foco = Vector2(39, 90), pasos = 4, giro = 0},
	{nombre = "9_construir", foco = Vector2(24, 101), pasos = 1, giro = 0},
	{nombre = "10_reclutar", foco = Vector2(24, 103), pasos = 3, giro = 0},
	{nombre = "11_combate_50v50", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "12_blindado", foco = Vector2(28, 98), pasos = 6, giro = 0},
	{nombre = "13_50v50_con_blindados", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "16_casa_danada", foco = Vector2(41, 77), pasos = 5, giro = 0},
	{nombre = "17_escombro", foco = Vector2(41, 77), pasos = 5, giro = 0},
	{nombre = "18_pueblo_en_ruinas", foco = Vector2(64, 60), pasos = -3, giro = 0},
	{nombre = "19_explosiones", foco = Vector2(66, 66), pasos = 4, giro = 0},
	{nombre = "20_heridos", foco = Vector2(27, 97), pasos = 7, giro = 0},
	{nombre = "21_50v50_con_medicos", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "22_veteranos", foco = Vector2(27, 97), pasos = 7, giro = 0},
	{nombre = "23_ficha", foco = Vector2(27, 97), pasos = 7, giro = 0},
	{nombre = "24_tirador", foco = Vector2(29, 97), pasos = 5, giro = 0},
	{nombre = "25_dron_vigila", foco = Vector2(44, 84), pasos = 2, giro = 0},
	{nombre = "26_dron_ataca", foco = Vector2(27, 97), pasos = 6, giro = 0},
	{nombre = "27_50v50_con_drones", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "28_camion_carga", foco = Vector2(38, 91), pasos = 5, giro = 0},
	{nombre = "29_emboscada", foco = Vector2(33, 95), pasos = 4, giro = 0},
	{nombre = "30_50v50_con_ligeros", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "31_defensa", foco = Vector2(30, 95), pasos = 5, giro = 0},
	{nombre = "32_fortificar", foco = Vector2(28, 97), pasos = 6, giro = 0},
	{nombre = "33_50v50_con_defensas", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "34_tanque", foco = Vector2(28, 98), pasos = 5, giro = 0},
	{nombre = "35_bombardeo", foco = Vector2(34, 92), pasos = 3, giro = 0},
	{nombre = "36_elegir_donde", foco = Vector2(29, 90), pasos = -1, giro = 0},
	{nombre = "37_50v50_con_artilleria", foco = Vector2(68, 64), pasos = 2, giro = 0},
	{nombre = "38_cuartel", foco = Vector2(24, 103), pasos = 3, giro = 0},
	{nombre = "39_bandos", foco = Vector2(28.5, 98.5), pasos = 6, giro = 0},
	{nombre = "40_puerto", foco = Vector2(64, 64), pasos = -8, giro = 0, ciudad = "puerto_coral"},
	{nombre = "41_muelle", foco = Vector2(44, 28), pasos = 0, giro = 0, ciudad = "puerto_coral"},
	{nombre = "42_bodegas", foco = Vector2(42, 72), pasos = 0, giro = 0, ciudad = "puerto_coral"},
	{nombre = "14_base_atacada", foco = Vector2(19, 105), pasos = 3, giro = 0},
	{nombre = "15_victoria", foco = Vector2(113, 21), pasos = 2, giro = 0},
]


const BLINDADO := "res://datos/unidades/blindado.tres"

var _duros: Dictionary[DatosUnidad, DatosUnidad] = {}


func _initialize() -> void:
	_medir.call_deferred()


func _medir() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var carpeta := argumentos[0] if argumentos else "user://capturas"
	DirAccess.make_dir_recursive_absolute(carpeta)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var juego: Node3D = load("res://principal.tscn").instantiate()
	# Ocho por bando y de los tres tipos, para que las tomas sean variadas.
	var ocho: Array[DatosUnidad] = []
	for tipo: String in ["fusilero", "fusilero", "fusilero", "fusilero", "ametrallador",
			"ametrallador", "antiblindaje", "antiblindaje"]:
		ocho.append(load("res://datos/unidades/%s.tres" % tipo))
	juego.unidades_iniciales = ocho
	var ciudad := argumentos[2] if argumentos.size() > 2 else "paso_de_varn"
	juego.datos_mapa = GeneradorMapas.crear(int(ciudad)) if ciudad.is_valid_int() \
		else load("res://datos/mapas/%s.tres" % ciudad)
	root.add_child(juego)
	Ritmo.valor = 1.0
	# Los modelos se crean al dibujar el primer cuadro.
	await process_frame
	await process_frame
	var camara: CamaraRts = juego.get_node("Camara")
	camara.bordes_activos = false
	# Las tomas ponen y quitan ejércitos: ni el comandante ni un final deben estorbar.
	juego.comandante = null
	for edificio: Edificio in juego.simulacion.edificios:
		edificio.datos = edificio.datos.duplicate()
		edificio.datos.es_nucleo = false
	print("GPU: %s, ventana %s" % [RenderingServer.get_video_adapter_name(), root.size])
	var solo := argumentos[1] if argumentos.size() > 1 else ""
	for toma in TOMAS:
		if solo and not Array(solo.split(",")).any(func(parte: String) -> bool: return parte in toma.nombre):
			continue
		if toma.get("ciudad", ciudad) != ciudad:
			continue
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
		var siguiente := Time.get_ticks_msec()
		while Time.get_ticks_msec() < fin:
			await process_frame
			# Explosiones seguidas, para medir y ver el humo.
			if toma.nombre == "19_explosiones" and Time.get_ticks_msec() >= siguiente:
				siguiente += 700
				var efectos: VistaCombate = juego.get_node("VistaCombate")
				efectos._estallido(juego.simulacion.mapa, Vector2(59, 67), 1.0)
				efectos._estallido(juego.simulacion.mapa, Vector2(73, 70), 1.0)
				if siguiente > fin - 1200 and siguiente <= fin - 500:
					efectos.explotar(Vector2(68, 70), juego.simulacion.mapa)
			var ahora := Time.get_ticks_usec()
			cuadros.append((ahora - antes) / 1000.0)
			antes = ahora
		root.get_texture().get_image().save_png(carpeta.path_join(toma.nombre + ".png"))
		cuadros.sort()
		print("%-13s FPS medio %4d   1%% peor %4d" % [toma.nombre,
			cuadros.size() / 3.0, 1000.0 / cuadros[int(cuadros.size() * 0.99)]])
	if not solo or "ticks" in solo:
		_cronometrar_ticks(juego)
	quit()


## Costo de la simulación sola, sin dibujar.
func _cronometrar_ticks(juego: Node3D) -> void:
	for caso: Array in [[false, false, "en marcha"], [true, false, "en combate"],
			[true, false, "en combate, 12 de ellos médicos y con heridos"],
			[true, false, "en combate, 12 tiradores y 14 operadores con su dron en el aire"],
			[true, true, "en combate, 14 de ellos blindados"],
			[true, false, "en combate, 20 de ellos camionetas y camiones"],
			[true, false, "en combate, 12 ingenieros y 60 defensas"],
			[true, false, "en combate, 8 tanques, 12 morteros y 6 obuses"],
			[true, false, "en combate, con el pueblo en ruinas"]]:
		var mapa := MapaSim.desde_datos(juego.datos_mapa)
		if "ruinas" in caso[2]:
			for zona in mapa.casas:
				mapa.derrumbar(zona)
		var combate: bool = caso[0]
		var con_blindados: bool = caso[1]
		var sim := Simulacion.new(mapa)
		var bandos: Array[PackedInt32Array] = [[], []]
		for i in 100:
			var bando := i % 2 if combate else 0
			var datos: DatosUnidad = juego.unidades_iniciales[i / 2 % 8]
			if con_blindados and i / 2 % 8 == 0:
				datos = load(BLINDADO)
			if "médicos" in caso[2] and i / 2 % 8 == 0:
				datos = load("res://datos/unidades/medico.tres")
			if "dron" in caso[2] and i / 2 % 4 == 0:
				datos = load("res://datos/unidades/%s.tres" % ("tirador" if i / 2 % 8 else "operador_dron"))
			if "camionetas" in caso[2] and i / 2 % 5 == 0:
				datos = load("res://datos/unidades/%s.tres" % ("camioneta" if i / 2 % 2 else "camion"))
			if "ingenieros" in caso[2] and i / 2 % 8 == 0:
				datos = load("res://datos/unidades/ingeniero.tres")
			if "tanques" in caso[2] and i / 2 % 4 == 0:
				datos = load("res://datos/unidades/%s.tres" % ["tanque", "morterista", "obus", "morterista"][i / 8 % 4])
			# Con heridos: que caigan durante la medición.
			datos = _de(bando, datos).duplicate()
			datos.vida *= 2.0 if "médicos" in caso[2] else 20.0
			bandos[bando].append(sim.crear_unidad(datos, bando,
				Vector2(52, 78) if bando == 0 else Vector2(80, 56)).id)
		if "defensas" in caso[2]:
			_fortificar_campo(sim)
		var tiempos: PackedFloat64Array = []
		var en_vuelo := 0
		for i in 600:
			if i % 200 == 0:
				var ida := i % 400 == 0
				sim.ordenar(Orden.avanzar(0, bandos[0], Vector2(80, 56) if ida else Vector2(52, 78)))
				sim.ordenar(Orden.avanzar(1, bandos[1], Vector2(52, 78) if ida else Vector2(80, 56)))
			if "dron" in caso[2] and i % 20 == 0:
				# Cada quien vuela el suyo en cuanto lo tiene listo.
				for unidad in sim.unidades:
					if unidad.dron == 0 and Vuelo.disponible(sim, unidad):
						sim.ordenar(Orden.dron(unidad.bando, [unidad.id], Vector2(60 + unidad.id % 13, 60 + unidad.id % 11)))
			var antes := Time.get_ticks_usec()
			sim.avanzar()
			en_vuelo = maxi(en_vuelo, sim.drones.size())
			tiempos.append((Time.get_ticks_usec() - antes) / 1000.0)
		tiempos.sort()
		print("Tick con 100 unidades %s: mediana %.1f ms, 1%% peor %.1f ms, máximo %.1f ms"
			% [caso[2], tiempos[300], tiempos[594], tiempos[-1]])
		if en_vuelo:
			print("  con hasta %d drones a la vez" % en_vuelo)


## Treinta defensas por bando repartidas donde se pelea.
func _fortificar_campo(sim: Simulacion) -> void:
	var azar := RandomNumberGenerator.new()
	azar.seed = 5
	var puestas := [0, 0]
	for intento in 4000:
		var bando := intento % 2
		if puestas[bando] < Ingenieria.MAXIMO:
			var lugar := Vector2(azar.randf_range(50, 68), azar.randf_range(66, 82)) if bando == 0 \
				else Vector2(azar.randf_range(68, 86), azar.randf_range(50, 66))
			puestas[bando] += int(_poner(sim, puestas[bando] % 4, bando, lugar, azar.randf() < 0.5) != null)


## Una defensa ya terminada, o null si no cabe.
func _poner(sim: Simulacion, cual: int, bando: int, lugar: Vector2, vertical: bool) -> Defensa:
	var datos: DatosDefensa = load("res://datos/unidades/ingeniero.tres").defensas[cual]
	var zona := Ingenieria.zona_de(datos, vertical, lugar)
	sim.economia.suministros[bando] = 900
	if sim.ingenieria.impedimento(sim, datos, bando, zona) != Simulacion.Impedimento.NINGUNO:
		return null
	var defensa := sim.ingenieria.empezar(sim, datos, bando, zona)
	sim.ingenieria.terminar(sim, defensa)
	return defensa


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
			juego.seleccion.elegir(_poblar(juego, 0, 100, Vector2(52, 78)))
			sim.ordenar(Orden.mover(0, juego.seleccion.ids(), Vector2(80, 56)))
		"5_niebla":
			_limpiar(juego)
			juego.seleccion.elegir(_poblar(juego, 0, 8, Vector2(56, 76)))
		"6_cobertura":
			_limpiar(juego)
			var defensores := PackedInt32Array()
			for x in 4:
				defensores.append_array(_poblar(juego, 0, 1, Vector2(62.5 + x, 54.5)))
			_poblar(juego, 1, 5, Vector2(61, 64))
			juego.seleccion.elegir(defensores)
			# Como si el cursor estuviera sobre el muro.
			juego.get_node("Interfaz/Control")._raton = juego.get_node("Camara") \
				.unproject_position(Vector3(63.5, 0.0, 54.5))
		"7_se_cubren_solos":
			_limpiar(juego)
			var sueltos := PackedInt32Array()
			for x in 4:
				sueltos.append_array(_poblar(juego, 0, 1, Vector2(61.5 + x, 52.5)))
			_poblar(juego, 1, 4, Vector2(62, 66))
			juego.seleccion.elegir(sueltos)
			juego.get_node("Interfaz/Decisiones").visible = true
		"8_captura":
			_limpiar(juego)
			juego.get_node("Interfaz/Decisiones").visible = false
			sim.economia.puntos[0].dominio = -0.9
			sim.economia.puntos[0].bando = 1
			juego.seleccion.elegir(_poblar(juego, 0, 3, Vector2(41, 90)))
		"9_construir":
			_limpiar(juego)
			_poblar(juego, 0, 4, Vector2(22, 110))
			sim.economia.suministros[0] = 900
			sim.ordenar(Orden.construir(0, 0, Vector2i(19, 101)))
			sim.avanzar()
			juego._atender_eventos()
			sim.edificios[-1].avance = 0.999
			sim.edificios[-1].vida = sim.edificios[-1].datos.vida
			sim.ordenar(Orden.construir(0, 1, Vector2i(29, 104)))
			sim.avanzar()
			juego._atender_eventos()
			sim.edificios[-1].avance = 0.5
			sim.edificios[-1].vida = sim.edificios[-1].datos.vida * 0.55
			for esquina: Vector2i in [Vector2i(22, 114), Vector2i(20, 114), Vector2i(25, 113), Vector2i(27, 112)]:
				if sim.crear_edificio(load("res://datos/edificios/hospital_litoral.tres"), 0, esquina):
					break
			juego.get_node("Interfaz/Control").colocar(0)
			juego.get_node("Interfaz/Control")._raton = juego.get_node("Camara") \
				.unproject_position(Vector3(28.0, 0.0, 97.0))
		"10_reclutar":
			_limpiar(juego)
			juego.get_node("Interfaz/Control").dejar_de_colocar()
			sim.economia.suministros[0] = 480
			var cuartel := sim.edificios.filter(func(e: Edificio) -> bool:
				return e.vida > 0.0 and e.bando == 0 and e.datos.recluta.size() > 1)
			var de: Edificio = cuartel[0] if cuartel else sim.crear_edificio(
				load("res://datos/edificios/cuartel.tres"), 0, Vector2i(19, 101))
			_poblar(juego, 0, 5, Vector2(24, 109))
			juego.seleccion.elegir_edificio(de.id)
			for cual: int in [9, 8, 11]:
				sim.ordenar(Orden.reclutar(0, de.id, cual))
			sim.ordenar(Orden.reunir(0, de.id, Vector2(26, 109)))
		"11_combate_50v50":
			_limpiar(juego)
			var propios := _poblar(juego, 0, 50, Vector2(58, 74))
			var enemigos := _poblar(juego, 1, 50, Vector2(80, 56))
			juego.seleccion.elegir([])
			sim.ordenar(Orden.avanzar(0, propios, Vector2(80, 56)))
			sim.ordenar(Orden.avanzar(1, enemigos, Vector2(58, 74)))
		"12_blindado":
			_limpiar(juego)
			var grupo := _poblar(juego, 0, 6, Vector2(26, 102))
			var tanque := sim.crear_unidad(_duro(load(BLINDADO)), 0, Vector2(27, 99))
			grupo.append(tanque.id)
			tanque.vida *= 0.7
			_poblar(juego, 1, 4, Vector2(36, 86))
			juego.seleccion.elegir([tanque.id])
			sim.ordenar(Orden.avanzar(0, grupo, Vector2(30, 97)))
		"13_50v50_con_blindados":
			_limpiar(juego)
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 44, lugar)
				for i in 6:
					ids.append(sim.crear_unidad(_duro(load(BLINDADO)), bando, lugar).id)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"19_explosiones":
			_limpiar(juego)
			juego.seleccion.elegir([])
			_poblar(juego, 0, 7, Vector2(61, 70))
			_poblar(juego, 1, 7, Vector2(71, 61))
			var mapa: MapaSim = sim.mapa
			var efectos: VistaCombate = juego.get_node("VistaCombate")
			for lugar: Vector2 in [Vector2(65, 66.5), Vector2(67.5, 67), Vector2(70, 65.5), Vector2(58, 66), Vector2(73, 70),
					Vector2(63, 73), Vector2(75, 64)]:
				efectos._crateres.marcar(mapa, lugar, 1.1)
		"20_heridos":
			_limpiar(juego)
			var medico: DatosUnidad = load("res://datos/unidades/medico.tres")
			for lugar: Vector2 in [Vector2(27, 99), Vector2(24.5, 95)]:
				sim.crear_unidad(medico, 0, lugar + Vector2(-1.2, 0.3))
				_herido(sim, juego.unidades_iniciales[0], 0, lugar)
			_herido(sim, juego.unidades_iniciales[4], 0, Vector2(31.5, 99)).muere_en = sim.tick + 340
			_herido(sim, juego.unidades_iniciales[6], 0, Vector2(22, 98.5)).muere_en = sim.tick + 560
			# Alguien los cubre mientras tanto.
			for x in 3:
				_poblar(juego, 0, 1, Vector2(28 + x * 2, 94))
			juego.seleccion.elegir([])
			sim.avanzar()
			for caido in sim.heridos:
				if sim.unidades.any(func(u: Unidad) -> bool: return u.datos.sana and u.posicion.distance_to(caido.posicion) < 3.0):
					# Para que en la foto sigan atendiéndolo.
					caido.atencion = -40
		"22_veteranos":
			_limpiar(juego)
			var grupo := PackedInt32Array()
			for i in 8:
				var unidad := sim.crear_unidad(juego.unidades_iniciales[i], 0, Vector2(23.5 + i % 4 * 2.2, 95.5 + i / 4 * 2.5))
				Escalafon.premiar(sim, unidad, [0.0, 18.0, 45.0, 90.0][i % 4])
				unidad.ascendio_en = -1000
				grupo.append(unidad.id)
			sim.eventos.clear()
			juego.seleccion.elegir(grupo)
		"23_ficha":
			_limpiar(juego)
			var cabo := sim.crear_unidad(juego.unidades_iniciales[0], 0, Vector2(27, 97))
			cabo.derribados = 3
			Escalafon.premiar(sim, cabo, 32.0)
			juego._atender_eventos()
			juego.seleccion.elegir([cabo.id])
		"21_50v50_con_medicos":
			_limpiar(juego)
			var medico: DatosUnidad = _duro(load("res://datos/unidades/medico.tres"))
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 38, lugar)
				for i in 4:
					ids.append(sim.crear_unidad(medico, bando, lugar).id)
				for i in 8:
					_herido(sim, juego.unidades_iniciales[i], bando, lugar)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"24_tirador":
			_limpiar(juego)
			var tirador := sim.crear_unidad(load("res://datos/unidades/tirador.tres"), 0, Vector2(27.5, 99.5))
			sim.crear_unidad(load("res://datos/unidades/operador_dron.tres"), 0, Vector2(24.5, 98.5))
			juego.seleccion.elegir([tirador.id])
		"25_dron_vigila", "26_dron_ataca":
			_limpiar(juego)
			var vigila: bool = "vigila" in nombre
			var operador := sim.crear_unidad(load("res://datos/unidades/operador_dron.tres"), 0, Vector2(27, 100))
			juego.seleccion.elegir([operador.id])
			if vigila:
				_poblar(juego, 1, 5, Vector2(57, 76))
				sim.ordenar(Orden.dron(0, [operador.id], Vector2(46, 82)))
			else:
				var blindado := sim.crear_unidad(_duro(load(BLINDADO)), 0, Vector2(24, 95))
				_poblar(juego, 0, 5, Vector2(28, 98))
				# Uno que aguanta y llega justo cuando se toma la foto.
				var datos: DatosUnidad = load("res://datos/unidades/operador_dron.tres").duplicate()
				datos.dron = datos.dron.duplicate()
				datos.dron.vida = 5000.0
				var rival := sim.crear_unidad(datos, 1, Vector2(76, 66))
				datos.dron.velocidad_ataque = (rival.posicion.distance_to(blindado.posicion) - 5.0) / 4.5
				blindado.visto_hasta = sim.tick + 1000
				sim.ordenar(Orden.dron(1, [rival.id], Vector2.ZERO, blindado.id))
		"27_50v50_con_drones":
			_limpiar(juego)
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 40, lugar)
				for tipo: String in ["tirador", "operador_dron"]:
					for i in 5:
						ids.append(sim.crear_unidad(_duro(load("res://datos/unidades/%s.tres" % tipo)), bando, lugar).id)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
				for id in ids.slice(45):
					sim.ordenar(Orden.dron(bando, [id], Vector2(69 + randf_range(-9, 9), 65 + randf_range(-9, 9))))
			juego.seleccion.elegir([])
		"28_camion_carga":
			_limpiar(juego)
			sim.edificios[0].datos.es_nucleo = true
			var bandera := sim.economia.puntos[0]
			bandera.bando = 0
			bandera.dominio = 1.0
			var cargando := sim.crear_unidad(load("res://datos/unidades/camion.tres"), 0, Vector2(37.5, 90.5))
			cargando.carga = 17
			cargando.acarrea = false
			var vacio := sim.crear_unidad(load("res://datos/unidades/camion.tres"), 0, Vector2(41.5, 92.5))
			vacio.punto = 0
			sim.crear_unidad(load("res://datos/unidades/camioneta.tres"), 0, Vector2(34, 95))
			_poblar(juego, 0, 3, Vector2(43, 87))
			juego.seleccion.elegir([vacio.id])
		"29_emboscada":
			_limpiar(juego)
			var presa := sim.crear_unidad(_duro(load("res://datos/unidades/camion.tres")), 0, Vector2(37, 92))
			presa.carga = 17
			var cazadoras: PackedInt32Array = []
			for i in 2:
				cazadoras.append(sim.crear_unidad(_duro(load("res://datos/unidades/camioneta.tres")), 1, Vector2(41 + i * 5, 98 - i * 9)).id)
			sim.avanzar()
			sim.ordenar(Orden.atacar(1, cazadoras, presa.id))
			juego.seleccion.elegir([presa.id])
		"30_50v50_con_ligeros":
			_limpiar(juego)
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 40, lugar)
				for tipo: String in ["camioneta", "camion"]:
					for i in 5:
						ids.append(sim.crear_unidad(_duro(load("res://datos/unidades/%s.tres" % tipo)), bando, lugar).id)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"31_defensa":
			_limpiar(juego)
			for caso: Array in [[0, 28.0, 93.5], [0, 33.0, 93.5], [1, 27.5, 88.5], [1, 32.5, 88.5], [2, 30.5, 85.5], [3, 27.5, 97.5]]:
				_poner(sim, caso[0], 0, Vector2(caso[1], caso[2]), false)
			for x: float in [26.5, 28.5, 32.5, 34.5]:
				_poblar(juego, 0, 1, Vector2(x, 94.5))
			for x: float in [26.5, 28.5]:
				_poblar(juego, 0, 1, Vector2(x, 97.5))
			_poblar(juego, 1, 4, Vector2(37, 74))
			var ingeniero := sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(33.5, 99.0))
			sim.ordenar(Orden.fortificar(0, [ingeniero.id], 3, false, Vector2(33.5, 97.5)))
			juego.seleccion.elegir([])
		"32_fortificar":
			_limpiar(juego)
			sim.economia.suministros[0] = 260
			var obreros: PackedInt32Array = []
			for x: float in [25.5, 27.0]:
				obreros.append(sim.crear_unidad(load("res://datos/unidades/ingeniero.tres"), 0, Vector2(x, 102)).id)
			var tanque := sim.crear_unidad(load(BLINDADO), 0, Vector2(23, 97))
			tanque.vida *= 0.5
			juego.seleccion.elegir(obreros)
			sim.ordenar(Orden.fortificar(0, obreros, 3, false, Vector2(26.5, 100.5)))
			sim.ordenar(Orden.fortificar(0, obreros, 1, false, Vector2(33.5, 104.5), true))
			juego.get_node("Interfaz/Control").fortificar(0)
			juego.get_node("Interfaz/Control")._raton = juego.get_node("Camara") \
				.unproject_position(Vector3(32.0, 0.0, 99.5))
		"34_tanque":
			_limpiar(juego)
			var tanque := sim.crear_unidad(_duro(load("res://datos/unidades/tanque.tres")), 0, Vector2(25, 101))
			_poblar(juego, 0, 5, Vector2(24, 104))
			sim.crear_unidad(_duro(load("res://datos/unidades/tanque.tres")), 1, Vector2(33, 93))
			juego.seleccion.elegir(PackedInt32Array([tanque.id]))
		"35_bombardeo":
			_limpiar(juego)
			var bateria: PackedInt32Array = []
			var mortero := _duro(load("res://datos/unidades/morterista.tres"))
			for x: float in [28.0, 30.5, 33.0]:
				bateria.append(sim.crear_unidad(mortero, 0, Vector2(x, 101)).id)
			var enemigos := _poblar(juego, 1, 6, Vector2(43, 88))
			sim.ordenar(Orden.bombardear(0, bateria, Vector2(43, 88)))
			sim.ordenar(Orden.mantener(1, enemigos))
			# Uno enemigo contesta: su anillo es rojo.
			var suyo := sim.crear_unidad(mortero, 1, Vector2(58, 76))
			sim.ordenar(Orden.bombardear(1, [suyo.id], Vector2(33, 98)))
			for i in bateria.size():
				sim.unidad(bateria[i]).listo_en = sim.tick + 58 + i * 8
			suyo.listo_en = sim.tick + 64
			juego.seleccion.elegir(bateria)
		"36_elegir_donde":
			_limpiar(juego)
			var obus := sim.crear_unidad(load("res://datos/unidades/obus.tres"), 0, Vector2(28, 100))
			var mortero := sim.crear_unidad(load("res://datos/unidades/morterista.tres"), 0, Vector2(25, 98))
			juego.seleccion.elegir(PackedInt32Array([obus.id, mortero.id]))
			juego.get_node("Interfaz/Control").bombardear()
		"37_50v50_con_artilleria":
			_limpiar(juego)
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 37, lugar)
				for tipo: String in ["tanque", "tanque", "tanque", "tanque", "morterista", "morterista", "morterista",
						"morterista", "morterista", "morterista", "obus", "obus", "obus"]:
					ids.append(sim.crear_unidad(_duro(load("res://datos/unidades/%s.tres" % tipo)), bando, lugar).id)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"38_cuartel":
			_limpiar(juego)
			sim.economia.suministros[0] = 260
			var casa_de_tropas := sim.crear_edificio(load("res://datos/edificios/cuartel.tres"), 0, Vector2i(25, 98))
			if casa_de_tropas:
				juego.seleccion.elegir_edificio(casa_de_tropas.id)
		"40_puerto", "41_muelle", "42_bodegas":
			_limpiar(juego)
			juego.seleccion.elegir([])
			juego.get_node("Niebla").visible = false
			juego.get_node("Interfaz").visible = false
		"39_bandos":
			_limpiar(juego)
			juego.seleccion.elegir([])
			var filas := [Vector2(26, 96.5), Vector2(29.5, 100)]
			for bando in 2:
				var tipos := juego.facciones[bando].edificios[0].recluta as Array[DatosUnidad]
				for i in 8:
					var alguien := sim.crear_unidad(_duro(tipos[i]), bando, filas[bando] + Vector2(1.1, -1.1) * (i - 3.5))
					alguien.mantener = true
					alguien.listo_en = 1 << 30
		"33_50v50_con_defensas":
			_limpiar(juego)
			juego.get_node("Interfaz/Control").dejar_de_colocar()
			_fortificar_campo(sim)
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				var ids := _poblar(juego, bando, 46, lugar)
				for i in 4:
					ids.append(sim.crear_unidad(_duro(load("res://datos/unidades/ingeniero.tres")), bando, lugar).id)
				sim.ordenar(Orden.avanzar(bando, ids, Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"16_casa_danada":
			_limpiar(juego)
			var casa := _casa_de_muestra(sim)
			casa.vida = casa.vida_maxima() * 0.55
			casa.atacado_en = sim.tick
			juego.seleccion.elegir(PackedInt32Array([
				sim.crear_unidad(load("res://datos/unidades/antiblindaje.tres"), 0, Vector2(29.5, 82)).id,
				sim.crear_unidad(load("res://datos/unidades/antiblindaje.tres"), 0, Vector2(31.5, 84)).id]))
			sim.ordenar(Orden.atacar(0, juego.seleccion.ids(), casa.id))
		"17_escombro":
			_limpiar(juego)
			_dejar_caer(juego, _casa_de_muestra(sim))
			juego.seleccion.elegir(_poblar(juego, 0, 6, Vector2(42, 76)))
			_poblar(juego, 1, 4, Vector2(52, 62))
		"18_pueblo_en_ruinas":
			_limpiar(juego)
			for i in sim.casas.size():
				if i % 3 == 2:
					sim.casas[i].vida = sim.casas[i].vida_maxima() * 0.4
				elif sim.casas[i].vida > 0.0:
					_dejar_caer(juego, sim.casas[i])
			for bando in 2:
				var lugar := Vector2(58, 74) if bando == 0 else Vector2(80, 56)
				sim.ordenar(Orden.avanzar(bando, _poblar(juego, bando, 50, lugar), Vector2(138, 130) - lugar))
			juego.seleccion.elegir([])
		"14_base_atacada":
			_limpiar(juego)
			_poblar(juego, 1, 6, Vector2(27, 97))
			_poblar(juego, 0, 4, Vector2(20, 109))
			sim.edificios[0].datos.es_nucleo = true
			sim.edificios[0].vida *= 0.55
			sim.ordenar(Orden.atacar(1, _ids_de(sim, 1), sim.edificios[0].id))
		"15_victoria":
			_limpiar(juego)
			_poblar(juego, 0, 5, Vector2(104, 27))
			_poblar(juego, 1, 1, Vector2(120, 5))
			sim.edificios[1].datos.es_nucleo = true
			sim.edificios[1].vida = 1.0
			sim.ordenar(Orden.atacar(0, _ids_de(sim, 0), sim.edificios[1].id))


## La casa junto a la que se toman las capturas.
func _casa_de_muestra(sim: Simulacion) -> Casa:
	return sim.casa_en(Vector2(41, 75))


func _dejar_caer(juego: Node3D, casa: Casa) -> void:
	casa.vida = 0.0
	juego.simulacion.eventos.clear()
	juego.simulacion.anotar({tipo = Simulacion.Evento.DERRUMBE_CASA, id = casa.id})
	juego.simulacion._retirar_ruinas()
	juego._atender_eventos()


func _ids_de(sim: Simulacion, bando: int) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for unidad in sim.unidades:
		if unidad.bando == bando:
			ids.append(unidad.id)
	return ids


func _poblar(juego: Node3D, bando: int, cuantos: int, lugar: Vector2) -> PackedInt32Array:
	var ids: PackedInt32Array = []
	for i in cuantos:
		var datos := _duro(_de(bando, juego.unidades_iniciales[i % 8]))
		var nueva: Unidad = juego.simulacion.crear_unidad(datos, bando, lugar)
		# Las tomas están pensadas para Paso de Varn: en otra ciudad, ahí puede haber una casa.
		if nueva:
			ids.append(nueva.id)
	return ids


## La versión de ese bando, si tiene una propia.
func _de(bando: int, datos: DatosUnidad) -> DatosUnidad:
	var suya := datos.resource_path.trim_suffix(".tres") + "_interior.tres"
	return load(suya) if bando == 1 and ResourceLoader.exists(suya) else datos


## La misma unidad, pero aguanta mucho: así el combate dura lo que la medición.
func _duro(normal: DatosUnidad) -> DatosUnidad:
	if not _duros.has(normal):
		_duros[normal] = normal.duplicate()
		_duros[normal].vida *= 20.0
	return _duros[normal]


func _herido(sim: Simulacion, datos: DatosUnidad, bando: int, lugar: Vector2) -> Unidad:
	var caido := sim.crear_unidad(datos, bando, lugar)
	caido.vida = 0.0
	sim.retirar_bajas()
	return caido


func _limpiar(juego: Node3D) -> void:
	for edificio: Edificio in juego.simulacion.edificios:
		edificio.datos.es_nucleo = false
	for caido: Unidad in juego.simulacion.heridos:
		caido.muere_en = 0
		juego.get_node("VistaUnidades").modelo_de(caido.id).visible = false
	for unidad: Unidad in juego.simulacion.unidades:
		unidad.vida = 0.0
		unidad.sin_remedio = true
		# Lo que no está a la vista no deja cuerpo.
		juego.get_node("VistaUnidades").modelo_de(unidad.id).visible = false
	juego.simulacion.avanzar()
	juego._atender_eventos()
