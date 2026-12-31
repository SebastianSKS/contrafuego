class_name VistaOrdenes
extends Node3D
## Acusa recibo de las órdenes: una marca donde se hizo clic y, para lo
## seleccionado, el camino que falta y el lugar exacto donde quedará cada uno.
##
## Repite una franja y un aro con MultiMesh. Armar los vértices en cada cuadro
## costaba 7 ms con 100 soldados seleccionados.

const COLOR_ORDEN := Color(0.84, 0.86, 0.74)
## Cuando el punto pedido no se puede pisar y se va al más cercano.
const COLOR_DESVIO := Color(0.85, 0.62, 0.26)
const COLOR_ATAQUE := Color(0.86, 0.22, 0.14)
const COLOR_CAMINO_ATAQUE := Color(0.86, 0.36, 0.26, 0.45)
const COLOR_CAMINO := Color(0.84, 0.86, 0.74, 0.38)
const COLOR_COBERTURA_BAJA := Color(0.62, 0.74, 0.8, 0.55)
const COLOR_COBERTURA_ALTA := Color(0.38, 0.58, 0.74, 0.95)
## Metros alrededor del cursor donde se enseña la cobertura.
const RADIO_COBERTURA := 3
const DURACION := 0.6
const ALTURA := 0.06
const ANCHO_FRANJA := 0.08
const ANCHO_MARCO := 0.16
const RADIO_REUNION := 0.8
const RADIO_DESTINO := 0.36
const LADOS_ARO := 20
const LADOS_ALCANCE := 96

## Al trazar una línea: el lugar de cada quien y el de quien quedaría a cubierto.
const COLOR_LINEA := Color(0.45, 0.62, 0.26, 0.95)
const COLOR_LINEA_CUBIERTO := Color(0.13, 0.4, 0.72, 0.95)

## Casas de una patrulla: por registrar, en ello y ya registradas.
const COLOR_PENDIENTE := Color(0.85, 0.62, 0.26, 0.75)
const COLOR_EN_ELLO := Color(0.95, 0.93, 0.86, 0.95)
const COLOR_REGISTRADA := Color(0.55, 0.66, 0.46, 0.75)

## Hasta dónde se corta la señal de los drones.
const COLOR_INTERFERENCIA := Color(0.42, 0.2, 0.62, 0.95)
## Lo que une a los fortines, y el tramo que se cortó.
const COLOR_CADENA := Color(0.34, 0.55, 0.24, 0.95)
const COLOR_CADENA_ROTA := Color(0.75, 0.08, 0.05, 0.95)
const COLOR_CAIDA := Color(0.75, 0.08, 0.05)
const COLOR_CAIDA_PROPIA := Color(0.72, 0.48, 0.14)

## Operadores de los que se enseña hasta dónde llega su dron, o artilleros de los
## que se enseña desde dónde y hasta dónde tiran.
var alcances: PackedInt32Array = []

## Si además se enseña hasta dónde ven.
var con_vision := false

## Con cuál de Granadas se apunta, o -1. Entonces los alcances son de esa granada.
var lanza := -1
## Lo que va a abarcar la granada que se está apuntando: {centro, radio}. Vacía si ninguna.
var caida_previa := {}
## Lo que abarcarían los elegidos al tirarle a un área: el radio de cada lugar.
var areas_previas: Dictionary[Vector2, float] = {}
## Hacia dónde quedarían los elegidos: {desde, hacia}. Vacía si no se está orientando.
var frente_previo := {}

## La línea que se está trazando: {trazo, lugares, peleando}. Los lugares, por id de
## quien lo ocuparía. Vacía si ninguna.
var linea_previa := {}

## La zona que el jugador está marcando: {centro, radio}. Vacía si ninguna.
var zona_previa := {}

## El apoyo aéreo que está por pedir: {datos, centro, rumbo, mal}. Vacía si ninguno.
var aire_previo := {}

var _marcas: Array[Dictionary] = []
## Granadas en el aire: {lugar, radio, sale, llega, color, ancho}. Los dos tiempos, en ticks.
## Dónde se está por poner un fortín, o INF.
var fortin_previo := Vector2.INF
## Y de cuál se trata.
var datos_previo: DatosEdificio
var _caidas: Array[Dictionary] = []
var _franjas: MultiMesh
var _aros: MultiMesh
var _coberturas: MultiMesh
## Celda alrededor de la que se señala la cobertura, o NINGUNA.
var _celda_cobertura := BuscadorRutas.NINGUNA
## Lo que toca dibujar en este cuadro: [sitio, color].
var _lista_franjas: Array[Array] = []
var _lista_aros: Array[Array] = []


