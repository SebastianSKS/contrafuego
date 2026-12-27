class_name VistaCasas
extends Node3D
## Las casas del pueblo: enteras, destrozadas o hechas escombro. Las enteras se
## dibujan todas juntas; al dañarse, una casa se esconde de ahí y pasa a tener
## su propio nodo. Todo sale de su posición: se ve igual cada vez que se abre.

const COLORES_FACHADA: Array[Color] = [Color("b98a86"), Color("c2a566"), Color("cdc4ae"), Color("8699a3"),
	Color("a5695a"), Color("8f9a7c"), Color("a39a9e"), Color("c4b89d")]
const COLORES_GUARDAPOLVO: Array[Color] = [Color("74433b"), Color("4b5a66"), Color("5f5344"), Color("56603f")]
const COLORES_POSTIGO: Array[Color] = [Color("5c7a86"), Color("7a4a3a"), Color("5f7350")]
## Cemento pelón e impermeabilizante rojo o blanco, ya gastados.
const COLORES_AZOTEA: Array[Color] = [Color("8d877b"), Color("8a6356"), Color("a39e92"), Color("7b756a")]
const COLOR_INTERIOR := Color("8f8574")
const COLOR_LOSA := Color("6f6b62")
## Cada bando tiene sus marcas, y llenan el lado de la ciudad más cercano a su base.
const MARCAS_DE_BANDO: Array[String] = ["litoral", "interior"]
## Familias de marcas y cuántas trae cada una. Las piezas son "comercio_<familia>_<número>".
const MARCAS: Dictionary[String, int] = {"litoral": 4, "interior": 4, "chusco": 17}
## Los carteles pegados en las paredes, en todas las ciudades: "afiche_<número>".
const AFICHES := 3
## Las que además tienen "anuncio_...", para las azoteas de los departamentos, y
## "barda_..._<tramo>", para los muros altos.
const CON_ANUNCIOS: Array[String] = ["chusco"]
const ALTURA_PISO := 2.9
const PISOS_DEPARTAMENTOS := Casa.PISOS_DEPARTAMENTOS
const COLORES_BODEGA: Array[Color] = [Color("7f8d92"), Color("a59c86"), Color("6f7f74"), Color("8a6a58")]
const COLORES_TECHO_BODEGA: Array[Color] = [Color("8c8f8e"), Color("7c6a5c"), Color("6d7f86")]
const HOLLIN := 0.24
## Al abrir una casa se le quita todo desde el borde de las ventanas para arriba.
const ALTO_ABIERTA := 1.08
const GRUESO_MURO := 0.26
const ALTO_PISO := 0.1
## Metros de cada cuarto, y lo que mide el paso de uno a otro.
const LARGO_CUARTO := 4.0
const PASO := 1.1
## De la ventana hacia adentro, donde se para quien se asoma.
const ADENTRO := 0.62
## Lo que hay en cada cuarto: [pieza, corrido hacia lo ancho]. Contra el muro que lo divide.
const CUARTOS: Array[Array] = [
	[["mueble_sillon", -0.9], ["mueble_altar", 1.0]], [["mueble_estufa", -0.9], ["mueble_refri", 0.75]],
	[["mueble_cama", 0.0]], [["mueble_tele", -0.5], ["mueble_ropero", 1.1]]]
const COLOR_CONCRETO := Color("7f7b72")
## Parte del largo de la casa que ya se vino abajo cuando está dañada.
const PARTE_CAIDA := 0.4
const DURACION_DERRUMBE := 1.3

var _casas: Array[Rect2i] = []
var _marcas_de: Array[String] = []
var _estados: Array[Casa.Estado] = []
## Dónde quedaron las piezas de cada casa entera: pieza -> [primera, cuántas].
var _lugares: Array[Dictionary] = []
## De cada pieza, dónde quedó cada copia: [grupo, lugar en el grupo].
var _copias: Dictionary[String, Array] = {}
## Las que ahora se ven por dentro, por su lugar en la lista: el nodo de su interior.
var _abiertas: Dictionary[int, Node3D] = {}
## Los id de esas casas. Lo consulta quien dibuja a los soldados.
static var _ids_abiertas: Dictionary[int, bool] = {}
## Los costales de cada casa fortificada.
var _refuerzos: Dictionary[int, Node3D] = {}
## El nodo propio de cada casa dañada o caída.
var _nodos: Dictionary[int, Node3D] = {}


## Variación fija por posición.
static func variante_de(celda: Vector2i) -> int:
	return Casa.variante_de(celda)


