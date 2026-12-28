class_name NieblaGuerra
extends MeshInstance3D
## Oscurece lo que el jugador no ve. Es solo dibujo: qué enemigos se descubren
## lo decide la simulación. Por eso puede calcularse en otro hilo sin estorbar.

## Cada píxel de la niebla cubre este número de metros por lado.
const ESCALA := 2
const RAYOS := 132
const PASO := 1.0
## Segundos entre cálculos. También dura esto la transición de uno a otro.
const INTERVALO := 0.2
const RECUERDOS_MAXIMOS := 3000
## Segundos en que se despeja una zona recién desbloqueada.
const DESPEJE := 1.6

var _mapa: MapaSim
## Copia de lo que tapa la vista: el otro hilo no debe leer un mapa que cambia.
var _tapa: PackedByteArray
var _ancho: int
var _alto: int
## Zonas que se descubren enteras: si ves la fachada, ves la casa.
var _bloques: Array[PackedInt32Array] = []
var _bloque_de: Dictionary[int, int] = {}
var _material := ShaderMaterial.new()
var _tarea := -1
var _reloj := INTERVALO
## Dónde tapan las zonas cerradas, o null si no es ese modo.
var cerrado: ImageTexture
var _apertura := 1.0

## Los que vuelan llevan la visión en negativo: nada les tapa la vista.
## Lo de abajo lo usa el hilo mientras _tarea está activa, y nadie más.
var _miradores: Array[Vector3] = []
var _explorado: PackedByteArray
var _resultado: PackedByteArray
var _campos: Dictionary[Vector3i, PackedInt32Array] = {}


func preparar(mapa: MapaSim) -> void:
	_mapa = mapa
	_ancho = ceili(float(mapa.ancho) / ESCALA)
	_alto = ceili(float(mapa.alto) / ESCALA)
	_explorado.resize(_ancho * _alto)
	for y in mapa.alto:
		for x in mapa.ancho:
			_tapa.append(int(mapa.tapa_vista(Vector2i(x, y))))
	for zona in mapa.rectangulos(MapaSim.Celda.EDIFICIO):
		_agregar_bloque(zona)
	var cuadro := QuadMesh.new()
	cuadro.size = Vector2(2, 2)
	mesh = cuadro
	extra_cull_margin = 16384.0
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	_material.shader = preload("res://vista/niebla/niebla.gdshader")
	_material.render_priority = 1
	_material.set_shader_parameter(&"tamano", Vector2(_ancho, _alto) * ESCALA)
	material_override = _material
	_material.set_shader_parameter(&"nubes", preload("res://arte/texturas/desgaste.png"))
	var vacia: PackedByteArray = []
	vacia.resize(_ancho * _alto * 2)
	var textura := _crear_textura(vacia)
	_material.set_shader_parameter(&"antes", textura)
	_material.set_shader_parameter(&"ahora", textura)


## La bruma pegada al suelo: de 0 a 1, su color y hacia dónde la lleva el viento.
func poner_bruma(cuanta: float, color: Color, viento: Vector2) -> void:
	_material.set_shader_parameter(&"bruma", cuanta)
	_material.set_shader_parameter(&"color_bruma", color)
	_material.set_shader_parameter(&"deriva", viento)


## Con qué se pinta el terreno de cada quien.
func preparar_frente(textura_frente: Texture2D, mio: Color, suyo: Color) -> void:
	_material.set_shader_parameter(&"frente", textura_frente)
	_material.set_shader_parameter(&"color_mio", mio)
	_material.set_shader_parameter(&"color_suyo", suyo)