func _ready() -> void:
	var franja := PlaneMesh.new()
	franja.size = Vector2.ONE
	_franjas = _crear_grupo(franja)
	_coberturas = _crear_grupo(franja)
	_aros = _crear_grupo(_crear_aro())


func marcar(punto: Vector2, color: Color) -> void:
	_marcas.append({punto = punto, color = color, edad = 0.0})


## Señala en el suelo dónde va a caer un tiro de mortero u obús.
func avisar_caida(disparo: Dictionary, sale: int, enemiga: bool) -> void:
	if disparo.has("area"):
		_avisar_salva(disparo, sale, enemiga)
		return
	_caidas.append({lugar = disparo.hasta, radio = disparo.radio, sale = sale, llega = disparo.llega,
		color = COLOR_CAIDA if enemiga else COLOR_CAIDA_PROPIA,
		ancho = ANCHO_MARCO if enemiga else ANCHO_MARCO * 0.5})


## Un solo anillo con toda el área, desde el primer cohete hasta que cae el último.
func _avisar_salva(disparo: Dictionary, sale: int, enemiga: bool) -> void:
	for caida in _caidas:
		if caida.get("de", 0) == disparo.id and caida.lugar == disparo.centro:
			caida.llega = disparo.llega
			return
	_caidas.append({lugar = disparo.centro, radio = disparo.area, sale = sale, llega = disparo.llega, empieza = disparo.llega,
		de = disparo.id, color = COLOR_CAIDA if enemiga else COLOR_CAIDA_PROPIA,
		ancho = ANCHO_MARCO * (1.6 if enemiga else 1.0)})


func caidas_a_la_vista() -> int:
	return _caidas.size()


func marcas_activas() -> int:
	return _marcas.size()


func coberturas_visibles() -> int:
	return _coberturas.visible_instance_count


## Señala qué lados protegen cerca de esa celda. Con NINGUNA deja de hacerlo.
func senalar_cobertura(mapa: MapaSim, celda: Vector2i) -> void:
	if celda == _celda_cobertura:
		return
	_celda_cobertura = celda
	var lista: Array[Array] = []
	if celda != BuscadorRutas.NINGUNA:
		for y in range(-RADIO_COBERTURA, RADIO_COBERTURA + 1):
			for x in range(-RADIO_COBERTURA, RADIO_COBERTURA + 1):
				if mapa.es_transitable(celda + Vector2i(x, y)):
					_agregar_lados(mapa, celda + Vector2i(x, y), lista)
	_volcar(_coberturas, lista)


func _agregar_lados(mapa: MapaSim, celda: Vector2i, lista: Array[Array]) -> void:
	for lado in 4:
		var nivel := mapa.cobertura(celda, lado)
		if nivel == MapaSim.Cobertura.NINGUNA:
			continue
		var hacia := Vector2(MapaSim.LADOS[lado])
		var centro := Vector2(celda) + Vector2(0.5, 0.5) + hacia * 0.38
		var forma := Basis(Vector3.UP, -hacia.orthogonal().angle()) \
			* Basis.from_scale(Vector3(0.8, 1.0, 0.16))
		lista.append([Transform3D(forma, Vector3(centro.x, ALTURA, centro.y)),
			COLOR_COBERTURA_ALTA if nivel == MapaSim.Cobertura.ALTA else COLOR_COBERTURA_BAJA])


func franjas_visibles() -> int:
	return _franjas.visible_instance_count