static func altura_de(zona: Rect2i) -> float:
	return _pisos_de(zona) * ALTURA_PISO + 0.3


static func es_bodega(zona: Rect2i) -> bool:
	return Casa.es_bodega(zona)


static func _color_de(zona: Rect2i) -> Color:
	var colores := COLORES_BODEGA if es_bodega(zona) else COLORES_FACHADA
	return colores[variante_de(zona.position) / 11 % colores.size()]


static func _pisos_de(zona: Rect2i) -> int:
	return Casa.pisos_de(zona)


## El bando cuya base queda más cerca.
static func lado_de(mapa: MapaSim, zona: Rect2i) -> int:
	var centro := zona.get_center()
	return int(centro.distance_squared_to(mapa.inicio_enemigo) < centro.distance_squared_to(mapa.inicio_jugador))


## Con una familia de marcas, toda la ciudad lleva esas y no las de cada bando.
func preparar(mapa: MapaSim, familia := "") -> void:
	_ids_abiertas.clear()
	_casas = mapa.casas
	var piezas := PiezasMapa.new()
	for zona in _casas:
		var antes := piezas.cuentas()
		_marcas_de.append(familia if familia else MARCAS_DE_BANDO[lado_de(mapa, zona)])
		_estados.append(Casa.Estado.ENTERA)
		_levantar(piezas, zona, _marcas_de[-1], false)
		var suyas := {}
		var ahora := piezas.cuentas()
		for pieza in ahora:
			var primera: int = antes.get(pieza, 0)
			if ahora[pieza] > primera:
				suyas[pieza] = [primera, ahora[pieza] - primera]
		_lugares.append(suyas)
	_copias = piezas.volcar(self)


## Cambia el aspecto de las que cambiaron de estado. Devuelve las que cayeron.
## Sin "animar" aparecen ya caídas, como al cargar una partida.
func actualizar(casas: Array[Casa], animar := true) -> Array[Casa]:
	var caidas: Array[Casa] = []
	for i in casas.size():
		var estado := casas[i].estado()
		if casas[i].obra > 0.0 or _refuerzos.has(i):
			_reforzar(i, casas[i])
		if estado == _estados[i]:
			continue
		if _abiertas.has(i):
			_cerrar(i, casas[i])
		if _estados[i] == Casa.Estado.ENTERA:
			_esconder_entera(i)
		_estados[i] = estado
		var anterior: Node3D = _nodos.get(i)
		_nodos[i] = _crear_nodo(i, estado)
		if estado == Casa.Estado.ESCOMBRO:
			caidas.append(casas[i])
			if animar:
				# De un golpe pudo pasar de entera a caída: se derrumba ya destrozada.
				_derrumbar(anterior if anterior else _crear_nodo(i, Casa.Estado.DANADA), _nodos[i], i)
				continue
		if anterior:
			anterior.queue_free()
	return caidas


## Costales al pie de cada ventana y en la orilla de la azotea. Suben con la obra.
func _reforzar(indice: int, casa: Casa) -> void:
	if casa.vida <= 0.0:
		if _refuerzos.has(indice):
			_refuerzos[indice].queue_free()
			_refuerzos.erase(indice)
		return
	if not _refuerzos.has(indice):
		var piezas := PiezasMapa.new()
		for ventana in casa.ventanas():
			var afuera := casa.hacia_afuera(ventana)
			var giro := Basis(Vector3.UP, atan2(afuera.x, afuera.y))
			var al_pie := ventana + afuera * 0.35
			for corrido: float in [-0.5, 0.5]:
				var lugar := al_pie + afuera.orthogonal() * corrido
				piezas.poner("costales", Transform3D(giro, Vector3(lugar.x, 0.0, lugar.y)))
		_refuerzos[indice] = Node3D.new()
		add_child(_refuerzos[indice])
		piezas.volcar(_refuerzos[indice])
	_refuerzos[indice].scale.y = clampf(casa.obra / Casa.TICKS_OBRA, 0.1, 1.0)


func refuerzo_de(indice: int) -> Node3D:
	return _refuerzos.get(indice)


func nodo_de(indice: int) -> Node3D:
	return _nodos.get(indice)


