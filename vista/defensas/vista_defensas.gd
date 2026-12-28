class_name VistaDefensas
extends Node3D
## Dibuja costales, alambre, minas, trincheras y zanjas, la silueta de lo que se va a poner y
## los restos de vehículos. Lo del rival solo aparece cuando el jugador ya lo descubrió.

const PLANEADA := Color(0.55, 0.8, 1.0, 0.3)
const ALTURA_INICIAL := 0.15
const ALTO_SILUETA := 0.7

## Por id: {nodo, como}. "como" cambia cuando hay que volver a armarla.
var _hechas: Dictionary[int, Dictionary] = {}
## De qué pieza es cada celda cavada de cada bando, para que las que se tocan se unan.
var _zanjas: Array[Dictionary] = [{}, {}]
var _de_quien: Ingenieria
var _cambios := -1
## Por id de los restos: el modelo del vehículo que se acaba de destruir.
var _recibidos: Dictionary[int, ModeloUnidad] = {}
## Una caja translúcida por cada defensa planeada y otra para la que se coloca.
var _planeadas: Array[MeshInstance3D] = []
## Una por cada tramo que se está trazando.
var _siluetas: Array[MeshInstance3D] = []


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion]) -> void:
	for id: int in _hechas.keys():
		if simulacion.defensa(id) == null:
			if _hechas[id].nodo is ModeloVehiculo:
				_aplastar(_hechas[id].nodo)
			else:
				_hechas[id].nodo.queue_free()
			_hechas.erase(id)
	if simulacion.ingenieria != _de_quien or simulacion.ingenieria.cambios != _cambios:
		_de_quien = simulacion.ingenieria
		_cambios = simulacion.ingenieria.cambios
		_zanjas = [{}, {}]
		for defensa in simulacion.defensas:
			if _se_une(defensa.datos):
				for celda in defensa.celdas():
					_zanjas[defensa.bando][celda] = defensa.datos.pieza
	for defensa in simulacion.defensas:
		# Las minas que van estallando se quitan una por una, y una trinchera se abre hacia la de junto.
		var como := _lados(simulacion, defensa) if _se_une(defensa.datos) else defensa.cargas.size()
		if _hechas.has(defensa.id) and _hechas[defensa.id].como != como:
			_hechas[defensa.id].nodo.queue_free()
			_hechas.erase(defensa.id)
		if not _hechas.has(defensa.id):
			_hechas[defensa.id] = {como = como, nodo = _crear_restos(defensa, facciones[defensa.fue_de].color) if defensa.es_resto()
				else _crear(simulacion, defensa, facciones[defensa.bando].color)}
		var nodo: Node3D = _hechas[defensa.id].nodo
		nodo.visible = defensa.la_conoce(ControlOrdenes.BANDO)
		nodo.scale.y = lerpf(ALTURA_INICIAL, 1.0, defensa.avance())
	_mostrar_planeadas(simulacion)


## Los restos se quedan con el modelo que ya estaba en el campo, como lo dejó el último tiro.
func recibir(id_restos: int, modelo: ModeloUnidad) -> void:
	if modelo:
		_recibidos[id_restos] = modelo


func _crear_restos(restos: Defensa, color: Color) -> Node3D:
	var modelo: ModeloVehiculo = _recibidos.get(restos.id)
	_recibidos.erase(restos.id)
	if modelo:
		modelo.reparent(self, false)
		modelo.brillar()
	else:
		# De una partida cargada.
		modelo = restos.vehiculo.modelo.instantiate()
		add_child(modelo)
		modelo.pintar(color)
	modelo.position = Vector3(restos.lugar.x, 0.0, restos.lugar.y)
	modelo.rotation.y = atan2(-restos.rumbo.x, -restos.rumbo.y)
	modelo.caer()
	return modelo