func actualizar(simulacion: Simulacion, elegidas: Seleccion, fraccion: float, delta: float) -> void:
	_lista_franjas.clear()
	_lista_aros.clear()
	if zona_previa:
		_circulo(zona_previa.centro, zona_previa.radio)
		for casa in Patrullas.casas_de(simulacion, zona_previa.centro, zona_previa.radio):
			_marco(Rect2(casa.zona).grow(0.3), COLOR_PENDIENTE)
	for lugar in areas_previas:
		_circulo(lugar, areas_previas[lugar], ANCHO_MARCO * 1.5, COLOR_ATAQUE)
	if caida_previa:
		_circulo(caida_previa.centro, caida_previa.radio, ANCHO_MARCO * 1.5, COLOR_ATAQUE if lanza == Granadas.FRAGMENTACION else Color.WHITE, 1)
	if aire_previo:
		_senalar_aire(aire_previo.datos, aire_previo.centro, aire_previo.rumbo, COLOR_DESVIO if aire_previo.mal else COLOR_ORDEN)
	for nave in simulacion.aviacion.naves:
		if nave.datos.bombas > 0 and nave.soltadas < nave.datos.bombas:
			# La de los dos bandos: da tiempo a quitarse. Se llena hasta que llega.
			var color := COLOR_CAIDA_PROPIA if nave.bando == 0 else COLOR_CAIDA
			var total := nave.datos.velocidad * nave.datos.aviso
			var falta := (nave.destino - nave.posicion).dot(nave.rumbo) - Aviacion.largo(nave.datos) / 2.0
			_senalar_aire(nave.datos, nave.destino, nave.rumbo, color, clampf(1.0 - falta / total, 0.0, 1.0))
		elif nave.datos.lleva_gente():
			if nave.bando == 0 and nave.soltadas == 0:
				_senalar_aire(nave.datos, nave.destino, nave.rumbo, COLOR_ORDEN)
		elif nave.bando == 0 and not nave.regresa and nave.datos.es_helicoptero():
			_aro(nave.destino, 1.4, COLOR_ORDEN)
	if frente_previo:
		_flecha(frente_previo.desde, frente_previo.hacia, 6.0, 0.3)
	if linea_previa:
		_senalar_linea(simulacion)
	var senaladas := {}
	var vuela := false
	for id in elegidas.ids():
		var unidad := simulacion.unidad(id)
		if unidad == null:
			continue
		vuela = vuela or unidad.datos.dron != null
		if unidad.datos.interferencia > 0.0:
			_circulo(VistaUnidades.lugar_visible(unidad, fraccion), unidad.datos.interferencia, ANCHO_MARCO, COLOR_INTERFERENCIA)
		if unidad.datos.repara_a > 0.0:
			_circulo(VistaUnidades.lugar_visible(unidad, fraccion), unidad.datos.repara_a, ANCHO_MARCO, COLOR_CAMINO)
		if unidad.patrulla and not senaladas.has(unidad.patrulla):
			senaladas[unidad.patrulla] = true
			_senalar_patrulla(simulacion, simulacion.patrulla(unidad.patrulla))
		var frente := unidad.pendientes[-1].frente if not unidad.pendientes.is_empty() \
			else unidad.tarea.frente if unidad.tarea else unidad.frente
		if frente != Vector2.ZERO and not linea_previa:
			var donde := unidad.destino_final() if unidad.tarea else VistaUnidades.lugar_visible(unidad, fraccion)
			_flecha(donde + frente * (unidad.datos.radio + 0.4), frente, 1.4, 0.14)
		if unidad.tarea == null:
			if Acarreo.es_camion(unidad.datos):
				_senalar_ruta(simulacion, unidad, fraccion)
			continue
		if linea_previa:
			# Lo que importa es a dónde irán, no por dónde iban.
			continue
		var anterior := VistaUnidades.lugar_visible(unidad, fraccion)
		var color := _color_de(unidad.tarea)
		for punto in unidad.ruta:
			_franja(anterior, punto, color)
			anterior = punto
		if unidad.se_mueve():
			_aro(anterior, RADIO_DESTINO, color)
		for tarea in unidad.pendientes:
			color = _color_de(tarea)
			_franja(anterior, tarea.destino, color)
			_aro(tarea.destino, RADIO_DESTINO, color)
			anterior = tarea.destino
		if unidad.tarea.tipo == Orden.Tipo.BOMBARDEAR or unidad.tarea.tipo == Orden.Tipo.SUPRIMIR:
			_circulo(unidad.tarea.destino, maxf(unidad.datos.arma.barrido, Combate.abarca(unidad.datos.arma)), ANCHO_MARCO, COLOR_ATAQUE)
	if vuela:
		for emisor: Variant in Vuelo.emisores(simulacion, 0, true):
			if emisor is Edificio:
				_contorno(emisor, emisor.interferencia(), COLOR_INTERFERENCIA)
			else:
				_circulo(VistaUnidades.lugar_visible(emisor, fraccion), emisor.datos.interferencia, ANCHO_MARCO, COLOR_INTERFERENCIA)
	for id in alcances:
		var unidad := simulacion.unidad(id)
		if unidad:
			var lugar := VistaUnidades.lugar_visible(unidad, fraccion)
			if lanza != -1:
				_circulo(lugar, Granadas.de(unidad.datos, lanza).alcance)
				continue
			if con_vision:
				_circulo(lugar, unidad.vision(), ANCHO_MARCO, Color.WHITE, 4)
			_circulo(lugar, unidad.datos.dron.alcance if unidad.datos.dron else unidad.alcance())
			if unidad.datos.arma.alcance_minimo > 0.0:
				_circulo(lugar, unidad.datos.arma.alcance_minimo, ANCHO_MARCO * 2.0, COLOR_ATAQUE)
	_caidas = _caidas.filter(func(c: Dictionary) -> bool: return c.llega > simulacion.tick)
	for caida in _caidas:
		# El anillo de adentro se abre hasta tocar al de afuera: en ese momento cae.
		var avance := clampf((simulacion.tick + fraccion - caida.sale) / (caida.get("empieza", caida.llega) - caida.sale), 0.05, 1.0)
		_circulo(caida.lugar, caida.radio, caida.ancho, caida.color, 1)
		_circulo(caida.lugar, caida.radio * avance, caida.ancho * 0.6, caida.color, 1)
	var edificio := simulacion.edificio(elegidas.edificio)
	if edificio:
		_senalar_edificio(edificio)
		if edificio.bando == 0 and (edificio.datos.avanzada or Fortines.es_fortin(edificio)):
			_senalar_cadena(simulacion)
	if fortin_previo != Vector2.INF:
		_senalar_cadena(simulacion)
		var apoyo := Fortines.apoyo_de(simulacion, 0, fortin_previo, datos_previo)
		if apoyo:
			_franja(apoyo.fachada(fortin_previo), fortin_previo, COLOR_CADENA)
	for marca in _marcas:
		marca.edad += delta
	_marcas = _marcas.filter(func(m: Dictionary) -> bool: return m.edad < DURACION)
	for marca in _marcas:
		var avance: float = marca.edad / DURACION
		_aro(marca.punto, lerpf(1.2, 0.4, ease(avance, 0.4)),
			Color(marca.color, 1.0 - avance * avance))
	_volcar(_franjas, _lista_franjas)
	_volcar(_aros, _lista_aros)