## Deja abiertas esas casas y cierra las demás.
func abrir(casas: Array[Casa], cuales: Array[Casa]) -> void:
	for i: int in _abiertas.keys():
		if not cuales.has(casas[i]):
			_cerrar(i, casas[i])
	for casa in cuales:
		var i := Casa.PRIMER_ID - casa.id
		if _abiertas.has(i) or casa.vida <= 0.0 or casa.estado() != _estados[i] or _estados[i] == Casa.Estado.ESCOMBRO:
			continue
		if _estados[i] == Casa.Estado.ENTERA:
			_esconder_entera(i)
		else:
			_nodos[i].hide()
		var piezas := PiezasMapa.new()
		_interior(piezas, casa, _estados[i] == Casa.Estado.DANADA)
		var nodo := Node3D.new()
		add_child(nodo)
		piezas.volcar(nodo)
		_abiertas[i] = nodo
		_ids_abiertas[casa.id] = true


static func esta_abierta(id: int) -> bool:
	return _ids_abiertas.has(id)


func _cerrar(indice: int, casa: Casa) -> void:
	_abiertas[indice].queue_free()
	_abiertas.erase(indice)
	_ids_abiertas.erase(casa.id)
	if _estados[indice] == Casa.Estado.ENTERA:
		_mostrar_entera(indice)
	else:
		_nodos[indice].show()


## Vuelve a poner sus piezas donde estaban: se calculan otra vez, siempre salen iguales.
func _mostrar_entera(indice: int) -> void:
	var piezas := PiezasMapa.new()
	_levantar(piezas, _casas[indice], _marcas_de[indice], false)
	for pieza: String in _lugares[indice]:
		var lugar: Array = _lugares[indice][pieza]
		var sitios := piezas.copias_de(pieza)
		for i: int in lugar[1]:
			var copia: Array = _copias[pieza][lugar[0] + i]
			copia[0].set_instance_transform(copia[1], sitios[i][0])


## La casa cortada bajo las ventanas: muros, piso, divisiones y muebles.
func _interior(piezas: PiezasMapa, casa: Casa, danada: bool) -> void:
	var zona := casa.zona
	var variante := variante_de(zona.position)
	var fachada := _color_de(zona).darkened(HOLLIN if danada else 0.0)
	var bodega := es_bodega(zona)
	for lado in 4:
		var ancho := _ancho_de(zona, lado)
		var entrada := ancho == maxi(zona.size.x, zona.size.y)
		var puerta := Casa.corrido(ancho, ancho / 4)
		# En las esquinas se enciman dos muros: los de los lados cortos van por dentro.
		var tramos: Array[Vector2] = [Vector2(-ancho / 2.0, ancho / 2.0)]
		if entrada:
			tramos = [Vector2(-ancho / 2.0, puerta - 0.7), Vector2(puerta + 0.7, ancho / 2.0)]
		for tramo in tramos:
			piezas.poner("casa_muro", _muro_en(zona, lado, tramo, ALTO_ABIERTA), fachada)
			piezas.poner("casa_muro", _muro_en(zona, lado, tramo, ALTO_ABIERTA + 0.05, -0.05), COLOR_LOSA)
	var piso := Rect2(zona).grow(-0.1)
	if bodega:
		piezas.poner("casa_muro", _estirado(piso, 0.0, ALTO_PISO), COLOR_CONCRETO)
		_muebles_de_bodega(piezas, zona, variante)
	else:
		var pieza := "piso_mosaico" if variante / 29 % 2 else "piso_mosaico_verde"
		for y in zona.size.y:
			for x in zona.size.x:
				piezas.poner(pieza, Transform3D(Basis(), Vector3(zona.position.x + x + 0.5, 0.0, zona.position.y + y + 0.5)))
		_cuartos(piezas, zona, variante)
	if danada:
		_montones(piezas, Rect2(_parte_caida(zona, variante)).grow(-0.7), ALTO_PISO, 0.7)


## Un pedazo de muro exterior, de "tramo.x" a "tramo.y" metros del centro de esa cara.
static func _muro_en(zona: Rect2i, lado: int, tramo: Vector2, alto: float, mas_delgado := 0.0) -> Transform3D:
	var sitio := _en_pared(zona, lado, (tramo.x + tramo.y) / 2.0)
	var grueso := GRUESO_MURO + mas_delgado * 2.0
	return sitio.translated_local(Vector3(0.0, 0.0, -GRUESO_MURO / 2.0)).scaled_local(Vector3(tramo.y - tramo.x, alto, grueso))


