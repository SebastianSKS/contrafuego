extends Caso
## Los modelos hechos en Blender traen todo lo que el juego les pide.

const SOLDADOS: Array[String] = ["fusilero", "ametrallador", "antiblindaje", "medico", "tirador", "operador_dron", "ingeniero", "morterista",
	"fusilero_interior", "ametrallador_interior", "antiblindaje_interior", "medico_interior", "tirador_interior",
	"operador_dron_interior", "ingeniero_interior", "morterista_interior"]
const VEHICULOS: Array[String] = ["blindado", "camioneta", "camion", "tanque", "obus", "transporte", "antiaereo",
	"blindado_interior", "camioneta_interior", "camion_interior", "tanque_interior", "obus_interior", "transporte_interior", "antiaereo_interior"]
## Van de civil: no llevan tela de camuflaje.
const DE_CIVIL: Array[String] = ["antiblindaje_interior", "medico_interior", "operador_dron_interior", "ingeniero_interior"]
const EDIFICIOS: Array[String] = ["puesto_de_mando", "cuartel", "taller", "hospital_litoral", "hospital_interior"]
const AZUL := Color(0.1, 0.52, 0.56)
const NARANJA := Color(0.78, 0.42, 0.1)
const ANIMACIONES: Array[String] = ["quieto", "apuntar", "agachado", "correr", "avanzar", "caer_atras", "caer_adelante"]
## Con 100 soldados en pantalla, más que esto empieza a costar.
const TRIANGULOS_SOLDADO := 6000


func prueba_soldados_completos_y_del_tamano_justo() -> void:
	for nombre in SOLDADOS:
		var modelo := _crear(nombre)
		var animador: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
		for animacion in ANIMACIONES:
			verificar(animador.has_animation(animacion), "%s sabe %s" % [nombre, animacion])
		var malla := Figuras.malla(modelo.figura, "figura", AZUL)
		var caja := malla.get_aabb()
		verificar(caja.position.y > -0.02 and caja.position.y < 0.05, "%s pisa el suelo: %.2f" % [nombre, caja.position.y])
		verificar(caja.end.y > 1.6 and caja.end.y < 2.1, "%s mide %.2f m" % [nombre, caja.end.y])
		verificar(_triangulos(malla) < TRIANGULOS_SOLDADO, "%s usa %d triángulos" % [nombre, _triangulos(malla)])
		modelo.free()


func prueba_cada_postura_se_muestra_y_dispara_hacia_delante() -> void:
	for nombre in SOLDADOS:
		# El mortero no se apunta de pie: se planta en el suelo.
		if nombre.begins_with("morterista"):
			continue
		var modelo := _crear(nombre)
		var alturas: Dictionary[String, float] = {}
		# [corre, agachado, con blanco, animación]
		for caso: Array in [[false, false, false, "quieto"], [false, false, true, "apuntar"],
				[false, true, true, "agachado"], [true, false, false, "correr"], [true, false, true, "avanzar"]]:
			modelo.agachar(caso[1])
			modelo.encarar(caso[2])
			for i in 20:
				modelo.animar(3.5 if caso[0] else 0.0, 0.05)
			verificar_igual(String(modelo.postura()), caso[3], nombre)
			var boca: Vector3 = modelo.boca_del_arma()
			alturas[caso[3]] = boca.y
			if caso[2]:
				verificar(boca.z < -0.6 and absf(boca.x) < 0.45, "%s, %s: el arma apunta al frente %s" % [nombre, caso[3], boca])
		verificar(alturas.apuntar > 1.1 and alturas.apuntar < 1.7, "%s apunta desde %.2f m" % [nombre, alturas.apuntar])
		verificar(alturas.agachado < alturas.apuntar - 0.2, "%s baja el arma al agacharse" % nombre)
		modelo.free()