## Tapa las zonas cerradas. Las que dejaron de estarlo se despejan poco a poco.
func tapar_zonas(mapa: MapaSim) -> void:
	var datos: PackedByteArray = []
	datos.resize(_ancho * _alto)
	for y in _alto:
		for x in _ancho:
			datos[y * _ancho + x] = 255 if mapa.zonas_cerradas[mapa.zona_de[mini(y * ESCALA, mapa.alto - 1) * mapa.ancho + mini(x * ESCALA, mapa.ancho - 1)]] else 0
	var nueva := ImageTexture.create_from_image(Image.create_from_data(_ancho, _alto, false, Image.FORMAT_R8, datos))
	_material.set_shader_parameter(&"cerrado_antes", cerrado if cerrado else nueva)
	_material.set_shader_parameter(&"cerrado", nueva)
	_apertura = 0.0 if cerrado else 1.0
	cerrado = nueva


## De 0, sin pintar, a 1. De lejos ayuda a leer el mapa; de cerca estorbaría.
func pintar_frente(fuerza: float) -> void:
	_material.set_shader_parameter(&"fuerza_frente", fuerza)


## Un edificio se levantó o cayó en esas celdas: cambia lo que se ve alrededor.
func cambiar_edificio(zona: Rect2i, en_pie: bool) -> void:
	terminar_calculo()
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_tapa[y * _mapa.ancho + x] = int(en_pie)
			_bloque_de.erase(y * _mapa.ancho + x)
	if en_pie:
		_agregar_bloque(zona)
	_campos.clear()


func _agregar_bloque(zona: Rect2i) -> void:
	var pixeles: PackedInt32Array = []
	for y in range(zona.position.y / ESCALA, (zona.end.y - 1) / ESCALA + 1):
		for x in range(zona.position.x / ESCALA, (zona.end.x - 1) / ESCALA + 1):
			pixeles.append(y * _ancho + x)
	for y in range(zona.position.y, zona.end.y):
		for x in range(zona.position.x, zona.end.x):
			_bloque_de[y * _mapa.ancho + x] = _bloques.size()
	_bloques.append(pixeles)


func actualizar(simulacion: Simulacion, delta: float) -> void:
	_reloj += delta
	_apertura = minf(_apertura + delta / DESPEJE, 1.0)
	_material.set_shader_parameter(&"apertura", _apertura)
	_material.set_shader_parameter(&"mezcla", minf(_reloj / INTERVALO, 1.0))
	if _reloj < INTERVALO:
		return
	if _tarea != -1:
		if not WorkerThreadPool.is_task_completed(_tarea):
			return
		_recoger()
		_reloj = 0.0
		_material.set_shader_parameter(&"mezcla", 0.0)
	_miradores.clear()
	for unidad in simulacion.unidades:
		if unidad.bando == 0 and unidad.dentro:
			# Mira por los cuatro lados de la casa.
			var casa := simulacion.casa(unidad.dentro)
			for lado in MapaSim.LADOS:
				var ventana := casa.fachada(casa.centro() + Vector2(lado) * 100.0) + Vector2(lado) * 0.1
				_miradores.append(Vector3(ventana.x, ventana.y, unidad.vision()))
		elif unidad.bando == 0:
			_miradores.append(Vector3(unidad.posicion.x, unidad.posicion.y, unidad.vision()))
	for edificio in simulacion.edificios:
		if edificio.bando != 0 or not edificio.terminado() or edificio.vida <= 0.0:
			continue
		var lejos := maxf(edificio.vision(), edificio.arma().alcance if edificio.dispara() else 0.0)
		if lejos > 0.0:
			for lado in MapaSim.LADOS:
				var orilla := edificio.fachada(edificio.centro() + Vector2(lado) * 100.0) + Vector2(lado) * 0.1
				_miradores.append(Vector3(orilla.x, orilla.y, lejos))
	for dron in simulacion.drones:
		if dron.bando == 0:
			_miradores.append(Vector3(dron.posicion.x, dron.posicion.y, -dron.datos.vision))
	for nave in simulacion.aviacion.naves:
		if nave.bando == 0 and nave.datos.bombas == 0:
			_miradores.append(Vector3(nave.posicion.x, nave.posicion.y, -nave.datos.vision))
	_tarea = WorkerThreadPool.add_task(_calcular)