## Divisiones a lo ancho, con un paso en cada una, y los muebles contra ellas: junto a
## las ventanas no se pone nada, porque ahí van los soldados.
func _cuartos(piezas: PiezasMapa, zona: Rect2i, variante: int) -> void:
	var a_lo_ancho := zona.size.x >= zona.size.y
	var largo := float(maxi(zona.size.x, zona.size.y))
	var corto := float(mini(zona.size.x, zona.size.y))
	var centro := Rect2(zona).get_center()
	var eje := Transform3D(Basis(Vector3.UP, PI / 2.0 if a_lo_ancho else 0.0), Vector3(centro.x, 0.0, centro.y))
	var cuantos := maxi(roundi(largo / LARGO_CUARTO), 2)
	for i in cuantos:
		var fondo := -largo / 2.0 + largo * i / cuantos
		var lado := 1.0 if (variante / 41 + i) % 2 else -1.0
		var orilla := corto / 2.0 - GRUESO_MURO
		if i > 0:
			# El paso va pegado a una orilla.
			var desde := -orilla if lado > 0.0 else -orilla + PASO
			var hasta := orilla - PASO if lado > 0.0 else orilla
			piezas.poner("casa_muro", (eje * Transform3D(Basis(), Vector3((desde + hasta) / 2.0, 0.0, fondo))) \
				.scaled_local(Vector3(hasta - desde, ALTO_ABIERTA, 0.14)), COLOR_INTERIOR)
		else:
			# Contra el muro de afuera están las ventanas: ahí va la mesa, separada.
			piezas.poner("mueble_mesa", eje * Transform3D(Basis(Vector3.UP, variante % 6), Vector3(0.0, ALTO_PISO, fondo + largo / cuantos * 0.55)))
			continue
		for mueble: Array in CUARTOS[(variante / 47 + i) % CUARTOS.size()]:
			var corrido: float = clampf(mueble[1], 1.0 - orilla, orilla - 1.0) - lado * PASO / 3.0
			piezas.poner(mueble[0], eje * Transform3D(Basis(), Vector3(corrido, ALTO_PISO, fondo + 0.08)))


func _muebles_de_bodega(piezas: PiezasMapa, zona: Rect2i, variante: int) -> void:
	for y in range(2, zona.size.y - 2, 3):
		for x in range(2, zona.size.x - 3, 4):
			var suerte := absi(hash([variante, x, y])) % 100
			var pieza := "bodega_anaquel" if suerte < 35 else "bodega_tarima" if suerte < 70 else "bodega_tambos" if suerte < 82 else ""
			if pieza:
				piezas.poner(pieza, Transform3D(Basis(Vector3.UP, 0.0 if pieza == "bodega_anaquel" else suerte / 20.0),
					Vector3(zona.position.x + x + 1.5, ALTO_PISO, zona.position.y + y + 1.0)))


func _esconder_entera(indice: int) -> void:
	for pieza: String in _lugares[indice]:
		var lugar: Array = _lugares[indice][pieza]
		for i in range(lugar[0], lugar[0] + lugar[1]):
			PiezasMapa.esconder(_copias[pieza][i][0], _copias[pieza][i][1])


func _crear_nodo(indice: int, estado: Casa.Estado) -> Node3D:
	var nodo := Node3D.new()
	var piezas := PiezasMapa.new()
	if estado == Casa.Estado.ESCOMBRO:
		_escombro(piezas, _casas[indice])
	else:
		_levantar(piezas, _casas[indice], _marcas_de[indice], true)
	add_child(nodo)
	piezas.volcar(nodo)
	return nodo


## La casa se hunde y se ladea mientras asoma el escombro.
func _derrumbar(vieja: Node3D, escombro: Node3D, indice: int) -> void:
	var altura := altura_de(_casas[indice])
	var centro := Rect2(_casas[indice]).get_center()
	var ladeo := 0.1 if variante_de(_casas[indice].position) % 2 else -0.1
	escombro.position.y = -1.3
	var caida := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	caida.tween_method(func(avance: float) -> void:
		# Gira alrededor del centro de la casa y no del origen del mapa.
		var giro := Basis(Vector3(0.6, 0.0, 1.0).normalized(), ladeo * avance)
		var eje := Vector3(centro.x, 0.0, centro.y)
		vieja.transform = Transform3D(giro, eje - giro * eje + Vector3.DOWN * (altura + 1.5) * avance),
		0.0, 1.0, DURACION_DERRUMBE)
	caida.tween_property(escombro, ^"position:y", 0.0, DURACION_DERRUMBE * 0.6).set_delay(DURACION_DERRUMBE * 0.4)
	caida.chain().tween_callback(vieja.queue_free)