## Un tanque les pasó encima, los deshizo un explosivo o los desarmaron.
func _aplastar(modelo: ModeloVehiculo) -> void:
	var fin := create_tween()
	fin.tween_property(modelo, ^"scale:y", 0.12, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fin.tween_property(modelo, ^"position:y", -0.5, 1.6)
	fin.tween_callback(modelo.queue_free)


func nodo_de(id: int) -> Node3D:
	return _hechas[id].nodo if _hechas.has(id) else null


func planeadas_visibles() -> int:
	return _planeadas.filter(func(caja: MeshInstance3D) -> bool: return caja.visible).size()


## Los tramos que se van a poner y si cada uno se puede.
func mostrar_siluetas(zonas: Array[Rect2i], permitidas: Array[bool]) -> void:
	while _siluetas.size() < zonas.size():
		_siluetas.append(_crear_caja(VistaEdificios.COLOR_PERMITIDO))
		add_child(_siluetas[-1])
	for i in _siluetas.size():
		if i >= zonas.size():
			_siluetas[i].hide()
			continue
		_ajustar(_siluetas[i], zonas[i])
		(_siluetas[i].mesh as BoxMesh).material.albedo_color = \
			VistaEdificios.COLOR_PERMITIDO if permitidas[i] else VistaEdificios.COLOR_IMPEDIDO


func ocultar_silueta() -> void:
	mostrar_siluetas([], [])


func siluetas_visibles() -> int:
	return _siluetas.filter(func(caja: MeshInstance3D) -> bool: return caja.visible).size()


func silueta_visible() -> bool:
	return siluetas_visibles() > 0


## Lo que los ingenieros del jugador tienen pendiente y aún no empiezan.
func _mostrar_planeadas(simulacion: Simulacion) -> void:
	var zonas: Dictionary[Rect2i, bool] = {}
	for unidad in simulacion.unidades:
		if unidad.bando != ControlOrdenes.BANDO or not Ingenieria.es_ingeniero(unidad.datos):
			continue
		for tarea: Tarea in [unidad.tarea] + unidad.pendientes:
			if tarea and tarea.tipo == Orden.Tipo.FORTIFICAR:
				var datos := unidad.datos.defensas[tarea.objetivo / 2]
				var zona := Ingenieria.zona_de(datos, tarea.objetivo % 2 == 1, tarea.destino)
				if simulacion.ingenieria.igual(simulacion, datos, unidad.bando, zona) == null:
					zonas[zona] = true
	while _planeadas.size() < zonas.size():
		_planeadas.append(_crear_caja(PLANEADA))
		add_child(_planeadas[-1])
	var i := 0
	for zona in zonas:
		_ajustar(_planeadas[i], zona)
		i += 1
	for sobra in range(i, _planeadas.size()):
		_planeadas[sobra].hide()


func _crear(simulacion: Simulacion, defensa: Defensa, color: Color) -> Node3D:
	var nodo := Node3D.new()
	var datos := defensa.datos
	var vertical := defensa.zona.size.y > defensa.zona.size.x
	var giro := PI / 2.0 if vertical else 0.0
	if _se_une(datos):
		_cavar(nodo, defensa, _propias(simulacion, defensa), color)
		add_child(nodo)
		return nodo
	_repetir(nodo, datos.pieza, defensa.cargas if datos.es_mina() else defensa.celdas(), giro, color)
	if Figuras.tiene(PiezasMapa.FIGURAS, datos.pieza + "_punta"):
		# Vertical, el lado +X de la pieza queda hacia -Y del mapa.
		var celdas := defensa.celdas()
		_repetir(nodo, datos.pieza + "_punta", [celdas[0]], giro + (0.0 if vertical else PI), color)
		_repetir(nodo, datos.pieza + "_punta", [celdas[-1]], giro + (PI if vertical else 0.0), color)
	add_child(nodo)
	return nodo


## Si es de las que se cavan y se unen con las que tocan.
static func _se_une(datos: DatosDefensa) -> bool:
	return Figuras.tiene(PiezasMapa.FIGURAS, datos.pieza + "_fondo")


## Si en esa celda sigue la misma excavación.
func _sigue(defensa: Defensa, celda: Vector2i) -> bool:
	return _zanjas[defensa.bando].get(celda, "") == defensa.datos.pieza


## Donde se cruzan dos trincheras solo la dibuja una.
static func _propias(simulacion: Simulacion, defensa: Defensa) -> Array[Vector2i]:
	return defensa.celdas().filter(func(c: Vector2i) -> bool: return simulacion.ingenieria.en_celda(c) == defensa)


## Por cada celda, un bit por lado hacia el que sigue la trinchera. Empieza por cuáles son.
func _lados(simulacion: Simulacion, defensa: Defensa) -> int:
	var suma := 1
	for celda in defensa.celdas():
		suma = suma * 2 + int(simulacion.ingenieria.en_celda(celda) == defensa)
	for celda in _propias(simulacion, defensa):
		for lado in 4:
			suma = suma * 2 + int(_sigue(defensa, celda + MapaSim.LADOS[lado]))
	return suma


## El fondo, los lados que no siguen y las esquinas de afuera.
func _cavar(nodo: Node3D, defensa: Defensa, celdas: Array[Vector2i], color: Color) -> void:
	if celdas.is_empty():
		return
	# LADOS va a la derecha, abajo, a la izquierda y arriba; la pieza trae su lado hacia +Z, que es abajo.
	const GIROS: Array[float] = [PI / 2.0, 0.0, -PI / 2.0, PI]
	_repetir(nodo, defensa.datos.pieza + "_fondo", celdas, 0.0, color)
	for lado in 4:
		var cerradas: Array[Vector2i] = []
		var esquinas: Array[Vector2i] = []
		for celda in celdas:
			if _sigue(defensa, celda + MapaSim.LADOS[lado]):
				continue
			cerradas.append(celda)
			if not _sigue(defensa, celda + MapaSim.LADOS[(lado + 3) % 4]):
				esquinas.append(celda)
		if cerradas:
			_repetir(nodo, defensa.datos.pieza + "_lado", cerradas, GIROS[lado], color)
		if esquinas:
			_repetir(nodo, defensa.datos.pieza + "_esquina", esquinas, GIROS[lado], color)


func _repetir(padre: Node3D, pieza: String, celdas: Array[Vector2i], giro: float, color: Color) -> void:
	var grupo := MultiMesh.new()
	grupo.transform_format = MultiMesh.TRANSFORM_3D
	grupo.mesh = Figuras.malla(PiezasMapa.FIGURAS, pieza, color)
	grupo.instance_count = celdas.size()
	for i in celdas.size():
		grupo.set_instance_transform(i, Transform3D(Basis(Vector3.UP, giro),
			Vector3(celdas[i].x + 0.5, 0.0, celdas[i].y + 0.5)))
	var nodo := MultiMeshInstance3D.new()
	nodo.multimesh = grupo
	padre.add_child(nodo)


func _ajustar(caja: MeshInstance3D, zona: Rect2i) -> void:
	(caja.mesh as BoxMesh).size = Vector3(zona.size.x, ALTO_SILUETA, zona.size.y)
	var centro := Rect2(zona).get_center()
	caja.position = Vector3(centro.x, 0.05 + ALTO_SILUETA / 2.0, centro.y)
	caja.show()


static func _crear_caja(color: Color) -> MeshInstance3D:
	var malla := BoxMesh.new()
	malla.material = VistaEdificios._translucido(color)
	var caja := MeshInstance3D.new()
	caja.mesh = malla
	caja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	caja.hide()
	return caja