func prueba_el_mortero_se_planta_y_tira_hacia_arriba() -> void:
	var modelo := _crear("morterista")
	modelo.encarar(true)
	for i in 20:
		modelo.animar(0.0, 0.05)
	verificar_igual(String(modelo.postura()), "apuntar", "plantado")
	var boca: Vector3 = modelo.boca_del_arma()
	verificar(boca.y > 0.8 and boca.y < 1.3 and boca.z < -0.4, "la boca queda arriba y adelante: %s" % boca)
	modelo.encarar(false)
	for i in 20:
		modelo.animar(3.3, 0.05)
	verificar(modelo.boca_del_arma().y > 1.3, "al correr lo lleva al hombro")
	modelo.free()


func prueba_un_herido_se_acuesta_y_se_levanta() -> void:
	for nombre in SOLDADOS:
		var modelo := _crear(nombre)
		var esqueleto: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
		var cabeza := esqueleto.find_bone("cabeza")
		modelo.tender(true)
		for i in 60:
			modelo.animar(0.0, 0.05)
		verificar_igual(String(modelo.postura()), "herido", nombre)
		verificar(esqueleto.get_bone_global_pose(cabeza).origin.y < 0.6, "%s está en el suelo" % nombre)
		modelo.tender(false)
		for i in 30:
			modelo.animar(0.0, 0.05)
		verificar_igual(String(modelo.postura()), "quieto", nombre)
		verificar(esqueleto.get_bone_global_pose(cabeza).origin.y > 1.2, "%s está de pie" % nombre)
		if nombre.begins_with("medico"):
			modelo.atender(true)
			for i in 20:
				modelo.animar(0.0, 0.05)
			verificar_igual(String(modelo.postura()), "atender", nombre)
			verificar(esqueleto.get_bone_global_pose(cabeza).origin.y < 1.1, "de rodillas")
		if nombre.begins_with("ingeniero"):
			modelo.trabajar(true)
			for i in 20:
				modelo.animar(0.0, 0.05)
			verificar_igual(String(modelo.postura()), "trabajar", nombre)
		if nombre.begins_with("operador_dron"):
			modelo.pilotar(true)
			for i in 20:
				modelo.animar(0.0, 0.05)
			verificar_igual(String(modelo.postura()), "pilotar", nombre)
		modelo.free()


func prueba_los_pies_no_patinan() -> void:
	# Mientras un pie está apoyado, retrocede respecto al cuerpo tanto como este avanza.
	var modelo := _crear("fusilero")
	var esqueleto: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
	var pie := esqueleto.find_bone("pie_d")
	var velocidad := 4.0
	for i in 40:
		modelo.animar(velocidad, 0.02)
	var peor := 0.0
	var apoyos := 0
	var antes := esqueleto.get_bone_global_pose(pie).origin
	for i in 60:
		modelo.animar(velocidad, 0.01)
		var ahora := esqueleto.get_bone_global_pose(pie).origin
		if antes.y < 0.125 and ahora.y < 0.125:
			apoyos += 1
			peor = maxf(peor, absf((ahora.z - antes.z) / 0.01 - velocidad))
		antes = ahora
	verificar(apoyos > 5, "hay apoyo: %d" % apoyos)
	verificar(peor < 0.8, "resbala como mucho %.2f m/s" % peor)
	modelo.free()


func prueba_cada_bando_lleva_su_color() -> void:
	for nombre in SOLDADOS + VEHICULOS:
		var modelo := _crear(nombre)
		var pieza := "casco" if nombre in VEHICULOS else "figura"
		for color in [AZUL, NARANJA]:
			var colores := _colores(Figuras.malla(modelo.figura, pieza, color))
			if Figuras.tiene(modelo.figura, "torreta"):
				colores += _colores(Figuras.malla(modelo.figura, "torreta", color))
			verificar(colores.any(func(c: Color) -> bool: return _del_mismo_tono(c, color)), "%s lleva su color" % nombre)
			verificar(not colores.any(func(c: Color) -> bool: return c.g < 0.02 and c.r > 0.3 and c.b > 0.3), "sin marcas violeta")
		modelo.free()