## Une cada fortín propio con el que lo apoya. Uno aislado lleva un marco rojo.
func _senalar_cadena(simulacion: Simulacion) -> void:
	for fortin in simulacion.edificios:
		if fortin.bando != 0 or not Fortines.es_fortin(fortin) or fortin.vida <= 0.0 or not fortin.terminado():
			continue
		var apoyo := Fortines.apoyo_de(simulacion, 0, fortin.centro(), fortin.datos, fortin) if fortin.eslabon else null
		if apoyo:
			_franja(apoyo.fachada(fortin.centro()), fortin.fachada(apoyo.centro()), COLOR_CADENA, 0.3)
		_marco(Rect2(fortin.zona).grow(0.8), COLOR_CADENA if apoyo else COLOR_CADENA_ROTA)


## Por dónde va un camión que trabaja solo, y el punto que atiende.
func _senalar_ruta(simulacion: Simulacion, camion: Unidad, fraccion: float) -> void:
	var anterior := VistaUnidades.lugar_visible(camion, fraccion)
	for punto in camion.ruta:
		_franja(anterior, punto, COLOR_CAMINO)
		anterior = punto
	if camion.base and simulacion.edificio(camion.base):
		_marco(Rect2(simulacion.edificio(camion.base).zona).grow(0.8), COLOR_CAMINO)
	if camion.punto != -1:
		_circulo(simulacion.economia.puntos[camion.punto].lugar, Acarreo.RADIO_CARGA, ANCHO_MARCO)