## Lo ya explorado, para guardar la partida.
func explorado() -> PackedByteArray:
	terminar_calculo()
	return _explorado


func restaurar(guardado: PackedByteArray) -> void:
	if guardado.size() == _explorado.size():
		_explorado = guardado


## R = se ve ahora, G = se vio alguna vez.
func textura() -> ImageTexture:
	return _material.get_shader_parameter(&"ahora")


## Si el jugador ve ese punto, según el último cálculo mostrado.
func se_ve(punto: Vector2) -> bool:
	return _leer(punto, 0)


func se_exploro(punto: Vector2) -> bool:
	return _leer(punto, 1)


## Espera el cálculo en curso y lo muestra ya. Para pruebas y para cerrar.
func terminar_calculo() -> void:
	if _tarea != -1:
		_recoger()


func _exit_tree() -> void:
	terminar_calculo()


func _leer(punto: Vector2, canal: int) -> bool:
	var imagen: ImageTexture = _material.get_shader_parameter(&"ahora")
	var color := imagen.get_image().get_pixelv(Vector2i(punto / ESCALA))
	return color[canal] > 0.5


func _recoger() -> void:
	WorkerThreadPool.wait_for_task_completion(_tarea)
	_tarea = -1
	_material.set_shader_parameter(&"antes", _material.get_shader_parameter(&"ahora"))
	_material.set_shader_parameter(&"ahora", _crear_textura(_resultado))


func _crear_textura(datos: PackedByteArray) -> ImageTexture:
	return ImageTexture.create_from_image(
		Image.create_from_data(_ancho, _alto, false, Image.FORMAT_RG8, datos))


## Corre en otro hilo.
func _calcular() -> void:
	var visto: PackedByteArray = []
	visto.resize(_ancho * _alto)
	var hechos: Dictionary[Vector3i, bool] = {}
	for mirador in _miradores:
		# Quienes están juntos ven lo mismo: se calcula una vez por celda.
		var clave := Vector3i(int(mirador.x), int(mirador.y), int(mirador.z))
		if hechos.has(clave):
			continue
		hechos[clave] = true
		if not _campos.has(clave):
			if _campos.size() >= RECUERDOS_MAXIMOS:
				_campos.clear()
			_campos[clave] = _campo_de_vision(clave)
		for i in _campos[clave]:
			visto[i] = 255
	_resultado = PackedByteArray()
	_resultado.resize(visto.size() * 2)
	for i in visto.size():
		if visto[i]:
			_explorado[i] = 255
		_resultado[i * 2] = visto[i]
		_resultado[i * 2 + 1] = _explorado[i]


## Lanza rayos en todas direcciones hasta topar con algo que tape la vista.
func _campo_de_vision(clave: Vector3i) -> PackedInt32Array:
	var pixeles: Dictionary[int, bool] = {}
	var centro := Vector2(clave.x + 0.5, clave.y + 0.5)
	var alcance := absi(clave.z)
	# Quien ve más lejos necesita más rayos para no dejar huecos en la orilla.
	var rayos := maxi(RAYOS, ceili(TAU * alcance / ESCALA))
	for r in rayos:
		var paso := Vector2.from_angle(TAU * r / rayos) * PASO
		var punto := centro
		for i in alcance:
			var celda := Vector2i(punto.floor())
			if not _mapa.contiene(celda):
				break
			pixeles[(celda.y / ESCALA) * _ancho + celda.x / ESCALA] = true
			if clave.z > 0 and _tapa[celda.y * _mapa.ancho + celda.x]:
				var bloque: int = _bloque_de.get(celda.y * _mapa.ancho + celda.x, -1)
				if bloque != -1:
					for pixel in _bloques[bloque]:
						pixeles[pixel] = true
				break
			punto += paso
	return PackedInt32Array(pixeles.keys())