func prueba_la_tela_lleva_camuflaje_y_lo_demas_no() -> void:
	for nombre in SOLDADOS + VEHICULOS:
		var modelo := _crear(nombre)
		var pieza := "casco" if nombre in VEHICULOS else "figura"
		var datos := Figuras.malla(modelo.figura, pieza, NARANJA).surface_get_arrays(0)
		var colores: PackedColorArray = datos[Mesh.ARRAY_COLOR]
		var lugares: PackedVector2Array = datos[Mesh.ARRAY_TEX_UV]
		var tela := 0
		var mal := 0
		for i in colores.size():
			if lugares[i].x > 0.08:
				tela += 1
				mal += int(lugares[i].x > 1.0)
			elif _parecidos(colores[i], Figuras.uniforme_de(NARANJA)):
				mal += 1
		verificar(tela > 200 or nombre in DE_CIVIL, "%s tiene %d vértices con camuflaje" % [nombre, tela])
		verificar_igual(mal, 0, "%s: tela fuera de su lugar" % nombre)
		modelo.free()


func prueba_cada_ejercito_tiene_sus_propios_modelos() -> void:
	var litoral: DatosFaccion = load("res://datos/facciones/guardia_litoral.tres")
	var interior: DatosFaccion = load("res://datos/facciones/mando_interior.tres")
	var del_litoral := _modelos_que_recluta(litoral)
	var del_interior := _modelos_que_recluta(interior)
	verificar_igual(del_litoral.size(), 15, "todas las tropas del Litoral")
	verificar_igual(del_interior.size(), 15, "todas las del Interior")
	for modelo in del_interior:
		verificar(not modelo in del_litoral, "%s es solo suyo" % modelo)
	for comun: PackedScene in [load("res://arte/unidades/avion.glb"), load("res://arte/unidades/helicoptero.glb"), load("res://arte/unidades/dron.glb")]:
		verificar_igual(litoral.modelo_de(comun), comun, "el del Litoral es el común")
		var suyo := interior.modelo_de(comun)
		verificar(suyo != comun, "%s tiene el suyo" % comun.resource_path)
		for pieza in ["cuerpo", "rotor", "rotor_cola"]:
			verificar(Figuras.tiene(suyo, pieza) or not Figuras.tiene(comun, pieza), "trae %s" % pieza)


func _modelos_que_recluta(faccion: DatosFaccion) -> Array[String]:
	var modelos: Array[String] = []
	for edificio: DatosEdificio in [faccion.puesto] + faccion.edificios:
		for tropa in edificio.recluta:
			var figura: ModeloUnidad = tropa.modelo.instantiate()
			if not figura.figura.resource_path in modelos:
				modelos.append(figura.figura.resource_path)
			figura.free()
	return modelos


func prueba_los_crateres_no_flotan_en_el_agua_y_tienen_tope() -> void:
	var mapa := MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))
	var crateres := Crateres.new()
	for y in mapa.alto:
		for x in mapa.ancho:
			if mapa.tipo(Vector2i(x, y)) == MapaSim.Celda.AGUA:
				crateres.marcar(mapa, Vector2(x + 0.5, y + 0.5), 1.5)
	verificar_igual(crateres.cuantos(), 0, "en el agua no quedan marcas")
	for i in Crateres.MAXIMO + 20:
		crateres.marcar(mapa, Vector2(mapa.inicio_jugador), 1.5)
	verificar_igual(crateres.cuantos(), Crateres.MAXIMO, "no crecen sin fin")
	crateres.free()