## El trazo, hacia dónde miraría y el lugar de cada quien: azul donde queda a cubierto.
func _senalar_linea(simulacion: Simulacion) -> void:
	var desde: Vector2 = linea_previa.trazo[0]
	var hasta: Vector2 = linea_previa.trazo[1]
	var color := COLOR_ATAQUE if linea_previa.peleando else COLOR_LINEA
	var mira := Linea.hacia(desde, hasta)
	_franja(desde, hasta, Color(color, 0.5), 0.12)
	_flecha((desde + hasta) / 2.0 + mira * 0.8, mira, 3.5, 0.28, color)
	for id: int in linea_previa.lugares:
		var unidad := simulacion.unidad(id)
		if unidad == null:
			continue
		var lugar: Vector2 = linea_previa.lugares[id]
		var a_cubierto := not unidad.datos.es_vehiculo and IASoldado.abrigo(simulacion.mapa, Vector2i(lugar.floor()), mira) \
			>= MapaSim.PROTECCION[MapaSim.Cobertura.BAJA]
		var suyo := COLOR_LINEA_CUBIERTO if a_cubierto else color
		var radio := maxf(unidad.datos.radio, RADIO_DESTINO)
		_aro(lugar, radio, suyo)
		_flecha(lugar + mira * (radio + 0.15), mira, 0.6 + radio * 0.4, 0.1, suyo)


## La franja que quema un avión, con su flecha, o lo que alcanza un helicóptero.
func _senalar_aire(datos: DatosAereo, centro: Vector2, rumbo: Vector2, color: Color, llena := 0.0) -> void:
	if datos.lleva_gente():
		_aro(centro, 1.4, color)
		_circulo(centro, datos.entre_saltos * datos.soldados.size() / 2.0, ANCHO_MARCO, color)
		return
	if datos.es_helicoptero():
		_aro(centro, 1.4, color)
		_circulo(centro, datos.arma.alcance, ANCHO_MARCO, color)
		return
	var medio := rumbo * Aviacion.largo(datos) / 2.0
	var lado := rumbo.orthogonal() * datos.radio
	for signo: float in [-1.0, 1.0]:
		_franja(centro - medio + lado * signo, centro + medio + lado * signo, color, ANCHO_MARCO)
		_franja(centro + medio * signo - lado, centro + medio * signo + lado, color, ANCHO_MARCO)
		var punta := centro + rumbo * 3.0
		_franja(punta - rumbo.rotated(signo * 0.7) * 3.0, punta, color, 0.3)
	if llena > 0.0:
		_franja(centro - medio, centro - medio + medio * 2.0 * llena, Color(color, 0.28), datos.radio * 2.0)


## Círculo a rayas o, con paso 1, continuo.
func _circulo(centro: Vector2, radio: float, ancho := ANCHO_MARCO * 2.0, color := COLOR_ORDEN,
		paso := 2) -> void:
	for i in range(0, LADOS_ALCANCE, paso):
		_franja(centro + Vector2.from_angle(TAU * i / LADOS_ALCANCE) * radio,
			centro + Vector2.from_angle(TAU * (i + 1) / LADOS_ALCANCE) * radio, Color(color, 0.8), ancho)


func _flecha(desde: Vector2, hacia: Vector2, largo: float, ancho: float, color := COLOR_ORDEN) -> void:
	var punta := desde + hacia * largo
	_franja(desde, punta, color, ancho)
	for lado: float in [-1.0, 1.0]:
		_franja(punta - hacia.rotated(lado * 0.6) * largo * 0.3, punta, color, ancho)


func _senalar_patrulla(simulacion: Simulacion, patrulla: Patrulla) -> void:
	if patrulla == null:
		return
	_circulo(patrulla.centro, patrulla.radio)
	var en_ello := {}
	for equipo: Dictionary in patrulla.equipos.values():
		en_ello[equipo.parada] = true
	for casa in Patrullas.casas_de(simulacion, patrulla.centro, patrulla.radio):
		_marco(Rect2(casa.zona).grow(0.3), COLOR_EN_ELLO if en_ello.has(casa.id) else
			COLOR_REGISTRADA if patrulla.revisadas.has(casa.id) else COLOR_PENDIENTE)


func _marco(marco: Rect2, color: Color) -> void:
	var esquinas: PackedVector2Array = [marco.position, Vector2(marco.end.x, marco.position.y),
		marco.end, Vector2(marco.position.x, marco.end.y)]
	for i in 4:
		_franja(esquinas[i], esquinas[(i + 1) % 4], color, ANCHO_MARCO)