## Casas de pueblo con las marcas de la guerra. A la dañada se le vino abajo un extremo.
func _levantar(piezas: PiezasMapa, zona: Rect2i, marcas: String, danada: bool) -> void:
	var variante := variante_de(zona.position)
	var pisos := _pisos_de(zona)
	var altura := altura_de(zona)
	var fachada := _color_de(zona)
	var zocalo := COLORES_GUARDAPOLVO[variante / 5 % COLORES_GUARDAPOLVO.size()]
	var en_pie := zona
	var caido := Rect2i()
	var alto_caido := altura
	if danada:
		fachada = fachada.darkened(HOLLIN)
		zocalo = zocalo.darkened(HOLLIN)
		caido = _parte_caida(zona, variante)
		en_pie = _sin_parte(zona, caido)
		alto_caido = (pisos - 1) * ALTURA_PISO + 0.9
		_parte_rota(piezas, zona, en_pie, caido, alto_caido, altura, fachada)
	piezas.poner("casa_muro", _estirado(Rect2(en_pie), 0.0, altura), fachada)
	# El guardapolvo: la franja baja pintada de otro color.
	piezas.poner("casa_zocalo", _estirado(Rect2(zona).grow(0.05), 0.0, minf(0.95, alto_caido)), zocalo)
	if es_bodega(zona):
		_naves(piezas, zona, altura, fachada, Rect2(caido), alto_caido)
		_techo_de_nave(piezas, en_pie, altura, fachada, variante)
		return
	_fachadas(piezas, zona, pisos, variante, marcas, Rect2(caido), alto_caido)
	if not Casa.techo_plano(zona):
		_techo(piezas, en_pie, altura, fachada, variante)
	else:
		_azotea(piezas, en_pie, altura, fachada, variante)
		if pisos == PISOS_DEPARTAMENTOS and marcas in CON_ANUNCIOS and not danada and variante / 19 % 3 != 0:
			# En la orilla: el centro es de los boquetes.
			var sitio := Rect2(zona).get_center()
			if zona.size.x > zona.size.y:
				sitio.y = zona.end.y - 1.4
			else:
				sitio.x = zona.end.x - 1.4
			piezas.poner("anuncio_%s_%d" % [marcas, variante / 23 % MARCAS[marcas] + 1], Transform3D(
				Basis(Vector3.UP, 0.0 if zona.size.x > zona.size.y else PI / 2.0), Vector3(sitio.x, altura, sitio.y)))


static func _parte_caida(zona: Rect2i, variante: int) -> Rect2i:
	var a_lo_ancho := zona.size.x >= zona.size.y
	var largo := roundi(maxi(zona.size.x, zona.size.y) * PARTE_CAIDA)
	var tamano := Vector2i(largo, zona.size.y) if a_lo_ancho else Vector2i(zona.size.x, largo)
	# Al principio o al final de la casa.
	return Rect2i(zona.position if variante / 17 % 2 else zona.end - tamano, tamano)


static func _sin_parte(zona: Rect2i, parte: Rect2i) -> Rect2i:
	var resto := zona
	if parte.size.y == zona.size.y:
		resto.size.x -= parte.size.x
		if parte.position == zona.position:
			resto.position.x += parte.size.x
	else:
		resto.size.y -= parte.size.y
		if parte.position == zona.position:
			resto.position.y += parte.size.y
	return resto


## El extremo caído: lo que quedó del muro, el corte por dentro y los cascotes.
func _parte_rota(piezas: PiezasMapa, zona: Rect2i, en_pie: Rect2i, caido: Rect2i, alto: float, altura: float,
		fachada: Color) -> void:
	piezas.poner("casa_muro", _estirado(Rect2(caido), 0.0, alto), fachada)
	# Por el corte se ve el interior, con el borde de cada losa.
	var corte := Rect2(en_pie).grow(0.04).intersection(Rect2(zona).grow(-0.22))
	piezas.poner("casa_muro", _estirado(corte, 0.0, altura - 0.12), COLOR_INTERIOR)
	piezas.poner("casa_muro", _estirado(corte.grow(0.05).intersection(Rect2(zona).grow(-0.1)), altura - 0.32, 0.22), COLOR_LOSA)
	for lado in 4:
		for i in _ancho_de(zona, lado):
			var sitio := _en_pared(zona, lado, i - (_ancho_de(zona, lado) - 1) / 2.0)
			var adentro := sitio * Vector3(0.0, 0.0, -0.5)
			if not Rect2(caido).has_point(Vector2(adentro.x, adentro.z)):
				continue
			var suerte := absi(hash([zona.position, lado, i, 3])) % 100
			sitio.origin.y = alto
			piezas.poner("muro_roto_%d" % (suerte % 2 + 1), sitio.scaled_local(Vector3(1.0, 0.6 + suerte / 80.0, 1.0)), fachada)
			if suerte < 45:
				sitio.origin.y = 0.0
				piezas.poner("escombro", sitio)
	_montones(piezas, Rect2(caido).grow(-0.3), alto - 0.02, 0.85)
	var centro := Rect2(caido).get_center()
	piezas.poner("losa_caida", Transform3D(Basis(Vector3.UP, variante_de(zona.position) % 6), Vector3(centro.x, alto + 0.15, centro.y)))


