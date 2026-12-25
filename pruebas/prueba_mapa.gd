extends Caso

const Celda := MapaSim.Celda
const PASO_DE_VARN := "res://datos/mapas/paso_de_varn.tres"


func _datos(filas: PackedStringArray) -> DatosMapa:
	var datos := DatosMapa.new()
	datos.filas = filas
	datos.inicio_enemigo = Vector2i(filas[0].length() - 1, filas.size() - 1)
	return datos


func prueba_lee_cada_simbolo() -> void:
	var mapa := MapaSim.desde_datos(_datos([".=P~", "+#B.", "T..."]))
	verificar_igual(Vector2i(mapa.ancho, mapa.alto), Vector2i(4, 3), "tamaño")
	verificar_igual(mapa.tipo(Vector2i(3, 0)), Celda.AGUA, "columna y fila no se cruzan")
	verificar_igual(mapa.tipo(Vector2i(0, 2)), Celda.ARBOL, "tercera fila")
	for x in 3:
		verificar(mapa.es_transitable(Vector2i(x, 0)), "suelo, camino y puente se caminan")
		verificar(not mapa.es_transitable(Vector2i(x, 1)), "muros y edificios bloquean")
	verificar(not mapa.es_transitable(Vector2i(3, 0)), "el agua bloquea")
	verificar(not mapa.es_transitable(Vector2i(-1, 0)), "fuera del mapa no se camina")
	verificar(not mapa.es_transitable(Vector2i(4, 0)), "fuera del mapa no se camina")


func prueba_rechaza_mapas_invalidos() -> void:
	verificar(MapaSim.desde_datos(_datos(["..", "..."])) == null, "filas de distinto largo")
	verificar(MapaSim.desde_datos(_datos([".?."])) == null, "símbolo desconocido")
	verificar(MapaSim.desde_datos(_datos(["#.."])) == null, "inicio sobre un muro")
	verificar(MapaSim.desde_datos(DatosMapa.new()) == null, "mapa vacío")
	var fuera := _datos(["..."])
	fuera.inicio_jugador = Vector2i(9, 0)
	verificar(MapaSim.desde_datos(fuera) == null, "inicio fuera del mapa")


func prueba_paso_de_varn_es_justo() -> void:
	var datos: DatosMapa = load(PASO_DE_VARN)
	verificar_igual(MapaSim.problemas_de(datos), PackedStringArray(), "mapa válido")
	var mapa := MapaSim.desde_datos(datos)
	var esquina := Vector2i(mapa.ancho - 1, mapa.alto - 1)
	verificar_igual(mapa.inicio_enemigo, esquina - mapa.inicio_jugador, "inicios opuestos")
	var distintas := 0
	for y in mapa.alto:
		for x in mapa.ancho:
			var celda := Vector2i(x, y)
			if mapa.tipo(celda) != mapa.tipo(esquina - celda):
				distintas += 1
	verificar_igual(distintas, 0, "los dos bandos tienen el mismo terreno")


func prueba_paso_de_varn_no_tiene_zonas_encerradas() -> void:
	var mapa := MapaSim.desde_datos(load(PASO_DE_VARN))
	var vistas: Dictionary[Vector2i, bool] = {mapa.inicio_jugador: true}
	var pendientes: Array[Vector2i] = [mapa.inicio_jugador]
	while not pendientes.is_empty():
		var celda: Vector2i = pendientes.pop_back()
		for paso: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var vecina := celda + paso
			if mapa.es_transitable(vecina) and not vistas.has(vecina):
				vistas[vecina] = true
				pendientes.append(vecina)
	verificar(vistas.has(mapa.inicio_enemigo), "se puede llegar a la base enemiga")
	var transitables := 0
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.es_transitable(Vector2i(x, y)):
				transitables += 1
	verificar_igual(vistas.size(), transitables, "celdas alcanzables")


func prueba_los_rectangulos_cubren_sin_solaparse() -> void:
	var mapa := MapaSim.desde_datos(load(PASO_DE_VARN))
	for tipo: Celda in [Celda.EDIFICIO, Celda.MURO_ALTO, Celda.MURO_BAJO]:
		var cubiertas: Dictionary[Vector2i, bool] = {}
		var area := 0
		for zona in VistaMapa.rectangulos(mapa, tipo):
			area += zona.get_area()
			for y in range(zona.position.y, zona.end.y):
				for x in range(zona.position.x, zona.end.x):
					cubiertas[Vector2i(x, y)] = true
					if mapa.tipo(Vector2i(x, y)) != tipo:
						verificar(false, "se dibuja un bloque donde no hay")
		var celdas := 0
		for y in mapa.alto:
			for x in mapa.ancho:
				if mapa.tipo(Vector2i(x, y)) == tipo:
					celdas += 1
		verificar(celdas > 0, "el mapa usa este tipo de bloque")
		verificar_igual(area, celdas, "área dibujada")
		verificar_igual(cubiertas.size(), celdas, "sin solapes")