## Un marco alrededor y, si lo tiene, el camino a su punto de reunión.
func _senalar_edificio(edificio: Edificio) -> void:
	_marco(Rect2(edificio.zona).grow(0.5), Color(COLOR_ORDEN, 0.9))
	if edificio.cura() and edificio.terminado():
		_contorno(edificio, Economia.radio_de(edificio), COLOR_CAMINO)
	if edificio.interferencia() > 0.0 and edificio.terminado():
		_contorno(edificio, edificio.interferencia(), COLOR_INTERFERENCIA)
	if edificio.entrada != Vector2.INF:
		# Por aquí entran sus camiones.
		_aro(edificio.entrada, RADIO_REUNION, COLOR_CAMINO)
	if edificio.reunion != Vector2.INF:
		_franja(edificio.fachada(edificio.reunion), edificio.reunion, COLOR_CAMINO)
		_aro(edificio.reunion, RADIO_REUNION, COLOR_ORDEN)


## Una línea a la misma distancia de toda su fachada.
func _contorno(edificio: Edificio, radio: float, color: Color) -> void:
	const PARTES := 48
	var puntos: PackedVector2Array = []
	for i in PARTES:
		var hacia := Vector2.from_angle(TAU * (i + 0.5) / PARTES)
		puntos.append(edificio.centro() + Vector2(edificio.zona.size) / 2.0 * hacia.sign() + hacia * radio)
	for i in PARTES:
		_franja(puntos[i], puntos[(i + 1) % PARTES], color, ANCHO_MARCO)


func _color_de(tarea: Tarea) -> Color:
	return COLOR_CAMINO if tarea.tipo in [Orden.Tipo.MOVER, Orden.Tipo.ENTRAR, Orden.Tipo.ATENDER,
		Orden.Tipo.FORTIFICAR, Orden.Tipo.RETIRAR, Orden.Tipo.REPARAR, Orden.Tipo.FORTIFICAR_CASA,
		Orden.Tipo.SUBIR, Orden.Tipo.BAJAR, Orden.Tipo.ARRASTRAR, Orden.Tipo.LANZAR, Orden.Tipo.REPLEGAR] else COLOR_CAMINO_ATAQUE


func _franja(desde: Vector2, hasta: Vector2, color: Color, ancho := ANCHO_FRANJA) -> void:
	var tramo := hasta - desde
	var centro := (desde + hasta) / 2.0
	var forma := Basis(Vector3.UP, -tramo.angle()) \
		* Basis.from_scale(Vector3(tramo.length(), 1.0, ancho))
	_lista_franjas.append([Transform3D(forma, Vector3(centro.x, ALTURA, centro.y)), color])


func _aro(centro: Vector2, radio: float, color: Color) -> void:
	_lista_aros.append([Transform3D(Basis.from_scale(Vector3(radio, 1.0, radio)),
		Vector3(centro.x, ALTURA, centro.y)), color])


func _volcar(grupo: MultiMesh, piezas: Array[Array]) -> void:
	# Pedir espacio es lento: se pide de más y casi nunca hace falta repetirlo.
	if piezas.size() > grupo.instance_count:
		grupo.instance_count = nearest_po2(piezas.size())
	for i in piezas.size():
		grupo.set_instance_transform(i, piezas[i][0])
		grupo.set_instance_color(i, piezas[i][1])
	grupo.visible_instance_count = piezas.size()


func _crear_grupo(malla: Mesh) -> MultiMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	# Encima de la niebla de guerra.
	material.render_priority = 10
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.use_colors = true
	grupo.mesh = malla
	grupo.instance_count = 64
	grupo.visible_instance_count = 0
	# Las piezas cambian de sitio cada cuadro; un área fija evita recalcularla.
	grupo.custom_aabb = AABB(Vector3(-500, -1, -500), Vector3(1500, 2, 1500))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = grupo
	nodo.material_override = material
	nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(nodo)
	return grupo


## Aro plano de radio 1.
func _crear_aro() -> ArrayMesh:
	var forma := SurfaceTool.new()
	forma.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in LADOS_ARO + 1:
		var lado := Vector2.from_angle(TAU * i / LADOS_ARO)
		for radio: float in [0.78, 1.0]:
			forma.add_vertex(Vector3(lado.x, 0.0, lado.y) * radio)
	return forma.commit()