## Lo que queda al final: cascajo parejo, muros a la rodilla y losas caídas.
func _escombro(piezas: PiezasMapa, zona: Rect2i) -> void:
	var variante := variante_de(zona.position)
	var fachada := _color_de(zona).darkened(HOLLIN)
	_montones(piezas, Rect2(zona).grow(-0.4), 0.0, 1.0)
	for lado in 4:
		var ancho := _ancho_de(zona, lado)
		for i in ancho:
			var suerte := absi(hash([zona.position, lado, i, 5])) % 100
			var es_esquina := i == 0 or i == ancho - 1
			var sitio := _en_pared(zona, lado, i - (ancho - 1) / 2.0)
			if es_esquina or suerte < 40:
				piezas.poner("muro_roto_%d" % (suerte % 2 + 1),
					sitio.scaled_local(Vector3(1.0, 1.15 if es_esquina else 0.45 + suerte / 80.0, 1.0)), fachada)
			elif suerte < 70:
				piezas.poner("escombro", sitio)
	for i in 3:
		var suerte := absi(hash([zona.position, i, 7]))
		var lugar := Rect2(zona).grow(-1.6)
		var punto := lugar.position + lugar.size * Vector2(suerte % 100 / 100.0, suerte / 100 % 100 / 100.0)
		piezas.poner("losa_caida" if i < 2 else "vigas_caidas",
			Transform3D(Basis(Vector3.UP, suerte % 628 / 100.0), Vector3(punto.x, 0.1, punto.y)))


## Cascajo cada dos metros, revuelto para que no se note la cuadrícula.
func _montones(piezas: PiezasMapa, zona: Rect2, base: float, tamano: float) -> void:
	var columnas := maxi(roundi(zona.size.x / 1.9), 1)
	var filas := maxi(roundi(zona.size.y / 1.9), 1)
	for y in filas:
		for x in columnas:
			var suerte := absi(hash([zona.position, x, y]))
			var punto := zona.position + zona.size * Vector2((x + 0.5) / columnas, (y + 0.5) / filas)
			var escala := tamano * (0.8 + suerte % 50 / 100.0)
			piezas.poner("cascajo_%d" % (suerte % 3 + 1), Transform3D(
				Basis(Vector3.UP, suerte / 7 % 628 / 100.0).scaled(Vector3(tamano, escala, tamano)),
				Vector3(punto.x, base, punto.y)), Color.WHITE.darkened(suerte / 50 % 12 / 100.0))


