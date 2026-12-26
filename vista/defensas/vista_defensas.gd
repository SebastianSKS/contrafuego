class_name VistaDefensas
extends Node3D
## Dibuja costales, alambre, minas y trincheras, y la silueta de lo que se va a
## poner. Lo del rival solo aparece cuando el jugador ya lo descubrió.

const PLANEADA := Color(0.55, 0.8, 1.0, 0.3)
const ALTURA_INICIAL := 0.15
const ALTO_SILUETA := 0.7

## Por id: {nodo, cargas}.
var _hechas: Dictionary[int, Dictionary] = {}
## Una caja translúcida por cada defensa planeada y otra para la que se coloca.
var _planeadas: Array[MeshInstance3D] = []
var _silueta := _crear_caja(VistaEdificios.COLOR_PERMITIDO)


func _ready() -> void:
	add_child(_silueta)


func actualizar(simulacion: Simulacion, facciones: Array[DatosFaccion]) -> void:
	for id: int in _hechas.keys():
		if simulacion.defensa(id) == null:
			_hechas[id].nodo.queue_free()
			_hechas.erase(id)
	for defensa in simulacion.defensas:
		# Las minas que van estallando se quitan una por una.
		if _hechas.has(defensa.id) and _hechas[defensa.id].cargas != defensa.cargas.size():
			_hechas[defensa.id].nodo.queue_free()
			_hechas.erase(defensa.id)
		if not _hechas.has(defensa.id):
			_hechas[defensa.id] = {nodo = _crear(defensa, facciones[defensa.bando].color), cargas = defensa.cargas.size()}
		var nodo: Node3D = _hechas[defensa.id].nodo
		nodo.visible = defensa.la_conoce(ControlOrdenes.BANDO)
		nodo.scale.y = lerpf(ALTURA_INICIAL, 1.0, defensa.avance())
	_mostrar_planeadas(simulacion)


func nodo_de(id: int) -> Node3D:
	return _hechas[id].nodo if _hechas.has(id) else null


func planeadas_visibles() -> int:
	return _planeadas.filter(func(caja: MeshInstance3D) -> bool: return caja.visible).size()


func mostrar_silueta(zona: Rect2i, permitido: bool) -> void:
	_ajustar(_silueta, zona)
	(_silueta.mesh as BoxMesh).material.albedo_color = \
		VistaEdificios.COLOR_PERMITIDO if permitido else VistaEdificios.COLOR_IMPEDIDO


func ocultar_silueta() -> void:
	_silueta.hide()


func silueta_visible() -> bool:
	return _silueta.visible


## Lo que los ingenieros del jugador tienen pendiente y aún no empiezan.
func _mostrar_planeadas(simulacion: Simulacion) -> void:
	var zonas: Dictionary[Rect2i, bool] = {}
	for unidad in simulacion.unidades:
		if unidad.bando != ControlOrdenes.BANDO or not Ingenieria.es_ingeniero(unidad.datos):
			continue
		for tarea: Tarea in [unidad.tarea] + unidad.pendientes:
			if tarea and tarea.tipo == Orden.Tipo.FORTIFICAR:
				var zona := Ingenieria.zona_de(unidad.datos.defensas[tarea.objetivo / 2], tarea.objetivo % 2 == 1, tarea.destino)
				var ya := simulacion.ingenieria.en_celda(zona.position)
				if ya == null or ya.zona != zona:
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


func _crear(defensa: Defensa, color: Color) -> Node3D:
	var nodo := Node3D.new()
	var datos := defensa.datos
	var vertical := defensa.zona.size.y > defensa.zona.size.x
	var giro := PI / 2.0 if vertical else 0.0
	_repetir(nodo, datos.pieza, defensa.cargas if datos.es_mina() else defensa.celdas(), giro, color)
	if datos.zanja:
		# Vertical, el lado +X de la pieza queda hacia -Y del mapa.
		var celdas := defensa.celdas()
		_repetir(nodo, datos.pieza + "_punta", [celdas[0]], giro + (0.0 if vertical else PI), color)
		_repetir(nodo, datos.pieza + "_punta", [celdas[-1]], giro + (PI if vertical else 0.0), color)
	add_child(nodo)
	return nodo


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