func prueba_edificios_dentro_de_su_terreno() -> void:
	for nombre in EDIFICIOS:
		var datos: DatosEdificio = load("res://datos/edificios/%s.tres" % nombre)
		var modelo: ModeloEdificio = datos.modelo.instantiate()
		var caja := Figuras.malla(modelo.figura, "base", AZUL).get_aabb() \
			.merge(Figuras.malla(modelo.figura, "alto", AZUL).get_aabb())
		verificar(caja.size.x <= datos.tamano.x + 0.5 and caja.size.z <= datos.tamano.y + 0.5,
			"%s ocupa %s y su terreno es %s" % [nombre, caja.size, datos.tamano])
		verificar(absf(caja.position.y) < 0.05, "%s toca el suelo" % nombre)
		modelo.free()


func prueba_el_mapa_se_dibuja_con_todas_sus_piezas() -> void:
	var vista := VistaMapa.new()
	var mapa := MapaSim.desde_datos(load("res://datos/mapas/paso_de_varn.tres"))
	vista.dibujar(mapa)
	var arboles := 0
	for nodo in vista.get_children():
		if nodo is MultiMeshInstance3D:
			verificar(nodo.multimesh.mesh.get_surface_count() == 1, "%s tiene malla" % nodo.name)
			if nodo.get_meta(&"pieza").begins_with("arbol"):
				arboles += nodo.multimesh.instance_count
	var esperados := 0
	for y in mapa.alto:
		for x in mapa.ancho:
			esperados += int(mapa.tipo(Vector2i(x, y)) == MapaSim.Celda.ARBOL)
	verificar_igual(arboles, esperados, "un árbol por celda de árbol")
	vista.free()


## Lo que no está a la vista no debe costar: ningún grupo pasa de su cuadra.
func prueba_las_piezas_pesadas_se_reparten_por_cuadras() -> void:
	var sitios: Array[Vector3] = [Vector3(5, 0, 5), Vector3(100, 0, 5), Vector3(6, 0, 7), Vector3(100, 0, 200)]
	# Las de relleno van en la cuadra del último sitio.
	while sitios.size() < 150:
		sitios.append(Vector3(100, 0, 200))
	_repartir("sacos", sitios, 3, [0, 0, 1, 0])


func prueba_las_piezas_ligeras_comparten_cuadras_grandes() -> void:
	_repartir("sacos", [Vector3(5, 0, 5), Vector3(100, 0, 5), Vector3(6, 0, 7), Vector3(100, 0, 200)], 2, [0, 1, 2, 0])


func _repartir(pieza: String, sitios: Array[Vector3], grupos: int, orden: Array[int]) -> void:
	var piezas := PiezasMapa.new()
	for sitio in sitios:
		piezas.poner(pieza, Transform3D(Basis.IDENTITY, sitio))
	var padre := Node3D.new()
	var lugares: Array = piezas.volcar(padre)[pieza]
	verificar_igual(padre.get_child_count(), grupos, "una por cuadra ocupada")
	for i in orden.size():
		var grupo: MultiMesh = lugares[i][0]
		verificar_igual(lugares[i][1], orden[i], "su lugar en el grupo")
		if DisplayServer.get_name() != "headless":
			verificar_igual(grupo.get_instance_transform(lugares[i][1]).origin, sitios[i], "y ahí quedó")
	padre.free()


func _crear(nombre: String) -> ModeloUnidad:
	var modelo: ModeloUnidad = load("res://vista/unidades/%s.tscn" % nombre).instantiate()
	arbol.root.add_child(modelo)
	modelo.pintar(AZUL)
	return modelo


func _colores(malla: ArrayMesh) -> Array:
	return Array(malla.surface_get_arrays(0)[Mesh.ARRAY_COLOR])


func _parecidos(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.03


## Igual, aunque le dé sombra.
func _del_mismo_tono(a: Color, b: Color) -> bool:
	return a.v > 0.2 and _parecidos(a * (b.v / a.v), b)


func _triangulos(malla: ArrayMesh) -> int:
	return malla.surface_get_array_index_len(0) / 3