## Un hueco cada dos metros en las cuatro caras. En medio de las dos largas,
## la puerta o un comercio. En la parte caída, solo hasta donde queda muro.
func _fachadas(piezas: PiezasMapa, zona: Rect2i, pisos: int, variante: int, marcas: String, caido: Rect2,
		alto_caido: float) -> void:
	var postigo := COLORES_POSTIGO[variante / 7 % COLORES_POSTIGO.size()]
	for lado in 4:
		var ancho := _ancho_de(zona, lado)
		var es_larga := (ancho == maxi(zona.size.x, zona.size.y))
		var huecos := ancho / 2
		for piso in pisos:
			for i in huecos:
				var sitio := _en_pared(zona, lado, (i - (huecos - 1) / 2.0) * 2.0)
				var suerte := absi(hash([zona.position, lado, piso, i])) % 100
				# Lo que mide un hueco de ancho no debe asomarse a la parte caída.
				var adentro := sitio * Vector3(0.0, 0.0, -0.5)
				if caido.has_area() and (piso + 1) * ALTURA_PISO > alto_caido + 0.1 \
						and caido.grow(0.6).has_point(Vector2(adentro.x, adentro.z)):
					continue
				if piso == 0 and es_larga and i == huecos / 2:
					piezas.poner("casa_puerta" if suerte < 35 else "comercio_%s_%d" % [marcas, suerte % MARCAS[marcas] + 1], sitio)
					continue
				var al_suelo := sitio
				sitio.origin.y = piso * ALTURA_PISO + 1.75
				if suerte < 9 or (caido.has_area() and suerte > 80):
					piezas.poner("boquete", sitio)
					piezas.poner("escombro", al_suelo)
				elif suerte < 24:
					piezas.poner("ventana_tapiada", sitio)
				elif suerte < 38 or caido.has_area():
					piezas.poner("ventana_quemada", sitio)
				else:
					piezas.poner("casa_ventana", sitio)
					if piso == 0:
						piezas.poner("casa_reja", sitio)
					elif suerte < 75:
						piezas.poner("casa_postigos", sitio, postigo)
				if piso == 0 and suerte % 7 == 1 and i < huecos - 1 and not caido.has_area():
					piezas.poner("afiche_%d" % (suerte / 7 % AFICHES + 1), al_suelo.translated_local(Vector3(1.0, 1.45, 0.0)))
				elif suerte % 3 == 0 and i < huecos - 1 and not caido.has_area():
					piezas.poner("esquirlas", sitio.translated_local(Vector3(1.0, 0.5 - suerte % 7 * 0.15, 0.0)))


## Lámina en las cuatro caras, ventanas altas y un portón en medio de cada una.
func _naves(piezas: PiezasMapa, zona: Rect2i, altura: float, fachada: Color, caido: Rect2, alto_caido: float) -> void:
	for lado in 4:
		var huecos := _ancho_de(zona, lado) / 2
		for i in huecos:
			var sitio := _en_pared(zona, lado, (i - (huecos - 1) / 2.0) * 2.0)
			var suerte := absi(hash([zona.position, lado, i])) % 100
			var adentro := sitio * Vector3(0.0, 0.0, -0.5)
			var roto := caido.has_area() and caido.grow(0.6).has_point(Vector2(adentro.x, adentro.z))
			piezas.poner("bodega_lamina", sitio.scaled_local(Vector3(1.0, alto_caido if roto else altura, 1.0)), fachada)
			if roto:
				piezas.poner("escombro", sitio)
				continue
			if suerte < 12:
				piezas.poner("boquete", sitio.translated_local(Vector3(0.0, 1.9, 0.06)))
			elif suerte < 70:
				piezas.poner("bodega_ventana", sitio.translated_local(Vector3(0.0, altura - 0.9, 0.03)))
		var porton := _en_pared(zona, lado, 0.0)
		var detras := porton * Vector3(0.0, 0.0, -0.5)
		if not caido.grow(2.0).has_point(Vector2(detras.x, detras.z)):
			piezas.poner("bodega_porton", porton)


func _techo_de_nave(piezas: PiezasMapa, zona: Rect2i, altura: float, fachada: Color, variante: int) -> void:
	var largo := maxf(zona.size.x, zona.size.y)
	var corto := minf(zona.size.x, zona.size.y)
	var centro := Rect2(zona).get_center()
	var sitio := Transform3D(Basis(Vector3.UP, 0.0 if zona.size.x >= zona.size.y else PI / 2.0)
		* Basis.from_scale(Vector3(largo + 0.7, corto * 0.2, corto + 0.9)), Vector3(centro.x, altura, centro.y))
	piezas.poner("bodega_techo", sitio, COLORES_TECHO_BODEGA[variante / 7 % COLORES_TECHO_BODEGA.size()])
	piezas.poner("casa_hastial", sitio, fachada)


func _techo(piezas: PiezasMapa, zona: Rect2i, altura: float, fachada: Color, variante: int) -> void:
	var a_lo_ancho := zona.size.x > zona.size.y or (zona.size.x == zona.size.y and variante % 5 < 3)
	var largo := maxf(zona.size.x, zona.size.y)
	var corto := minf(zona.size.x, zona.size.y)
	var alto := corto * 0.3
	var centro := Rect2(zona).get_center()
	var forma := Basis(Vector3.UP, 0.0 if a_lo_ancho else PI / 2.0) \
		* Basis.from_scale(Vector3(largo + 0.7, alto, corto + 0.9))
	var sitio := Transform3D(forma, Vector3(centro.x, altura, centro.y))
	piezas.poner("casa_techo", sitio)
	piezas.poner("casa_hastial", sitio, fachada)
	var chimenea := sitio * Vector3(0.28 if variante % 2 else -0.28, 0.0, 0.2)
	piezas.poner("casa_chimenea", Transform3D(Basis(), Vector3(chimenea.x, altura + alto * 0.45, chimenea.z)))


