class_name VistaDestrozos
extends Node3D
## Lo que Destrozos rompe: esconde el muro o el árbol que estaba en pie, deja el
## cascajo o el tronco, y pone pedazos en el agua donde había un puente. Solo lee.

const DURACION_CAIDA := 1.1
const ACOSTADO := deg_to_rad(86.0)
## Lo que queda de grueso de un tronco que aplastó un vehículo.
const APLASTADO := 0.22
const PEDAZOS_DE_PUENTE := 3
## Una de cada tantas celdas de un puente dañado enseña los daños.
const CELDAS_POR_DANO := 5

var _vistos := 0
## De cada celda en pie: [pieza, sitio, tinte, grupo, lugar en el grupo].
var _en_pie: Dictionary[Vector2i, Array] = {}
## El árbol caído de cada celda, y cuántas roturas ya se dibujaron.
var _caidos: Dictionary[Vector2i, Node3D] = {}
var _hechas := 0
## Los que están cayendo: {nodo, eje, edad}.
var _cayendo: Array[Dictionary] = []
var _estados: Array[Puente.Estado] = []
var _restos: Dictionary[int, Node3D] = {}
var _suelo: VistaMapa


## "en_pie" son los muros y árboles del mapa, como los puso VistaMapa.
func preparar(suelo: VistaMapa, en_pie: Dictionary[Vector2i, Array]) -> void:
	_suelo = suelo
	_en_pie = en_pie


## Sin "animar", todo aparece ya caído: así se abre una partida guardada.
func actualizar(simulacion: Simulacion, animar := true, delta := 0.0) -> void:
	_mover_caidas(delta)
	for i in simulacion.puentes.size():
		_dibujar_puente(i, simulacion.puentes[i])
	var destrozos := simulacion.destrozos
	if destrozos.cambios == _vistos and destrozos.rotas.size() == _hechas:
		return
	_vistos = destrozos.cambios
	while _hechas < destrozos.rotas.size():
		_romper(destrozos.rotas[_hechas], animar)
		_hechas += 1
	for rota in destrozos.rotas:
		var nodo: Node3D = _caidos.get(rota.celda)
		if rota.aplastado and nodo:
			_caidos.erase(rota.celda)
			_cayendo = _cayendo.filter(func(c: Dictionary) -> bool: return c.nodo != nodo)
			_acostar(nodo, rota.hacia, 1.0)
			nodo.basis = Basis.from_scale(Vector3(1.0, APLASTADO, 1.0)) * nodo.basis


func caidos() -> int:
	return _caidos.size()


func restos_de(puente: int) -> Node3D:
	return _restos.get(puente)


func _romper(rota: Dictionary, animar: bool) -> void:
	var copia: Array = _en_pie.get(rota.celda, [])
	if copia.is_empty():
		return
	_en_pie.erase(rota.celda)
	var sitio: Transform3D = copia[1]
	PiezasMapa.esconder(copia[3], copia[4])
	var piezas := PiezasMapa.new()
	if rota.era != MapaSim.Celda.ARBOL:
		var pieza := "sacos_rotos" if rota.era == MapaSim.Celda.MURO_BAJO else "muro_caido"
		piezas.poner(pieza, sitio)
		piezas.volcar(self)
		return
	piezas.poner("tocon", sitio)
	piezas.volcar(self)
	# El árbol cuelga de un nodo en su pie: girarlo lo acuesta.
	var nodo := Node3D.new()
	nodo.position = sitio.origin + Vector3.UP * 0.2
	add_child(nodo)
	piezas.poner(copia[0], Transform3D(sitio.basis, Vector3(0.0, -0.1, 0.0)), copia[2])
	piezas.volcar(nodo)
	_caidos[rota.celda] = nodo
	if animar:
		_cayendo.append({nodo = nodo, hacia = rota.hacia, edad = 0.0})
	else:
		_acostar(nodo, rota.hacia, 1.0)


func _mover_caidas(delta: float) -> void:
	for caida in _cayendo:
		caida.edad += delta
		# Empieza despacio y acaba de golpe, como un árbol.
		_acostar(caida.nodo, caida.hacia, minf(caida.edad / DURACION_CAIDA, 1.0) ** 3)
	_cayendo = _cayendo.filter(func(c: Dictionary) -> bool: return c.edad < DURACION_CAIDA)


func _acostar(nodo: Node3D, hacia: Vector2i, parte: float) -> void:
	nodo.basis = Basis(Vector3(hacia.y, 0.0, -hacia.x), ACOSTADO * parte)


func _dibujar_puente(indice: int, puente: Puente) -> void:
	if indice == _estados.size():
		_estados.append(Puente.Estado.ENTERO)
	var estado := puente.estado()
	if estado == _estados[indice]:
		return
	_estados[indice] = estado
	if _restos.has(indice):
		_restos[indice].queue_free()
		_restos.erase(indice)
	_suelo.pintar(puente.celdas, VistaMapa.VADO if estado == Puente.Estado.CAIDO else VistaMapa.PUENTE)
	if estado == Puente.Estado.ENTERO:
		return
	var nodo := Node3D.new()
	add_child(nodo)
	_restos[indice] = nodo
	var piezas := PiezasMapa.new()
	for celda in puente.celdas:
		var suerte := VistaCasas.variante_de(celda)
		var giro := Basis(Vector3.UP, (suerte % 100) / 100.0 * 1.2 - 0.6)
		var sitio := Vector3(celda.x + 0.5, 0.0, celda.y + 0.5)
		if estado == Puente.Estado.CAIDO:
			# Cada tramo mide casi dos metros: uno por celda taparía toda el agua.
			if (celda.x + celda.y * 2) % 4 != 0:
				continue
			piezas.poner("puente_pedazo_%d" % (suerte / 100 % PEDAZOS_DE_PUENTE), Transform3D(giro, sitio))
		elif suerte / 100 % CELDAS_POR_DANO == 0:
			piezas.poner("tablas_rotas", Transform3D(giro, sitio))
	piezas.volcar(nodo)