func _azotea(piezas: PiezasMapa, zona: Rect2i, altura: float, fachada: Color, variante: int) -> void:
	piezas.poner("azotea_piso", _estirado(Rect2(zona).grow(-0.1), altura, 1.0), COLORES_AZOTEA[variante / 7 % COLORES_AZOTEA.size()])
	for lado in 4:
		var ancho := _ancho_de(zona, lado)
		for i in ancho:
			var sitio := _en_pared(zona, lado, i - (ancho - 1) / 2.0)
			sitio.origin.y = altura
			piezas.poner("azotea_pretil_roto" if absi(hash([zona.position, lado, i])) % 6 == 0 else "azotea_pretil",
				sitio, fachada)
	var centro := Rect2(zona).get_center()
	var arriba := altura + 0.1
	var esquina := Vector2(zona.size) / 2.0 - Vector2(0.9, 0.9)
	piezas.poner("azotea_tinaco", Transform3D(Basis(), Vector3(centro.x - esquina.x, arriba, centro.y - esquina.y)))
	for lado: Vector2 in [Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var lugar := centro + (esquina + Vector2(0.5, 0.5)) * lado
		piezas.poner("azotea_varillas", Transform3D(Basis(), Vector3(lugar.x, arriba, lugar.y)))
	if variante / 13 % 3 == 0:
		piezas.poner("azotea_reventada", Transform3D(Basis(Vector3.UP, variante % 6), Vector3(centro.x + 0.6, arriba, centro.y + 0.3)))
	else:
		piezas.poner("azotea_tendedero", Transform3D(Basis(Vector3.UP, 0.3), Vector3(centro.x, arriba, centro.y + 0.9)))


## Dónde queda el puesto de quien se asoma a esa ventana: en la pared, a la altura
## del piso en que está y mirando hacia afuera.
static func puesto_en(casa: Casa, ventana: Vector2) -> Transform3D:
	var afuera := casa.hacia_afuera(ventana)
	var pared := ventana - afuera * Construccion.FACHADA
	var arriba := casa.estado() == Casa.Estado.ENTERA and not es_bodega(casa.zona) and _pisos_de(casa.zona) > 1 \
		and variante_de(Vector2i(ventana * 2.0)) % 2 == 0
	return Transform3D(Basis(Vector3.UP, atan2(afuera.x, afuera.y)), Vector3(pared.x, ALTURA_PISO if arriba else 0.0, pared.y))


## Con la casa abierta todos están en la planta baja, detrás de su ventana.
static func por_dentro(casa: Casa, ventana: Vector2) -> Vector3:
	var lugar := ventana - casa.hacia_afuera(ventana) * ADENTRO
	return Vector3(lugar.x, ALTO_PISO, lugar.y)


## Dónde se para en la azotea quien está sobre esa ventana, detrás del pretil.
static func en_azotea(casa: Casa, ventana: Vector2) -> Transform3D:
	var afuera := casa.hacia_afuera(ventana)
	var lugar := ventana - afuera * 0.75
	return Transform3D(Basis(Vector3.UP, atan2(afuera.x, afuera.y)), Vector3(lugar.x, altura_de(casa.zona) + 0.1, lugar.y))


static func _ancho_de(zona: Rect2i, lado: int) -> int:
	return zona.size.x if lado % 2 == 0 else zona.size.y


## Un punto de la pared, a "corrido" metros de su centro, mirando hacia afuera.
static func _en_pared(zona: Rect2i, lado: int, corrido: float) -> Transform3D:
	var giro := Basis(Vector3.UP, lado * PI / 2.0)
	var centro := Rect2(zona).get_center()
	var hondo := (zona.size.y if lado % 2 == 0 else zona.size.x) / 2.0
	return Transform3D(giro, Vector3(centro.x, 0.0, centro.y) + giro * Vector3(corrido, 0.0, hondo))


## Una pieza de 1 x 1 x 1 estirada sobre una zona.
static func _estirado(zona: Rect2, base: float, altura: float) -> Transform3D:
	var centro := zona.get_center()
	return Transform3D(Basis.from_scale(Vector3(zona.size.x, altura, zona.size.y)),
		Vector3(centro.x, base, centro.y))
