class_name ControlOrdenes
extends Control
## Convierte clics y teclas en selección y órdenes. También dibuja la caja.

## Lo que hay que decirle al jugador en palabras.
signal aviso(texto: String)
## Se dio una orden.
signal ordeno
## Quiere volar el dron de ese operador.
signal pilotar(operador: int)

const BANDO := 0
const RIVAL := 1
## Menos movimiento que esto es un clic, aunque la mano tiemble un poco.
const ARRASTRE_MINIMO := 6.0
## Metros que hay que arrastrar para que cuente como un trazo.
const TRAZO_MINIMO := 1.5
## Lo que hay que arrastrar una orden de ir para que cuente como formarse en línea: metros
## en el suelo y además píxeles, para que de lejos un clic movido siga siendo un clic.
const LINEA_MINIMA := 2.0
const LINEA_MINIMA_EN_PANTALLA := 18.0
const RADIO_CLIC_MINIMO := 12.0
const ANCHO_SOLDADO := 0.4
## Metros alrededor de un herido donde cuenta el clic.
const ANCHO_HERIDO := 1.1
## Milisegundos para que dos pulsaciones del mismo número centren la cámara.
const DOBLE_PULSACION := 350
## Tecla de cada edificio, en el orden del catálogo de la facción.
const TECLAS_CONSTRUIR: Array[StringName] = [&"construir_1", &"construir_2", &"construir_3",
	&"construir_4", &"construir_5", &"construir_6", &"construir_7"]
## Tecla de cada soldado, en el orden de DatosEdificio.recluta.
const TECLAS_RECLUTAR: Array[StringName] = [&"reclutar_1", &"reclutar_2", &"reclutar_3", &"reclutar_4",
	&"reclutar_5", &"reclutar_6", &"reclutar_7", &"reclutar_8", &"reclutar_9"]
## Con un ingeniero elegido, esta fortifica una casa. Va entre las de sus defensas.
const TECLA_CASA := &"reclutar_5"
const MOTIVOS: Dictionary[Simulacion.Impedimento, String] = {
	Simulacion.Impedimento.SIN_SUMINISTROS: "Faltan suministros.",
	Simulacion.Impedimento.OCUPADO: "Ahí no cabe: hace falta un metro libre alrededor.",
	Simulacion.Impedimento.LEJOS: "Muy lejos: construye cerca de tus edificios.",
	Simulacion.Impedimento.HAY_SOLDADOS: "Hay soldados o vehículos en ese lugar.",
	Simulacion.Impedimento.EN_PUNTO: "No se construye sobre un punto de suministro.",
	Simulacion.Impedimento.SIN_TERMINAR: "Primero hay que terminar el edificio.",
	Simulacion.Impedimento.COLA_LLENA: "La cola está llena.",
	Simulacion.Impedimento.MUCHAS_TROPAS: "Ya tienes el máximo de tropas.",
	Simulacion.Impedimento.CIERRA_PASO: "Ahí cerraría el paso a los vehículos.",
	Simulacion.Impedimento.SIN_SALIDA: "No hay espacio para que salga un vehículo.",
	Simulacion.Impedimento.MUCHAS_DEFENSAS: "Ya tienes el máximo de defensas.",
	Simulacion.Impedimento.SIN_CAMINO: "El ingeniero no puede llegar ahí.",
	Simulacion.Impedimento.SIN_PUNTO: "Va junto a un punto de suministro tuyo.",
	Simulacion.Impedimento.YA_HAY: "Eso ya está.",
	Simulacion.Impedimento.MUCHAS_AVANZADAS: "Ya tienes el máximo de bases avanzadas: tres.",
	Simulacion.Impedimento.BAJO_FUEGO: "Lo están atacando: no se puede desmontar.",
	Simulacion.Impedimento.OCUPADO_CON_OTRA: "Ya prepara otra mejora: espera a que termine.",
	Simulacion.Impedimento.UNA_SOLA: "Un fortín solo lleva un puesto especial.",
	Simulacion.Impedimento.SIN_AVANZADA: "Va a 20 m de tu base avanzada o de un fortín unido a ella y con gente.",
	Simulacion.Impedimento.MUCHOS_FORTINES: "Ya tienes el máximo: seis fortines y dos búnkeres.",
	Simulacion.Impedimento.SIN_APOYO: "Va a 20 m de tu Puesto, de tu base avanzada o de un fortín unido a ella y con gente.",
	Simulacion.Impedimento.SIN_TALLER: "Primero termina un taller: desde ahí se pide el apoyo aéreo.",
	Simulacion.Impedimento.JUNTO_AL_RIVAL: "Muy cerca del Puesto enemigo: nadie salta ahí.",
	Simulacion.Impedimento.SIN_ZANJA: "Va encima de una trinchera tuya ya terminada.",
	Simulacion.Impedimento.SOLO_EN_PELOTON: "Los soldados se piden por pelotón.",
	Simulacion.Impedimento.ZONA_CERRADA: "Esa zona sigue cerrada: desbloquéala primero.",
}
const SIN_LUGAR_PARA_DEFENSA := "Ahí no cabe: busca suelo libre."
## Con más elegidos, los círculos de alcance no se distinguirían.
const ALCANCES_MAXIMOS := 12
## Segundos entre una revisión y otra de por qué no le tiran al enemigo señalado.
const INTERVALO_MOTIVO := 0.15
## Casas que se ven por dentro a la vez, para no perder fluidez.
const CASAS_ABIERTAS := 8
const TAMANO_PAGO := 18
const TAMANO_MOTIVO := 16
const COLOR_CAJA := Color(0.55, 1.0, 0.75)

var _simulacion: Simulacion
var _seleccion: Seleccion
var _camara: CamaraRts
var _vista_ordenes: VistaOrdenes
var _vista_edificios: VistaEdificios
var _vista_defensas: VistaDefensas
var _fraccion := 1.0

var _presionado := false
var _es_caja := false
var _inicio_pantalla := Vector2.ZERO
## La esquina se ancla al suelo: la caja no se deforma si la cámara se mueve.
var _inicio_suelo := Vector2.ZERO
var _raton := Vector2.ZERO
var _ultimo_grupo := 0
var _momento_grupo := 0
## Se pulsó A: el siguiente clic izquierdo ordena avanzar atacando.
var _eligiendo_avance := false
## Se pulsó D: el siguiente clic izquierdo manda el dron.
## Lo que se lee sobre cada punto: {lugar, propio, texto}.
var pagos: Array[Dictionary] = []
var _eligiendo_dron := false
## Se pulsó W: el siguiente clic izquierdo es donde caerán las granadas.
var _eligiendo_fuego := false
## Se pulsó P: se marca la zona arrastrando desde su centro.
var _eligiendo_zona := false
## Se pulsó L o I: cuál de Granadas se lanza con el siguiente clic. -1 si ninguna.
var _lanzando := -1
## Se pulsó O: el siguiente clic, o el trazo si se arrastra, dice hacia dónde quedan viendo.
var _orientando := false
## Se pulsó la tecla de fortificar: el siguiente clic escoge la casa.
var _eligiendo_casa := false
## Dónde empezó ese trazo, o INF.
var _inicio_frente := Vector2.INF
## Dónde se empezó a marcar, o INF.
var _centro_zona := Vector2.INF
## Dónde se empezó a arrastrar el fuego a un área, y lo que se lee entonces junto al cursor.
var _inicio_fuego := Vector2.INF
var rotulo_area := ""
## Edificio que se está colocando, según el catálogo. -1 si ninguno.
var _colocando := -1
## Defensa que se está colocando, según el catálogo del ingeniero. -1 si ninguna.
var _fortificando := -1
## Dónde se empezó a trazar una línea de defensas, o INF.
var _inicio_trazo := Vector2.INF
## Apoyo aéreo que se está pidiendo, según Aviacion.CATALOGO. -1 si ninguno.
var _pidiendo := -1
## Dónde se empezó a trazar por dónde cruza el avión, o INF.
var _inicio_franja := Vector2.INF
## La línea que se traza con una orden de ir: dónde empezó, o INF; con quiénes, si van
## peleando y si se encadena.
var _inicio_linea := Vector2.INF
var _de_la_linea: PackedInt32Array = []
var _linea_peleando := false
var _linea_encadena := false
## A lo largo de Y en vez de X. Se recuerda de una a otra.
var _vertical := false
## Cuartos de vuelta del edificio que se coloca. También se recuerda.
var _giro := 0
## Lo que se lee junto al cursor al colocarlo: qué es, lo que cuesta y, si no cabe, por qué.
var rotulo_obra: PackedStringArray = []
## La casa bajo el cursor a la que entrarían los elegidos con un clic derecho, o 0.
var casa_senalada := 0
## Lo que se lee junto al cursor sobre un enemigo: si le tiran y, si no, por qué.
var motivo_fuego := ""
var _miro_motivo_en := -1.0
## El transporte propio bajo el cursor al que subirían, o 0.
var transporte_senalado := 0


func preparar(simulacion: Simulacion, seleccion: Seleccion, camara: CamaraRts,
		vista_ordenes: VistaOrdenes, vista_edificios: VistaEdificios, vista_defensas: VistaDefensas) -> void:
	_simulacion = simulacion
	_seleccion = seleccion
	_camara = camara
	_vista_ordenes = vista_ordenes
	_vista_edificios = vista_edificios
	_vista_defensas = vista_defensas


func actualizar(fraccion: float) -> void:
	_fraccion = fraccion
	if _seleccion.esta_vacia():
		_dejar_de_elegir()
	if _eligiendo_dron and _operadores().is_empty():
		_eligiendo_dron = false
	if _eligiendo_fuego and _de_area().is_empty():
		_dejar_de_elegir()
	if _eligiendo_zona and _patrulleros().is_empty():
		_dejar_de_elegir()
	if _eligiendo_casa and _ingenieros().is_empty():
		_eligiendo_casa = false
	_vista_ordenes.zona_previa = {}
	if _eligiendo_zona:
		var bajo_cursor := _camara.punto_en_suelo(_raton)
		_vista_ordenes.zona_previa = {radio = _radio_zona(bajo_cursor),
			centro = bajo_cursor if _centro_zona == Vector2.INF else _centro_zona}
	_apuntar_aire()
	_apuntar_area()
	_vista_ordenes.alcances = _operadores() if _eligiendo_dron \
		else _de_area() if _eligiendo_fuego else PackedInt32Array()
	_vista_ordenes.con_vision = false
	if not modo() and Input.is_key_pressed(KEY_CTRL) and not _seleccion.esta_vacia():
		_vista_ordenes.con_vision = true
		_vista_ordenes.alcances = _armados()
	_apuntar_granada()
	_vista_ordenes.frente_previo = {}
	if _orientando:
		_vista_ordenes.frente_previo = {desde = _centro_de_llegada(), hacia = _hacia_donde(_camara.punto_en_suelo(_raton))}
	_trazar_linea()
	var sobre_enemigo := not _seleccion.esta_vacia() \
		and (unidad_en(_raton, RIVAL) != 0 or edificio_en(_raton, RIVAL) != null
		or (Input.is_key_pressed(KEY_CTRL) and _por_derribar(_raton) != null))
	_explicar_fuego()
	_decir_cuanto_trae()
	var libre := not sobre_enemigo and not _es_caja and not modo() and not _coloca_algo()
	transporte_senalado = _transporte_para_subir(_raton) if libre else 0
	casa_senalada = _casa_para_entrar(_raton) if libre and transporte_senalado == 0 else 0
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if casa_senalada or transporte_senalado else
		Input.CURSOR_CROSS if modo() or sobre_enemigo or _pidiendo != -1 else Input.CURSOR_ARROW)
	# Con soldados elegidos, el cursor enseña dónde quedarían a cubierto.
	_vista_ordenes.senalar_cobertura(_simulacion.mapa,
		BuscadorRutas.NINGUNA if _seleccion.esta_vacia() or _es_caja
		else Vector2i(_camara.punto_en_suelo(_raton).floor()))
	_vista_ordenes.fortin_previo = Vector2.INF
	if _colocando != -1:
		_previsualizar_obra()
	elif rotulo_obra:
		rotulo_obra.clear()
		queue_redraw()
	if _fortificando != -1:
		if _ingenieros().is_empty():
			dejar_de_colocar()
		else:
			var tramos := _tramos_en(_raton)
			_vista_defensas.mostrar_siluetas(tramos, _cuales_caben(tramos))
	if _es_caja:
		queue_redraw()


## Cómo quedaría el edificio con el cursor donde está.
func _previsualizar_obra() -> void:
	var datos := _por_colocar()
	var esquina := _esquina_en(_raton)
	var motivo := _simulacion.impedimento(datos, BANDO, esquina, _giro)
	if datos.dotacion > 0:
		_vista_ordenes.fortin_previo = Vector2(esquina) + Vector2(datos.huella(_giro)) / 2.0
		_vista_ordenes.datos_previo = datos
	_vista_edificios.mostrar_silueta(_simulacion, datos, esquina, motivo == Simulacion.Impedimento.NINGUNO, _giro)
	rotulo_obra = ["%s: %d" % [datos.nombre, _simulacion.costo(datos, BANDO)],
		MOTIVOS.get(motivo, "Clic: construir.  %s: girar." % Estilo.tecla(&"girar_defensa"))]
	queue_redraw()


## Empieza a colocar un edificio del catálogo: el siguiente clic lo construye.
func colocar(indice: int) -> void:
	if _simulacion.economia.suministros[BANDO] < _simulacion.costo(_simulacion.construibles[BANDO][indice], BANDO):
		aviso.emit(MOTIVOS[Simulacion.Impedimento.SIN_SUMINISTROS])
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_colocando = indice


## Empieza a colocar una defensa: el siguiente clic manda a los ingenieros elegidos.
func fortificar(cual: int) -> void:
	var ingenieros := _ingenieros()
	if ingenieros.is_empty() or cual >= _simulacion.unidad(ingenieros[0]).datos.defensas.size():
		return
	if _simulacion.economia.suministros[BANDO] < _simulacion.unidad(ingenieros[0]).datos.defensas[cual].costo:
		aviso.emit(MOTIVOS[Simulacion.Impedimento.SIN_SUMINISTROS])
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_fortificando = cual


## Se detienen donde están.
func alto() -> void:
	if not _seleccion.esta_vacia():
		_dejar_de_elegir()
		_mandar(Orden.alto(BANDO, _seleccion.ids()))


## Se detienen y no se mueven por su cuenta.
func mantener() -> void:
	if not _seleccion.esta_vacia():
		_dejar_de_elegir()
		_mandar(Orden.mantener(BANDO, _seleccion.ids()))


## Pide a dónde avanzar atacando.
func avanzar() -> void:
	dejar_de_colocar()
	_dejar_de_elegir()
	_eligiendo_avance = not _seleccion.esta_vacia()


## Lo mismo que pulsar la tecla de esa orden.
func pedir(cual: StringName) -> void:
	match cual:
		&"orden_avanzar": avanzar()
		&"orden_alto": alto()
		&"orden_mantener": mantener()
		&"orden_patrullar": patrullar()
		&"orden_dron": pedir_dron()
		&"volar_dron": pedir_pilotar()
		&"orden_bombardear": bombardear()
		&"orden_bajar": bajar()
		&"orden_granada": pedir_granada(Granadas.FRAGMENTACION)
		&"orden_humo": pedir_granada(Granadas.HUMO)
		&"orden_alto_el_fuego": alternar_fuego()
		&"orden_orientar": pedir_orientar()
		&"orden_atrincherar": atrincherar()
		&"orden_escuadra": hacer_escuadra()
		&"orden_replegar": replegar()
		&"orden_reserva": reserva()
		TECLA_CASA: pedir_casa()


## La orden que espera un clic en el mapa, con el nombre de su tecla en Acciones, o nada.
func modo() -> StringName:
	if _eligiendo_avance:
		return &"orden_avanzar"
	if _eligiendo_dron:
		return &"orden_dron"
	if _eligiendo_fuego:
		return &"orden_bombardear"
	if _lanzando != -1:
		return &"orden_humo" if _lanzando == Granadas.HUMO else &"orden_granada"
	if _orientando:
		return &"orden_orientar"
	if _eligiendo_casa:
		return TECLA_CASA
	return &"orden_patrullar" if _eligiendo_zona else &""


## Quedan elegidos solo estos.
func elegir(ids: PackedInt32Array) -> void:
	_dejar_de_elegir()
	_seleccion.elegir(ids)


func quitar(ids: PackedInt32Array) -> void:
	for id in ids:
		_seleccion.soltar(id)


## Lleva la cámara a la mitad de todos ellos.
func centrar(ids: PackedInt32Array) -> void:
	var suma := Vector2.ZERO
	for id in ids:
		suma += _simulacion.unidad(id).posicion
	_camara.ir_a(suma / ids.size())


## Los elegidos de los que se enseña el alcance.
func _armados() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for unidad in _elegidos():
		if suyos.size() < ALCANCES_MAXIMOS and (unidad.datos.arma.alcance > 0.0 or unidad.datos.dron):
			suyos.append(unidad.id)
	return suyos


## Mirar si cada uno lo tiene a tiro cuesta: unas veces por segundo bastan.
func _explicar_fuego() -> void:
	var ahora := Time.get_ticks_msec() / 1000.0
	if ahora - _miro_motivo_en < INTERVALO_MOTIVO:
		return
	_miro_motivo_en = ahora
	var antes := motivo_fuego
	var blanco: Unidad = null if _seleccion.esta_vacia() or modo() or _es_caja else _simulacion.unidad(unidad_en(_raton, RIVAL))
	motivo_fuego = MotivoFuego.resumen(_simulacion, _elegidos(), blanco) if blanco else ""
	if motivo_fuego or antes:
		queue_redraw()


## Con un camión elegido, lo que trae por viaje de cada punto.
func _decir_cuanto_trae() -> void:
	var antes := pagos.size()
	pagos.clear()
	var camiones := _elegidos().filter(func(u: Unidad) -> bool: return Acarreo.es_camion(u.datos) and u.base == 0)
	if camiones and _simulacion.nucleo(BANDO) and not modo():
		for i in _simulacion.economia.puntos.size():
			var punto := _simulacion.economia.puntos[i]
			if _simulacion.mapa.esta_cerrada(Vector2i(punto.lugar.floor())):
				continue
			var trae := "+%d por viaje" % Acarreo.carga_de(_simulacion, camiones[0].datos, BANDO, i)
			pagos.append({lugar = punto.lugar, propio = punto.bando == BANDO,
				texto = trae if punto.bando == BANDO else trae + " si lo capturas"})
	if pagos or antes:
		queue_redraw()


func _dejar_de_elegir() -> void:
	_eligiendo_avance = false
	_eligiendo_dron = false
	_eligiendo_fuego = false
	_eligiendo_zona = false
	_lanzando = -1
	_orientando = false
	_eligiendo_casa = false
	_inicio_frente = Vector2.INF
	_inicio_fuego = Vector2.INF
	_centro_zona = Vector2.INF


## Pide a dónde lanzar una granada, o dice por qué no se puede.
func pedir_granada(cual: int) -> void:
	if _seleccion.esta_vacia():
		return
	var espera := INF
	for unidad in _elegidos():
		if Granadas.de(unidad.datos, cual):
			espera = minf(espera, maxf(unidad.lanza_en[cual] - _simulacion.tick, 0.0))
	if espera == INF:
		aviso.emit("El humo lo llevan fusileros y médicos." if cual == Granadas.HUMO else "Las granadas las llevan fusileros e ingenieros.")
	elif espera > 0.0:
		aviso.emit("Todavía no: la siguiente está lista en %d s." % ceili(espera / Simulacion.TICKS_POR_SEGUNDO))
	else:
		_cancelar_caja()
		dejar_de_colocar()
		_dejar_de_elegir()
		_lanzando = cual


func _elegidos() -> Array[Unidad]:
	var suyos: Array[Unidad] = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad:
			suyos.append(unidad)
	return suyos


## A dónde va con el cursor ahí: a los pies de un enemigo, a una casa o al suelo.
func _blanco_de_granada(en_pantalla: Vector2) -> Vector2:
	var rival := _simulacion.unidad(unidad_en(en_pantalla, RIVAL))
	if rival:
		return _simulacion.casa(rival.dentro).centro() if rival.dentro else rival.posicion
	var casa := casa_en(en_pantalla)
	return casa.centro() if casa else _camara.punto_en_suelo(en_pantalla)


## Enseña quién la va a lanzar, hasta dónde llega y lo que abarca.
func _apuntar_granada() -> void:
	_vista_ordenes.lanza = _lanzando
	_vista_ordenes.caida_previa = {}
	if _lanzando == -1:
		return
	var punto := _blanco_de_granada(_raton)
	var quien := Granadas.quien(_simulacion, _elegidos(), _lanzando, punto)
	if quien:
		_vista_ordenes.alcances = [quien.id]
		_vista_ordenes.caida_previa = {centro = punto, radio = Granadas.de(quien.datos, _lanzando).radio}


## Con Mayús sigue lista para lanzar otra.
func _lanzar_a(punto: Vector2, seguir: bool) -> void:
	var cual := _lanzando
	var quien := Granadas.quien(_simulacion, _elegidos(), cual, punto)
	if quien == null:
		_dejar_de_elegir()
		pedir_granada(cual)
		return
	if not seguir:
		_dejar_de_elegir()
	_mandar(Orden.lanzar(BANDO, _seleccion.ids(), cual, punto))
	_vista_ordenes.marcar(punto, VistaOrdenes.COLOR_ORDEN if cual == Granadas.HUMO else VistaOrdenes.COLOR_ATAQUE)
	if not Granadas.alcanza(_simulacion, quien, cual, punto):
		aviso.emit("Desde ahí no llega: uno se acerca, la lanza y sigue con lo suyo.")


## Callados si alguno dispara; si ya lo estaban todos, fuego libre.
func alternar_fuego() -> void:
	if _seleccion.esta_vacia():
		return
	var callar := _elegidos().any(func(u: Unidad) -> bool: return not u.sin_fuego and not Acarreo.es_camion(u.datos))
	_mandar(Orden.alto_el_fuego(BANDO, _seleccion.ids(), callar))
	aviso.emit("Alto el fuego: no disparan hasta que les mandes pelear." if callar else "Fuego libre.")


## Pide la casa que van a fortificar los ingenieros elegidos.
func pedir_casa() -> void:
	if _ingenieros().is_empty():
		return
	if _simulacion.economia.suministros[BANDO] < Casa.COSTO_OBRA:
		aviso.emit(MOTIVOS[Simulacion.Impedimento.SIN_SUMINISTROS])
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_eligiendo_casa = true


func _fortificar_casa_en(en_pantalla: Vector2, seguir: bool) -> void:
	var casa := casa_en(en_pantalla)
	if casa == null:
		aviso.emit("Haz clic en una casa en pie.")
		return
	_eligiendo_casa = seguir
	if casa.fortificada():
		aviso.emit("Esa casa ya está fortificada.")
		return
	_mandar(Orden.fortificar_casa(BANDO, _ingenieros(), casa.id, seguir))
	_vista_ordenes.marcar(casa.fachada(_simulacion.unidad(_ingenieros()[0]).posicion), VistaOrdenes.COLOR_ORDEN)


## Los elegidos que ya están en esa casa, si no hay nadie más elegido que pueda entrar.
func _por_subir_a_azotea(casa: Casa) -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for unidad in _elegidos():
		if unidad.dentro == casa.id:
			suyos.append(unidad.id)
		elif Guarnicion.puede_entrar(unidad.datos):
			return []
	return suyos


## Lo que hará el clic derecho en la casa señalada, para el letrero.
func que_hara_en_casa() -> String:
	var casa := _simulacion.casa(casa_senalada)
	var suyos := _por_subir_a_azotea(casa) if casa else PackedInt32Array()
	if suyos.is_empty():
		return "Entrar"
	if not casa.con_azotea():
		return "Sin azotea"
	return "Subir a la azotea" if _sube_alguno(suyos) else "Bajar de la azotea"


func _sube_alguno(ids: PackedInt32Array) -> bool:
	return Array(ids).any(func(id: int) -> bool: return not _simulacion.unidad(id).en_azotea)


## Pide hacia qué lado quedan viendo.
func pedir_orientar() -> void:
	if _seleccion.esta_vacia():
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_orientando = true


## La mitad de los elegidos, o de los lugares a donde van.
func _centro_de_llegada() -> Vector2:
	var suma := Vector2.ZERO
	var suyos := _elegidos()
	for unidad in suyos:
		suma += unidad.destino_final() if unidad.tarea else unidad.posicion
	return suma / maxi(suyos.size(), 1)


## Con un clic, de los elegidos a ese punto. Arrastrando, lo que diga el trazo.
func _hacia_donde(punto: Vector2) -> Vector2:
	var es_trazo := _inicio_frente != Vector2.INF and _inicio_frente.distance_to(punto) > TRAZO_MINIMO
	return (_inicio_frente if es_trazo else _centro_de_llegada()).direction_to(punto)


func _orientar_a(punto: Vector2) -> void:
	var hacia := _hacia_donde(punto)
	_dejar_de_elegir()
	if hacia == Vector2.ZERO:
		return
	_mandar(Orden.orientar(BANDO, _seleccion.ids(), hacia))
	_vista_ordenes.marcar(punto, VistaOrdenes.COLOR_ORDEN)


## Pide el lugar al que van a tirarle: los morteros y obuses lo bombardean, y las
## ametralladoras lo barren para que nadie ahí se asome.
func bombardear() -> void:
	if _de_area().is_empty():
		if not _seleccion.esta_vacia():
			aviso.emit("Solo morteros, obuses, cohetes y ametralladoras le tiran a un área.")
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_eligiendo_fuego = true


## Pide la zona que van a registrar los elegidos.
func patrullar() -> void:
	if _patrulleros().is_empty():
		if not _seleccion.esta_vacia():
			aviso.emit("Ninguno de los elegidos puede patrullar.")
		return
	_cancelar_caja()
	dejar_de_colocar()
	_dejar_de_elegir()
	_eligiendo_zona = true


func _patrulleros() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and Patrullas.puede(unidad.datos):
			suyos.append(id)
	return suyos


## Con un clic, el tamaño normal; arrastrando, hasta donde se suelte.
func _radio_zona(hasta: Vector2) -> float:
	if _centro_zona == Vector2.INF or _centro_zona.distance_to(hasta) < Patrullas.RADIO_MINIMO / 2.0:
		return Patrullas.RADIO_NORMAL
	return clampf(_centro_zona.distance_to(hasta), Patrullas.RADIO_MINIMO, Patrullas.RADIO_MAXIMO)


func _patrullar_en(centro: Vector2, radio: float, encadenar: bool) -> void:
	_dejar_de_elegir()
	_mandar(Orden.patrullar(BANDO, _patrulleros(), centro, radio, encadenar))
	_vista_ordenes.marcar(centro, VistaOrdenes.COLOR_ORDEN)
	var casas := Patrullas.casas_de(_simulacion, centro, radio).size()
	aviso.emit("Van a registrar %d casa%s. Cualquier orden los detiene." % [casas, "" if casas == 1 else "s"] if casas
		else "Ahí no hay casas: van a recorrer la zona.")


## Bajan todos los que lleven los transportes elegidos. Encadenada, al llegar a donde van.
func bajar(encadenar := false) -> void:
	var cargados: PackedInt32Array = []
	var hay := false
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and Transporte.lleva_tropa(unidad.datos):
			hay = true
			if encadenar or not Transporte.pasajeros(_simulacion, unidad).is_empty():
				cargados.append(id)
	if not cargados.is_empty():
		_mandar(Orden.bajar(BANDO, cargados, encadenar))
	elif hay:
		aviso.emit("El transporte va vacío. Elige soldados y haz clic derecho en él para que suban.")
	elif not _seleccion.esta_vacia():
		aviso.emit("Solo un transporte lleva soldados.")


## El transporte bajo el cursor si alguno de los elegidos puede subir, o 0.
func _transporte_para_subir(en_pantalla: Vector2) -> int:
	if _por_subir().is_empty():
		return 0
	return unidad_en(en_pantalla, BANDO, true)


## Los elegidos que caben en un transporte.
func _por_subir() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and Transporte.puede_subir(unidad.datos):
			suyos.append(id)
	return suyos


## Devuelve si ahí hay un transporte y los elegidos van a subir.
func _subir_en(en_pantalla: Vector2, encadenar: bool) -> bool:
	var vehiculo := _simulacion.unidad(_transporte_para_subir(en_pantalla))
	if vehiculo == null:
		return false
	var ids := _por_subir()
	_mandar(Orden.subir(BANDO, ids, vehiculo.id, encadenar))
	_vista_ordenes.marcar(vehiculo.posicion, VistaOrdenes.COLOR_ORDEN)
	var caben := Transporte.libres(_simulacion, vehiculo)
	for unidad in Transporte.por_subir(_simulacion, vehiculo):
		caben -= int(not ids.has(unidad.id))
	if ids.size() > caben:
		aviso.emit("Ese transporte va lleno." if caben <= 0
			else "Solo caben %d más: los demás esperan junto al transporte." % caben)
	return true


## Los que tiran por encima de las casas, de entre los elegidos.
func _artilleros() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and unidad.datos.arma.indirecta:
			suyos.append(id)
	return suyos


## Los que saben barrer un lugar, de entre los elegidos.
func _ametralladoras() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and unidad.datos.arma.barrido > 0.0:
			suyos.append(id)
	return suyos


## Los que pueden tirarle a un lugar aunque no vean a nadie ahí.
func _de_area() -> PackedInt32Array:
	return _artilleros() + _ametralladoras()


## A dónde le tocaría tirar a cada quien, por su id. Con un clic, todos al mismo lugar;
## arrastrando se reparten a lo largo, cada quien lo que le queda más de frente.
func _reparto_de_area(hasta: Vector2) -> Dictionary[int, Vector2]:
	var reparto: Dictionary[int, Vector2] = {}
	var trazo := hasta - _inicio_fuego if _inicio_fuego != Vector2.INF else Vector2.ZERO
	for grupo: PackedInt32Array in [_artilleros(), _ametralladoras()]:
		var ids := Array(grupo)
		if trazo.length() > TRAZO_MINIMO:
			ids.sort_custom(func(a: int, b: int) -> bool:
				return _simulacion.unidad(a).posicion.dot(trazo) < _simulacion.unidad(b).posicion.dot(trazo))
		for i in ids.size():
			reparto[ids[i]] = hasta if trazo.length() <= TRAZO_MINIMO else _inicio_fuego + trazo * ((i + 0.5) / ids.size())
	return reparto


## Lo que abarcaría cada quien con el cursor donde está y, junto a él, qué van a hacer.
func _apuntar_area() -> void:
	_vista_ordenes.areas_previas.clear()
	if not _eligiendo_fuego:
		if rotulo_area:
			rotulo_area = ""
			queue_redraw()
		return
	var reparto := _reparto_de_area(_camara.punto_en_suelo(_raton))
	var lejos := 0
	for id in reparto:
		var unidad := _simulacion.unidad(id)
		var arma := unidad.datos.arma
		_vista_ordenes.areas_previas[reparto[id]] = maxf(arma.barrido, Combate.abarca(arma))
		if arma.barrido > 0.0:
			lejos += int(not Combate.puede_barrer(_simulacion, unidad, Combate.lo_que_barre(_simulacion, unidad.posicion, reparto[id])))
	if lejos == 0:
		rotulo_area = "Clic: tiran ahí.  Arrastrando se reparten."
	elif lejos == reparto.size():
		rotulo_area = "Desde aquí no lo alcanzan: se acercarán."
	else:
		rotulo_area = "%d de %d se acercará%s para alcanzarlo." % [lejos, reparto.size(), "" if lejos == 1 else "n"]
	queue_redraw()


func _bombardear_en(punto: Vector2, encadenar: bool) -> void:
	var reparto := _reparto_de_area(punto)
	_inicio_fuego = Vector2.INF
	var cerca := 0.0
	var por_lugar: Dictionary[Vector2, PackedInt32Array] = {}
	var barren: Dictionary[Vector2, PackedInt32Array] = {}
	for id in reparto:
		var arma := _simulacion.unidad(id).datos.arma
		# Encadenada, saldrá de otro lugar: ahí se verá si puede.
		if encadenar or _simulacion.unidad(id).posicion.distance_to(reparto[id]) >= arma.alcance_minimo:
			var suyos := barren if arma.barrido > 0.0 else por_lugar
			suyos[reparto[id]] = suyos.get(reparto[id], PackedInt32Array()) + PackedInt32Array([id])
		else:
			cerca = maxf(cerca, arma.alcance_minimo)
	if por_lugar.is_empty() and barren.is_empty():
		aviso.emit("Está muy cerca: no puede tirar a menos de %d m." % cerca)
		return
	for lugar in por_lugar:
		_mandar(Orden.bombardear(BANDO, por_lugar[lugar], lugar, encadenar))
		_vista_ordenes.marcar(lugar, VistaOrdenes.COLOR_ATAQUE)
	for lugar in barren:
		_mandar(Orden.suprimir(BANDO, barren[lugar], lugar, encadenar))
		_vista_ordenes.marcar(lugar, VistaOrdenes.COLOR_ATAQUE)


## Los ingenieros elegidos.
func _ingenieros() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and Ingenieria.es_ingeniero(unidad.datos):
			suyos.append(id)
	return suyos


func _por_fortificar() -> DatosDefensa:
	return _simulacion.unidad(_ingenieros()[0]).datos.defensas[_fortificando]


## La tecla que pone esa defensa del catálogo del ingeniero.
static func tecla_de_defensa(cual: int) -> StringName:
	return TECLAS_RECLUTAR[cual if cual < TECLAS_RECLUTAR.find(TECLA_CASA) else cual + 1]


## Lo que se pondría con el cursor ahí: una sola o, arrastrando, las que sigan el trazo.
func _tramos_en(en_pantalla: Vector2) -> Array[Rect2i]:
	var datos := _por_fortificar()
	var punto := _camara.punto_en_suelo(en_pantalla)
	if _inicio_trazo != Vector2.INF and _inicio_trazo.distance_to(punto) > TRAZO_MINIMO:
		var tramos := Ingenieria.trazo(datos, _inicio_trazo, punto)
		if not tramos.is_empty():
			return tramos
	var vertical := _vertical
	var debajo := _simulacion.ingenieria.en_celda(Vector2i(punto.floor()))
	if datos.sobre_zanja and debajo and debajo.datos.zanja and debajo.zona.size != Vector2i.ONE:
		# Se acomoda sola a la trinchera que va a tapar.
		vertical = debajo.zona.size.y > debajo.zona.size.x
	return [Ingenieria.zona_de(datos, vertical, punto)]


## Por cada tramo, si cabe ahí contando los anteriores: su lugar, su costo y el máximo.
func _cuales_caben(tramos: Array[Rect2i]) -> Array[bool]:
	var datos := _por_fortificar()
	var caben: Array[bool] = []
	var dinero := _simulacion.economia.suministros[BANDO]
	var quedan := Ingenieria.maximo(datos) - Ingenieria.cuantas(_simulacion, BANDO, datos)
	for zona in tramos:
		var cabe := quedan > 0 and dinero >= datos.costo and _simulacion.ingenieria.impedimento(
			_simulacion, datos, BANDO, zona) == Simulacion.Impedimento.NINGUNO
		caben.append(cabe)
		if cabe:
			quedan -= 1
			dinero -= datos.costo
	return caben


## Con Mayús se encadenan varias sin volver a pulsar la tecla. De un trazo con varios
## ingenieros, cada uno empieza por un tramo distinto y al terminar ayuda a los demás.
func _fortificar_en(en_pantalla: Vector2, seguir: bool) -> void:
	var datos := _por_fortificar()
	var tramos := _tramos_en(en_pantalla)
	_inicio_trazo = Vector2.INF
	var caben := _cuales_caben(tramos)
	var buenos: Array[Rect2i] = []
	for i in tramos.size():
		if caben[i]:
			buenos.append(tramos[i])
	if buenos.is_empty():
		avisar_defensa(_simulacion.ingenieria.impedimento(_simulacion, datos, BANDO, tramos[0]))
		return
	var ingenieros := _ingenieros()
	if buenos.size() == 1:
		_mandar(Orden.fortificar(BANDO, ingenieros, _fortificando, _a_lo_alto(buenos[0]), Rect2(buenos[0]).get_center(), seguir))
	else:
		for i in ingenieros.size():
			var primero := i * buenos.size() / ingenieros.size()
			for k in buenos.size():
				var zona := buenos[(primero + k) % buenos.size()]
				_mandar(Orden.fortificar(BANDO, [ingenieros[i]], _fortificando, _a_lo_alto(zona),
					Rect2(zona).get_center(), seguir or k > 0))
	for zona in buenos:
		_vista_ordenes.marcar(Rect2(zona).get_center(), VistaOrdenes.COLOR_ORDEN)
	if tramos.size() > 1:
		var sobran := tramos.size() - buenos.size()
		aviso.emit("%s: %d tramos, %d m%s.%s" % [datos.nombre, buenos.size(), buenos.size() * datos.largo,
			", %d suministros" % (datos.costo * buenos.size()) if datos.costo else ", gratis",
			" %d no caben." % sobran if sobran else ""])
	if not seguir:
		dejar_de_colocar()


static func _a_lo_alto(zona: Rect2i) -> bool:
	return zona.size.y > zona.size.x


## Cada soldado elegido cava su pozo donde está. Con Mayús, al llegar a donde va.
func atrincherar(encadenar := false) -> void:
	var a_pie: PackedInt32Array = []
	for unidad in _elegidos():
		if not unidad.datos.es_vehiculo:
			a_pie.append(unidad.id)
	if a_pie.is_empty():
		if not _seleccion.esta_vacia():
			aviso.emit("Solo los soldados pueden atrincherarse.")
		return
	_dejar_de_elegir()
	_mandar(Orden.atrincherarse(BANDO, a_pie, encadenar))
	aviso.emit("Cavan donde están: %d s cada quien. Cualquier orden los detiene." % Ingenieria.POZO.duracion)


## Vuelven corriendo, sin tirar, al hospital o a la base que más les convenga.
func replegar() -> void:
	var elegidos := _elegidos()
	if elegidos.is_empty():
		return
	_dejar_de_elegir()
	var refugio := Repliegue.refugio(_simulacion, elegidos[0])
	if refugio == null:
		aviso.emit("No queda a dónde replegarse.")
		return
	_mandar(Orden.replegar(BANDO, _seleccion.ids()))
	_vista_ordenes.marcar(refugio.fachada(elegidos[0].posicion), VistaOrdenes.COLOR_ORDEN)
	aviso.emit("Se repliegan: %s. No tiran hasta llegar; cualquier orden los detiene." % refugio.datos.nombre)


## Los elegidos quedan a disposición de los comandantes. Si ya lo estaban todos, dejan de estarlo.
func reserva() -> void:
	var elegidos := _elegidos()
	if elegidos.is_empty():
		return
	var entran := not Mando.a_su_cargo(elegidos)
	_mandar(Orden.reserva(BANDO, _seleccion.ids(), entran))
	aviso.emit("En reserva: tus comandantes los mandan a donde pidan ayuda. Cualquier orden tuya los saca." if entran
		else "Fuera de la reserva: solo se mueven si tú lo dices.")


## Los elegidos quedan como una sola escuadra: así se parte una o se juntan varias.
func hacer_escuadra() -> void:
	var ids := _seleccion.ids()
	if ids.is_empty():
		return
	_mandar(Orden.hacer_escuadra(BANDO, ids))
	aviso.emit("Pelotón nuevo: %d juntos. Con un clic en uno se eligen todos." % ids.size() if ids.size() > 1
		else "Va por su cuenta: ya no se elige con su pelotón.")


## Por qué una defensa no se puede poner.
func avisar_defensa(motivo: Simulacion.Impedimento) -> void:
	aviso.emit(SIN_LUGAR_PARA_DEFENSA if motivo == Simulacion.Impedimento.OCUPADO else MOTIVOS[motivo])


## La defensa que el jugador conoce bajo el cursor, o null.
func defensa_en(en_pantalla: Vector2) -> Defensa:
	var celda := Vector2i(_camara.punto_en_suelo(en_pantalla).floor())
	var elegida: Defensa = null
	# Primero lo que está encima, salvo que solo a la de abajo le falte algo.
	for defensa: Defensa in [_simulacion.ingenieria.techo_en(celda), _simulacion.ingenieria.en_celda(celda)]:
		if defensa and defensa.la_conoce(BANDO) and (elegida == null or (elegida.terminada() and not defensa.terminada())):
			elegida = defensa
	return elegida


## Los ingenieros van a esa defensa: terminan la propia a medias y quitan la del
## rival. Devuelve a los demás, que solo caminan hasta ahí.
func _mandar_ingenieros(ids: PackedInt32Array, defensa: Defensa, encadenar: bool) -> PackedInt32Array:
	var ingenieros := _ingenieros()
	if defensa.bando == BANDO and defensa.terminada():
		return ids
	if defensa.bando == BANDO and defensa.datos == Ingenieria.POZO:
		# Cada quien cava el suyo: para terminar uno a medias basta con ir ahí.
		return ids
	if ingenieros.is_empty():
		if defensa.bando != BANDO and defensa.datos.es_mina():
			aviso.emit("Ahí hay minas: manda a un ingeniero a quitarlas.")
		return ids
	if defensa.bando == BANDO:
		var cual := _simulacion.unidad(ingenieros[0]).datos.defensas.find(defensa.datos)
		_mandar(Orden.fortificar(BANDO, ingenieros, cual, defensa.zona.size.y > defensa.zona.size.x,
			defensa.centro(), encadenar))
	else:
		_mandar(Orden.retirar(BANDO, ingenieros, defensa.id, encadenar))
	_vista_ordenes.marcar(defensa.centro(), VistaOrdenes.COLOR_ORDEN)
	var otros: PackedInt32Array = []
	for id in ids:
		if not ingenieros.has(id):
			otros.append(id)
	return otros


## Recluta en el edificio elegido. Sin edificio, o si no tiene ese soldado, no hace nada.
func reclutar(cual: int) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio == null or cual >= edificio.datos.opciones():
		return
	var motivo := _simulacion.impedimento_recluta(edificio, cual)
	if motivo != Simulacion.Impedimento.NINGUNO:
		aviso.emit(MOTIVOS[motivo])
		return
	_mandar(Orden.reclutar(BANDO, edificio.id, cual))


## El edificio elegido pide eso una y otra vez, hasta que se le diga lo mismo de nuevo o -1.
func repetir(cual: int) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio == null or not edificio.terminado() or cual >= edificio.datos.opciones():
		return
	_mandar(Orden.repetir(BANDO, edificio.id, -1 if edificio.repite == cual else cual))


## Le compra esa mejora al edificio elegido, o deja de prepararla.
func mejorar(cual: int) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio == null:
		return
	var motivo := Simulacion.Impedimento.NINGUNO if edificio.mejora == cual else _simulacion.impedimento_mejora(edificio, cual)
	if motivo != Simulacion.Impedimento.NINGUNO:
		aviso.emit(MOTIVOS[motivo])
		return
	_mandar(Orden.mejorar(BANDO, edificio.id, cual))


func desmontar() -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio == null:
		return
	var motivo := _simulacion.impedimento_desmontar(edificio)
	if motivo != Simulacion.Impedimento.NINGUNO:
		aviso.emit(MOTIVOS[motivo])
		return
	aviso.emit("Desmontaste tu %s: recuperas %d." % [edificio.datos.nombre.to_lower(), _simulacion.rescate_de(edificio)])
	_mandar(Orden.desmontar(BANDO, edificio.id))


## Pone a ese candidato al mando desde el edificio elegido.
func designar(cual: int) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio == null:
		return
	var motivo := _simulacion.mando.impedimento(_simulacion, edificio, cual)
	if motivo != Simulacion.Impedimento.NINGUNO:
		aviso.emit(MOTIVOS[motivo])
		return
	_mandar(Orden.designar(BANDO, edificio.id, cual))


func relevar() -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio:
		_mandar(Orden.relevar(BANDO, Mando.rama_de(edificio)))


## Hasta dónde decide sin preguntar quien manda desde el edificio elegido.
func permitir(hasta: int) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio:
		_mandar(Orden.permiso(BANDO, Mando.rama_de(edificio), hasta))


func contestar(peticion: int, si: bool) -> void:
	_mandar(Orden.contestar(BANDO, peticion, si))


## Elige el edificio desde el que se dirige esa rama. Si no hay, dice cuál construir y devuelve falso.
func abrir_mando(rama: int) -> bool:
	var suyo := _simulacion.mando.oficial(BANDO, rama)
	var mejor: Edificio = null
	for edificio in _simulacion.edificios:
		if edificio.bando == BANDO and edificio.vida > 0.0 and Mando.rama_de(edificio) == rama and (mejor == null
				or (suyo and edificio.id == suyo.edificio) or (suyo == null and edificio.terminado() and not mejor.terminado())):
			mejor = edificio
	if mejor == null:
		aviso.emit("Primero construye %s: desde ahí se designa a quien dirige %s." % [Radio.SEDES[rama], Radio.QUE_DIRIGE[rama]])
		return false
	_dejar_de_elegir()
	dejar_de_colocar()
	_seleccion.elegir_edificio(mejor.id)
	_camara.ir_a(mejor.centro())
	return true


func cancelar_recluta() -> void:
	_mandar(Orden.cancelar_recluta(BANDO, _seleccion.edificio))


## Pide a dónde va un avión o un helicóptero, o dice por qué no se puede.
func pedir_aire(cual: int) -> void:
	var motivo := _simulacion.aviacion.impedimento(_simulacion, BANDO, cual, _camara.foco())
	if motivo != Simulacion.Impedimento.NINGUNO:
		_avisar_aire(cual, motivo)
		return
	_cancelar_caja()
	_dejar_de_elegir()
	dejar_de_colocar()
	_pidiendo = cual


func _avisar_aire(cual: int, motivo: Simulacion.Impedimento) -> void:
	aviso.emit("%s: listo en %d s." % [Aviacion.CATALOGO[cual].nombre,
		ceili(float(_simulacion.aviacion.listo_en[BANDO][cual] - _simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO)]
		if motivo == Simulacion.Impedimento.EN_ESPERA
		else "Ese lugar está fuera del mapa." if motivo == Simulacion.Impedimento.OCUPADO else MOTIVOS[motivo])


## Hacia dónde cruza: a lo largo del trazo o, con un clic, desde el Puesto.
func _rumbo_del_avion(centro: Vector2, hasta: Vector2) -> Vector2:
	if _inicio_franja != Vector2.INF and centro.distance_to(hasta) > TRAZO_MINIMO:
		return centro.direction_to(hasta)
	var puesto := _simulacion.nucleo(BANDO)
	return puesto.centro().direction_to(centro) if puesto else Vector2.RIGHT


func _apuntar_aire() -> void:
	_vista_ordenes.aire_previo = {}
	if _pidiendo == -1:
		return
	var punto := _camara.punto_en_suelo(_raton)
	var centro := punto if _inicio_franja == Vector2.INF else _inicio_franja
	_vista_ordenes.aire_previo = {datos = Aviacion.CATALOGO[_pidiendo], centro = centro, rumbo = _rumbo_del_avion(centro, punto),
		mal = _simulacion.aviacion.impedimento(_simulacion, BANDO, _pidiendo, centro) != Simulacion.Impedimento.NINGUNO}


func _pedir_aire_en(centro: Vector2, hasta: Vector2) -> void:
	var cual := _pidiendo
	var rumbo := _rumbo_del_avion(centro, hasta)
	_inicio_franja = Vector2.INF
	var motivo := _simulacion.aviacion.impedimento(_simulacion, BANDO, cual, centro)
	if motivo != Simulacion.Impedimento.NINGUNO:
		_avisar_aire(cual, motivo)
		return
	dejar_de_colocar()
	_mandar(Orden.aereo(BANDO, cual, centro, rumbo.angle()))
	_vista_ordenes.marcar(centro, VistaOrdenes.COLOR_ATAQUE)


## Volar uno mismo el dron del primer operador elegido que lo tenga listo.
func pedir_pilotar() -> void:
	var operadores := _operadores()
	if operadores.is_empty():
		aviso.emit("Elige primero a un operador de dron.")
		return
	var motivo := _sin_dron(operadores)
	if motivo:
		aviso.emit(motivo)
		return
	dejar_de_colocar()
	_dejar_de_elegir()
	for id in operadores:
		if Vuelo.disponible(_simulacion, _simulacion.unidad(id)):
			pilotar.emit(id)
			return


## Si el siguiente clic coloca algo, en vez de elegir.
func _coloca_algo() -> bool:
	return _colocando != -1 or _fortificando != -1 or _pidiendo != -1


func dejar_de_colocar() -> void:
	_colocando = -1
	_fortificando = -1
	_pidiendo = -1
	_inicio_franja = Vector2.INF
	_inicio_trazo = Vector2.INF
	_vista_defensas.ocultar_silueta()
	_vista_edificios.ocultar_silueta()


func _por_colocar() -> DatosEdificio:
	return _simulacion.construibles[BANDO][_colocando]


## Primera celda del edificio para que quede centrado bajo el cursor.
func _esquina_en(en_pantalla: Vector2) -> Vector2i:
	return Vector2i((_camara.punto_en_suelo(en_pantalla) - Vector2(_por_colocar().huella(_giro)) / 2.0).round())


func _construir_en(en_pantalla: Vector2, seguir: bool) -> void:
	var datos := _por_colocar()
	var esquina := _esquina_en(en_pantalla)
	var motivo := _simulacion.impedimento(datos, BANDO, esquina, _giro)
	if motivo != Simulacion.Impedimento.NINGUNO:
		aviso.emit(MOTIVOS[motivo])
		return
	_mandar(Orden.construir(BANDO, _colocando, esquina, _giro))
	_vista_ordenes.marcar(Vector2(esquina) + Vector2(datos.huella(_giro)) / 2.0, VistaOrdenes.COLOR_ORDEN)
	if not seguir:
		dejar_de_colocar()


func _unhandled_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	var tecla := evento as InputEventKey
	if boton:
		if boton.button_index == MOUSE_BUTTON_LEFT:
			if boton.pressed:
				_empezar(boton)
			elif _inicio_trazo != Vector2.INF:
				_raton = boton.position
				if _fortificando != -1 and not _ingenieros().is_empty():
					_fortificar_en(boton.position, boton.shift_pressed)
			elif _inicio_franja != Vector2.INF:
				_pedir_aire_en(_inicio_franja, _camara.punto_en_suelo(boton.position))
			elif _inicio_linea != Vector2.INF and _linea_peleando:
				_raton = boton.position
				_soltar_linea()
			elif _inicio_frente != Vector2.INF:
				_orientar_a(_camara.punto_en_suelo(boton.position))
			elif _inicio_fuego != Vector2.INF:
				_raton = boton.position
				_eligiendo_fuego = boton.shift_pressed
				_bombardear_en(_camara.punto_en_suelo(_raton), boton.shift_pressed)
			elif _centro_zona != Vector2.INF:
				_raton = boton.position
				_patrullar_en(_centro_zona, _radio_zona(_camara.punto_en_suelo(_raton)), boton.shift_pressed)
			elif _presionado:
				_terminar(boton)
		elif boton.button_index == MOUSE_BUTTON_RIGHT and not boton.pressed:
			if _inicio_linea != Vector2.INF and not _linea_peleando:
				_raton = boton.position
				_soltar_linea()
		elif boton.button_index == MOUSE_BUTTON_RIGHT:
			_raton = boton.position
			_inicio_linea = Vector2.INF
			if _coloca_algo():
				dejar_de_colocar()
			elif modo():
				_dejar_de_elegir()
			elif boton.ctrl_pressed:
				_derribar_en(boton.position, boton.shift_pressed)
			else:
				_ordenar_en(boton.position, Orden.Tipo.MOVER, boton.shift_pressed)
	elif evento is InputEventMouseMotion:
		_raton = evento.position
		if _presionado and _raton.distance_to(_inicio_pantalla) > ARRASTRE_MINIMO:
			_es_caja = true
	elif evento.is_action_pressed(&"orden_alto"):
		alto()
	elif evento.is_action_pressed(&"orden_mantener"):
		mantener()
	elif evento.is_action_pressed(&"orden_avanzar"):
		avanzar()
	elif evento.is_action_pressed(&"girar_defensa"):
		if _colocando != -1:
			_giro = (_giro + 1) % 4
		else:
			_vertical = not _vertical
	elif evento.is_action_pressed(&"orden_dron"):
		pedir_dron()
	elif evento.is_action_pressed(&"apoyo_avion"):
		pedir_aire(Aviacion.AVION)
	elif evento.is_action_pressed(&"apoyo_helicoptero"):
		pedir_aire(Aviacion.HELICOPTERO)
	elif evento.is_action_pressed(&"apoyo_paracaidistas"):
		pedir_aire(Aviacion.PARACAIDISTAS)
	elif evento.is_action_pressed(&"volar_dron"):
		pedir_pilotar()
	elif evento.is_action_pressed(&"orden_bombardear"):
		bombardear()
	elif evento.is_action_pressed(&"orden_patrullar"):
		patrullar()
	elif evento.is_action_pressed(&"orden_granada"):
		pedir_granada(Granadas.FRAGMENTACION)
	elif evento.is_action_pressed(&"orden_humo"):
		pedir_granada(Granadas.HUMO)
	elif evento.is_action_pressed(&"orden_alto_el_fuego"):
		alternar_fuego()
	elif evento.is_action_pressed(&"orden_orientar"):
		pedir_orientar()
	elif evento.is_action_pressed(&"orden_atrincherar"):
		atrincherar(tecla != null and tecla.shift_pressed)
	elif evento.is_action_pressed(&"orden_escuadra"):
		hacer_escuadra()
	elif evento.is_action_pressed(&"orden_replegar"):
		replegar()
	elif evento.is_action_pressed(&"orden_reserva"):
		reserva()
	elif evento.is_action_pressed(&"orden_bajar"):
		bajar(tecla != null and tecla.shift_pressed)
	elif evento.is_action_pressed(&"cancelar"):
		# Si no había nada que cancelar, Esc abre el menú.
		if modo() or _coloca_algo():
			get_viewport().set_input_as_handled()
		_dejar_de_elegir()
		dejar_de_colocar()
	elif TECLAS_CONSTRUIR.any(func(accion: StringName) -> bool: return evento.is_action_pressed(accion)):
		colocar(TECLAS_CONSTRUIR.find_custom(
			func(accion: StringName) -> bool: return evento.is_action_pressed(accion)))
	elif TECLAS_RECLUTAR.any(func(accion: StringName) -> bool: return evento.is_action_pressed(accion)):
		# Las mismas teclas: en un edificio reclutan y con un ingeniero, fortifican.
		var cual := TECLAS_RECLUTAR.find_custom(func(accion: StringName) -> bool: return evento.is_action_pressed(accion))
		if _seleccion.edificio:
			# Donde salen vehículos, con Mayús va la pareja.
			var suyo := _simulacion.edificio(_seleccion.edificio)
			var que := -1
			if suyo and tecla and tecla.shift_pressed:
				que = cual + suyo.datos.recluta.size()
			elif suyo and cual < suyo.datos.primeros().size():
				que = suyo.datos.primeros()[cual]
			if que != -1 and tecla and tecla.ctrl_pressed:
				repetir(que)
			elif que != -1:
				reclutar(que)
		else:
			if TECLAS_RECLUTAR[cual] == TECLA_CASA:
				pedir_casa()
			else:
				fortificar(cual if cual < TECLAS_RECLUTAR.find(TECLA_CASA) else cual - 1)
	elif tecla and tecla.pressed and not tecla.echo:
		var numero := tecla.physical_keycode - KEY_0
		if numero >= 1 and numero <= 9:
			if tecla.ctrl_pressed:
				formar_grupo(numero)
			else:
				llamar_grupo(numero)


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancelar_caja()
		_inicio_linea = Vector2.INF


func _empezar(boton: InputEventMouseButton) -> void:
	_raton = boton.position
	_inicio_linea = Vector2.INF
	if _colocando != -1:
		_construir_en(boton.position, boton.shift_pressed)
		return
	if _fortificando != -1 and not _ingenieros().is_empty():
		# Se pone al soltar: arrastrando se traza una línea.
		_inicio_trazo = _camara.punto_en_suelo(boton.position)
		return
	if _pidiendo == Aviacion.AVION:
		_inicio_franja = _camara.punto_en_suelo(boton.position)
		return
	if _pidiendo != -1:
		_pedir_aire_en(_camara.punto_en_suelo(boton.position), Vector2.INF)
		return
	if _eligiendo_avance:
		# Con Mayús se pueden encadenar varios sin volver a pulsar A.
		_eligiendo_avance = boton.shift_pressed
		_ordenar_en(boton.position, Orden.Tipo.AVANZAR, boton.shift_pressed)
		return
	if _eligiendo_zona:
		_centro_zona = _camara.punto_en_suelo(boton.position)
		return
	if _eligiendo_dron:
		_eligiendo_dron = false
		_volar_a(_camara.punto_en_suelo(boton.position))
		return
	if _eligiendo_fuego:
		_inicio_fuego = _camara.punto_en_suelo(boton.position)
		return
	if _lanzando != -1:
		_lanzar_a(_blanco_de_granada(boton.position), boton.shift_pressed)
		return
	if _eligiendo_casa:
		_fortificar_casa_en(boton.position, boton.shift_pressed)
		return
	if _orientando:
		_inicio_frente = _camara.punto_en_suelo(boton.position)
		return
	if boton.double_click:
		_elegir_tipo(boton.position, boton.shift_pressed)
		return
	_presionado = true
	_inicio_pantalla = boton.position
	_inicio_suelo = _camara.punto_en_suelo(boton.position)


func _terminar(boton: InputEventMouseButton) -> void:
	_raton = boton.position
	if _es_caja:
		var dentro := con_su_escuadra(unidades_en(_caja()))
		if boton.shift_pressed:
			_seleccion.sumar(dentro)
		else:
			_seleccion.elegir(dentro)
	else:
		var id := unidad_en(boton.position)
		if boton.shift_pressed:
			if id:
				_seleccion.alternar_juntas([id] if boton.alt_pressed else con_su_escuadra([id]))
		elif id:
			_seleccion.elegir([id] if boton.alt_pressed else con_su_escuadra([id]))
		else:
			var edificio := edificio_en(boton.position, BANDO)
			_seleccion.elegir_edificio(edificio.id if edificio else 0)
			if edificio == null:
				# Clic en una casa: los que están dentro.
				_seleccion.elegir(_ocupantes_en(boton.position))
	_cancelar_caja()


## Esos y los demás de sus escuadras. Con Alt se elige a uno solo.
func con_su_escuadra(ids: PackedInt32Array) -> PackedInt32Array:
	var escuadras: Dictionary[int, bool] = {}
	for id in ids:
		var unidad := _simulacion.unidad(id)
		if unidad and unidad.escuadra:
			escuadras[unidad.escuadra] = true
	var salen := ids.duplicate()
	if escuadras:
		for unidad in _simulacion.unidades:
			if unidad.bando == BANDO and escuadras.has(unidad.escuadra) and not salen.has(unidad.id):
				salen.append(unidad.id)
	return salen


## Se abrió el menú: lo que se arrastraba se suelta.
func soltar_raton() -> void:
	_cancelar_caja()
	_centro_zona = Vector2.INF
	_inicio_fuego = Vector2.INF
	_inicio_frente = Vector2.INF
	_inicio_franja = Vector2.INF
	_inicio_trazo = Vector2.INF
	_inicio_linea = Vector2.INF


func _cancelar_caja() -> void:
	_presionado = false
	_es_caja = false
	queue_redraw()


func _elegir_tipo(en_pantalla: Vector2, sumar: bool) -> void:
	var id := unidad_en(en_pantalla)
	if not id:
		return
	var tipo := _simulacion.unidad(id).datos
	var iguales: PackedInt32Array = []
	for visible_id in unidades_en(get_viewport_rect()):
		if _simulacion.unidad(visible_id).datos == tipo:
			iguales.append(visible_id)
	if sumar:
		_seleccion.sumar(iguales)
	else:
		_seleccion.elegir(iguales)


## Sobre un enemigo siempre es atacar; en el suelo, lo que diga "tipo".
func _ordenar_en(en_pantalla: Vector2, tipo: Orden.Tipo, encadenar: bool) -> void:
	if _seleccion.edificio:
		_reunir_en(en_pantalla)
	if _seleccion.esta_vacia():
		return
	var ids := _seleccion.ids()
	var enemigo := unidad_en(en_pantalla, RIVAL)
	if (enemigo or edificio_en(en_pantalla, RIVAL)) and Array(ids).all(func(id: int) -> bool:
			return Acarreo.es_camion(_simulacion.unidad(id).datos)):
		aviso.emit("El camión no va armado.")
		return
	if enemigo:
		ids = _estrellar_dron(ids, enemigo)
		if ids.is_empty():
			return
		_mandar(Orden.atacar(BANDO, ids, enemigo, encadenar))
		_vista_ordenes.marcar(_simulacion.unidad(enemigo).posicion, VistaOrdenes.COLOR_ATAQUE)
		return
	var edificio := edificio_en(en_pantalla, RIVAL)
	if edificio:
		_mandar(Orden.atacar(BANDO, ids, edificio.id, encadenar))
		_vista_ordenes.marcar(edificio.fachada(_simulacion.unidad(ids[0]).posicion),
			VistaOrdenes.COLOR_ATAQUE)
		return
	if tipo == Orden.Tipo.MOVER and _subir_en(en_pantalla, encadenar):
		return
	var caido := herido_en(en_pantalla)
	if caido and tipo == Orden.Tipo.MOVER:
		ids = _mandar_medicos(ids, caido, encadenar)
		if ids.is_empty():
			return
	var defensa := defensa_en(en_pantalla)
	if defensa and tipo == Orden.Tipo.MOVER:
		ids = _mandar_ingenieros(ids, defensa, encadenar)
		if ids.is_empty():
			return
	if tipo == Orden.Tipo.MOVER:
		ids = _reparar_en(ids, en_pantalla, encadenar)
		if ids.is_empty():
			return
	if tipo == Orden.Tipo.MOVER and _entrar_en(en_pantalla, encadenar):
		return
	# Salen de inmediato. Si después arrastra, al soltar se les cambia por formarse ahí.
	_inicio_linea = _camara.punto_en_suelo(en_pantalla)
	_de_la_linea = ids
	_linea_peleando = tipo == Orden.Tipo.AVANZAR
	_linea_encadena = encadenar
	if not encadenar:
		_mandar_a(_inicio_linea, ids, tipo, false)


## La orden de formarse que saldría con el cursor donde está, o null si no se ha arrastrado.
func _orden_de_linea() -> Orden:
	var hasta := _camara.punto_en_suelo(_raton)
	if _inicio_linea == Vector2.INF or _inicio_linea.distance_to(hasta) < LINEA_MINIMA \
			or _camara.unproject_position(Vector3(_inicio_linea.x, 0.0, _inicio_linea.y)).distance_to(_raton) < LINEA_MINIMA_EN_PANTALLA:
		return null
	return Orden.formar(BANDO, _de_la_linea, _inicio_linea, hasta, _linea_peleando, _linea_encadena)


## Enseña dónde quedaría cada quien si se soltara ahora.
func _trazar_linea() -> void:
	var orden := _orden_de_linea()
	if orden == null:
		_vista_ordenes.linea_previa = {}
		return
	var trazo := orden.trazo()
	var previa := _vista_ordenes.linea_previa
	if previa and previa.trazo == trazo and _simulacion.tick - previa.tick < Simulacion.TICKS_POR_SEGUNDO / 4:
		return
	_vista_ordenes.linea_previa = {trazo = trazo, tick = _simulacion.tick, peleando = _linea_peleando,
		lugares = _simulacion.en_linea(_de_la_linea, trazo[0], trazo[1])}


func _soltar_linea() -> void:
	var orden := _orden_de_linea()
	if orden:
		# Ya contestaron al salir: aquí solo se corrige a dónde van.
		_simulacion.ordenar(orden)
	elif _linea_encadena:
		_mandar_a(_inicio_linea, _de_la_linea, Orden.Tipo.AVANZAR if _linea_peleando else Orden.Tipo.MOVER, true)
	_inicio_linea = Vector2.INF
	_vista_ordenes.linea_previa = {}


## A ese lugar, sin importar qué haya en él.
func _mandar(orden: Orden) -> void:
	_simulacion.ordenar(orden)
	ordeno.emit()


func _mandar_a(punto: Vector2, ids: PackedInt32Array, tipo: Orden.Tipo, encadenar: bool) -> void:
	var bandera := _simulacion.economia.punto_en(punto)
	if _simulacion.mapa.esta_cerrada(Vector2i(punto.floor())):
		aviso.emit(MOTIVOS[Simulacion.Impedimento.ZONA_CERRADA])
	elif bandera and bandera.bando != BANDO:
		if Array(ids).all(func(id: int) -> bool: return Acarreo.es_camion(_simulacion.unidad(id).datos)):
			aviso.emit("Ese punto no es tuyo: el camión solo carga en los que ya capturaste.")
		elif not Array(ids).any(func(id: int) -> bool: return _simulacion.unidad(id).datos.captura):
			if not _simulacion.zonas.activa:
				aviso.emit("Solo los fusileros capturan puntos.")
	var color := VistaOrdenes.COLOR_ORDEN
	if tipo == Orden.Tipo.AVANZAR:
		_mandar(Orden.avanzar(BANDO, ids, punto, encadenar))
		color = VistaOrdenes.COLOR_ATAQUE
	else:
		_mandar(Orden.mover(BANDO, ids, punto, encadenar))
	# Si ahí no se puede pisar, la marca aparece donde de verdad irán.
	var posible := _simulacion.destino_posible(ids[0], punto)
	if _simulacion.mapa.es_zanja(Vector2i(posible.floor())):
		_vista_ordenes.marcar(posible, color)
	elif posible.distance_to(punto) > 1.0:
		_vista_ordenes.marcar(posible, VistaOrdenes.COLOR_DESVIO)
	else:
		_vista_ordenes.marcar(punto, color)


## La casa en pie bajo el cursor si alguno de los elegidos cabe en una, o 0.
func _casa_para_entrar(en_pantalla: Vector2) -> int:
	if not Array(_seleccion.ids()).any(func(id: int) -> bool:
			var unidad := _simulacion.unidad(id)
			return unidad != null and Guarnicion.puede_entrar(unidad.datos)):
		return 0
	var casa := casa_en(en_pantalla)
	return casa.id if casa else 0


## Devuelve si ahí hay una casa y los elegidos van a entrar.
func _entrar_en(en_pantalla: Vector2, encadenar: bool) -> bool:
	var casa := _simulacion.casa(_casa_para_entrar(en_pantalla))
	if casa == null:
		return false
	var arriba := _por_subir_a_azotea(casa)
	if not arriba.is_empty() and not encadenar:
		if casa.con_azotea():
			_mandar(Orden.azotea(BANDO, arriba, _sube_alguno(arriba)))
		else:
			aviso.emit("Esa casa no tiene azotea a la que subir." if not Casa.techo_plano(casa.zona)
				else "La azotea de esa casa ya se vino abajo.")
		return true
	var ids := _seleccion.ids()
	_mandar(Orden.entrar(BANDO, ids, casa.id, encadenar))
	_vista_ordenes.marcar(casa.fachada(_simulacion.unidad(ids[0]).posicion), VistaOrdenes.COLOR_ORDEN)
	var caben := casa.cupo()
	for unidad in Guarnicion.destinados(_simulacion, casa, BANDO):
		caben -= int(not ids.has(unidad.id))
	var quieren := 0
	for id in ids:
		quieren += int(Guarnicion.puede_entrar(_simulacion.unidad(id).datos))
	if quieren > caben:
		aviso.emit("Ya no cabe nadie más en esa casa." if caben <= 0
			else "Solo caben %d más: los demás esperan junto a la casa." % caben)
	elif quieren < ids.size():
		aviso.emit("Los vehículos y los morteros no caben: esperan junto a la casa.")
	return true


## Las casas que se ven por dentro: donde hay elegidos y la que está bajo el cursor si se
## ve a alguien en ella. Con gente a la vista en la azotea no se abre: taparía a los de arriba.
func casas_abiertas() -> Array[Casa]:
	var suyas: Array[Casa] = []
	var apuntada := casa_en(_raton) if not _es_caja else null
	var con_gente: Dictionary[int, bool] = {}
	var con_azotea: Dictionary[int, bool] = {}
	for unidad in _simulacion.unidades:
		if unidad.dentro == 0 or not VistaUnidades.la_ve_el_jugador(_simulacion, unidad):
			continue
		if unidad.en_azotea:
			con_azotea[unidad.dentro] = true
		elif _seleccion.contiene(unidad.id) or (apuntada and unidad.dentro == apuntada.id):
			con_gente[unidad.dentro] = true
	for id in con_gente:
		if not con_azotea.has(id) and suyas.size() < CASAS_ABIERTAS:
			suyas.append(_simulacion.casa(id))
	return suyas


## Los propios que están dentro de la casa bajo el cursor.
func _ocupantes_en(en_pantalla: Vector2) -> PackedInt32Array:
	var dentro: PackedInt32Array = []
	var casa := casa_en(en_pantalla)
	if casa:
		for unidad in Guarnicion.ocupantes(_simulacion, casa):
			if unidad.bando == BANDO:
				dentro.append(unidad.id)
	return dentro


## Los operadores elegidos.
func _operadores() -> PackedInt32Array:
	var suyos: PackedInt32Array = []
	for id in _seleccion.ids():
		var unidad := _simulacion.unidad(id)
		if unidad and unidad.datos.dron:
			suyos.append(id)
	return suyos


## Se pulsó D. Si no hay dron que mandar, dice por qué.
func pedir_dron() -> void:
	var operadores := _operadores()
	if operadores.is_empty():
		if not _seleccion.esta_vacia():
			aviso.emit("Solo un operador de dron puede volarlo.")
		return
	var motivo := _sin_dron(operadores)
	if motivo:
		aviso.emit(motivo)
		return
	dejar_de_colocar()
	_dejar_de_elegir()
	_eligiendo_dron = true


## Por qué ninguno de ellos puede mandar un dron ahora, o nada si alguno puede.
func _sin_dron(operadores: PackedInt32Array) -> String:
	var espera := INF
	for id in operadores:
		var unidad := _simulacion.unidad(id)
		if Vuelo.disponible(_simulacion, unidad):
			return ""
		if unidad.dron == 0:
			espera = minf(espera, unidad.dron_listo_en - _simulacion.tick)
	if espera == INF:
		return "El dron va de regreso: ya no tiene batería."
	return "El dron estará listo en %d segundos." % ceili(espera / Simulacion.TICKS_POR_SEGUNDO)


func _volar_a(punto: Vector2) -> void:
	var operadores := _operadores()
	var motivo := _sin_dron(operadores)
	if motivo:
		aviso.emit(motivo)
		return
	_mandar(Orden.dron(BANDO, operadores, punto))
	_vista_ordenes.marcar(punto, VistaOrdenes.COLOR_ORDEN)


## Manda un dron contra ese enemigo. Devuelve a los que no son operadores: ellos
## atacan como siempre.
func _estrellar_dron(ids: PackedInt32Array, enemigo: int) -> PackedInt32Array:
	var operadores := _operadores()
	if operadores.is_empty():
		return ids
	var otros: PackedInt32Array = []
	for id in ids:
		if not operadores.has(id):
			otros.append(id)
	var blanco := _simulacion.unidad(enemigo).posicion
	var motivo := _sin_dron(operadores)
	if motivo.is_empty() and not Array(operadores).any(func(id: int) -> bool:
			var unidad := _simulacion.unidad(id)
			return Vuelo.disponible(_simulacion, unidad) \
				and unidad.posicion.distance_to(blanco) <= unidad.datos.dron.alcance):
		motivo = "Está fuera del alcance del dron: acerca al operador."
	if motivo:
		aviso.emit(motivo)
	else:
		_mandar(Orden.dron(BANDO, operadores, blanco, enemigo))
		var cortan := Vuelo.emisores(_simulacion, BANDO, true)
		if not Array(operadores).any(func(id: int) -> bool:
				return Vuelo.llega(cortan, _simulacion.unidad(id).posicion, blanco)):
			aviso.emit("Ahí hay interferencia: el dron va a caer antes de llegar.")
		_vista_ordenes.marcar(blanco, VistaOrdenes.COLOR_ATAQUE)
	return otros


## Los médicos van por el herido. Devuelve a los demás, que solo caminan hasta ahí.
func _mandar_medicos(ids: PackedInt32Array, caido: Unidad, encadenar: bool) -> PackedInt32Array:
	var medicos: PackedInt32Array = []
	var otros: PackedInt32Array = []
	for id in ids:
		if _simulacion.unidad(id).datos.sana:
			medicos.append(id)
		else:
			otros.append(id)
	if medicos.is_empty():
		return _arrastrar_a(otros, caido, encadenar)
	else:
		_mandar(Orden.atender(BANDO, medicos, caido.id, encadenar))
		_vista_ordenes.marcar(caido.posicion, VistaOrdenes.COLOR_ORDEN)
	return otros


## Sin médicos, el más cercano se lo lleva a quien pueda atenderlo. Devuelve a los demás.
func _arrastrar_a(ids: PackedInt32Array, caido: Unidad, encadenar: bool) -> PackedInt32Array:
	var mejor := 0
	var cerca := INF
	var otros: PackedInt32Array = []
	for id in ids:
		var unidad := _simulacion.unidad(id)
		if Rescate.puede_arrastrar(unidad.datos) and unidad.posicion.distance_to(caido.posicion) < cerca:
			mejor = id
			cerca = unidad.posicion.distance_to(caido.posicion)
	for id in ids:
		if id != mejor:
			otros.append(id)
	if mejor == 0:
		aviso.emit("Solo un médico puede levantarlo, o un soldado a pie llevárselo.")
		return otros
	_mandar(Orden.arrastrar(BANDO, [mejor], caido.id, encadenar))
	_vista_ordenes.marcar(caido.posicion, VistaOrdenes.COLOR_ORDEN)
	if Rescate.donde_atienden(_simulacion, BANDO, caido.posicion) == Vector2.INF:
		aviso.emit("No tienes médico ni Hospital: solo puede ponerlo a cubierto.")
	return otros


## Los ingenieros reparan el puente o el edificio propio dañado que haya ahí, o ayudan en la
## obra. Devuelve a los demás, que solo caminan hasta ahí.
func _reparar_en(ids: PackedInt32Array, en_pantalla: Vector2, encadenar: bool) -> PackedInt32Array:
	var puente := puente_en(en_pantalla)
	var edificio := edificio_en(en_pantalla, BANDO)
	var roto := _simulacion.por_reparar(edificio.id if edificio else puente.id if puente else 0, BANDO)
	if roto == null:
		return ids
	var ingenieros := _ingenieros()
	if ingenieros.is_empty():
		if puente and puente.caido:
			aviso.emit("Ese puente está caído: solo se cruza a pie. Un ingeniero puede repararlo.")
		return ids
	_mandar(Orden.reparar(BANDO, ingenieros, roto.id, encadenar))
	_vista_ordenes.marcar(roto.fachada(_simulacion.unidad(ingenieros[0]).posicion), VistaOrdenes.COLOR_ORDEN)
	var otros: PackedInt32Array = []
	for id in ids:
		if not ingenieros.has(id):
			otros.append(id)
	return otros


## El herido propio bajo el cursor, o null.
func herido_en(en_pantalla: Vector2) -> Unidad:
	var mejor: Unidad = null
	var cerca := maxf(RADIO_CLIC_MINIMO, ANCHO_HERIDO * get_viewport_rect().size.y / _camara.size)
	for caido in _simulacion.heridos:
		var lejos := _camara.unproject_position(
			Vector3(caido.posicion.x, 0.2, caido.posicion.y)).distance_to(en_pantalla)
		if caido.bando == BANDO and lejos < cerca:
			cerca = lejos
			mejor = caido
	return mejor


## Tirar una casa se pide aparte: con el clic normal se entra en ella.
func _derribar_en(en_pantalla: Vector2, encadenar: bool) -> void:
	if _seleccion.esta_vacia():
		return
	var defensa := defensa_en(en_pantalla)
	if defensa and not _ingenieros().is_empty():
		_mandar(Orden.retirar(BANDO, _ingenieros(), defensa.id, encadenar))
		_vista_ordenes.marcar(defensa.centro(), VistaOrdenes.COLOR_ATAQUE)
		return
	var blanco := _por_derribar(en_pantalla)
	if blanco == null:
		aviso.emit("Ahí no hay ninguna casa ni puente que derribar.")
		return
	var ids := _seleccion.ids()
	var pueden: PackedInt32Array = []
	for id in ids:
		if _simulacion.unidad(id).datos.arma.contra_casas > 0.0:
			pueden.append(id)
	if pueden.is_empty():
		aviso.emit("Las balas no lo derriban: hacen falta cohetes, un cañón o artillería.")
		return
	if pueden.size() < ids.size():
		aviso.emit("Van solo los que pueden derribarlo: cohetes, blindados y artillería.")
	_mandar(Orden.atacar(BANDO, pueden, blanco.id, encadenar))
	_vista_ordenes.marcar(blanco.fachada(_simulacion.unidad(pueden[0]).posicion), VistaOrdenes.COLOR_ATAQUE)


## Un clic en el minimapa. Devuelve si sirvió para una orden; si no, mueve la cámara.
func pulsar_minimapa(punto: Vector2, derecho: bool, encadenar: bool) -> bool:
	if derecho:
		if _coloca_algo():
			dejar_de_colocar()
		elif modo():
			_dejar_de_elegir()
		else:
			_reunir_a(punto)
			if not _seleccion.esta_vacia():
				_mandar_a(punto, _seleccion.ids(), Orden.Tipo.MOVER, encadenar)
		return true
	if _pidiendo != -1:
		_pedir_aire_en(punto, punto)
	elif _eligiendo_avance:
		_eligiendo_avance = encadenar
		_mandar_a(punto, _seleccion.ids(), Orden.Tipo.AVANZAR, encadenar)
	elif _eligiendo_zona:
		_patrullar_en(punto, Patrullas.RADIO_NORMAL, encadenar)
	elif _eligiendo_dron:
		_eligiendo_dron = false
		_volar_a(punto)
	elif _eligiendo_fuego:
		_eligiendo_fuego = encadenar
		_bombardear_en(punto, encadenar)
	elif _lanzando != -1:
		_lanzar_a(punto, encadenar)
	elif _orientando:
		_orientar_a(punto)
	elif _eligiendo_casa:
		aviso.emit("Haz clic en la casa, no en el minimapa.")
	else:
		return false
	return true


func _reunir_en(en_pantalla: Vector2) -> void:
	_reunir_a(_camara.punto_en_suelo(en_pantalla))


func _reunir_a(punto: Vector2) -> void:
	var edificio := _simulacion.edificio(_seleccion.edificio)
	if edificio and edificio.datos.opciones() > 0:
		_mandar(Orden.reunir(BANDO, edificio.id, punto))
		_vista_ordenes.marcar(punto, VistaOrdenes.COLOR_ORDEN)


func formar_grupo(numero: int) -> void:
	if not _seleccion.esta_vacia():
		_seleccion.guardar_grupo(numero)


## Lo elige o, con "sumar", lo agrega. Dos veces seguidas lleva la cámara con él.
func llamar_grupo(numero: int, sumar := false) -> void:
	# Los heridos siguen en su grupo, pero ahora no obedecen.
	var miembros: PackedInt32Array = []
	for id in _seleccion.grupo(numero):
		if _simulacion.unidad(id):
			miembros.append(id)
	# Por los que van a bordo responde su transporte.
	for pasajero in _simulacion.a_bordo:
		if _seleccion.grupo(numero).has(pasajero.id) and not miembros.has(pasajero.transporte):
			miembros.append(pasajero.transporte)
	if miembros.is_empty():
		return
	if sumar:
		_seleccion.sumar(miembros)
		return
	_seleccion.elegir(miembros)
	var ahora := Time.get_ticks_msec()
	if numero == _ultimo_grupo and ahora - _momento_grupo < DOBLE_PULSACION:
		centrar(miembros)
	_ultimo_grupo = numero
	_momento_grupo = ahora


## Unidad visible de ese bando bajo el cursor, o 0. Si hay varias, la más cercana.
func unidad_en(en_pantalla: Vector2, bando := BANDO, solo_transportes := false) -> int:
	var pixeles_por_metro := get_viewport_rect().size.y / _camara.size
	var mejor := 0
	var mejor_distancia := maxf(RADIO_CLIC_MINIMO, ANCHO_SOLDADO * pixeles_por_metro)
	for unidad in _simulacion.unidades:
		if unidad.bando != bando or not VistaUnidades.la_ve_el_jugador(_simulacion, unidad) \
				or (solo_transportes and not Transporte.lleva_tropa(unidad.datos)):
			continue
		var silueta := _silueta(unidad)
		var cerca := Geometry2D.get_closest_point_to_segment(en_pantalla, silueta[0], silueta[1])
		var distancia := cerca.distance_to(en_pantalla)
		if unidad.datos.es_vehiculo:
			# Es más ancho: cuenta como soldado hasta el borde de su casco.
			distancia *= ANCHO_SOLDADO / unidad.datos.radio
		if distancia < mejor_distancia:
			mejor_distancia = distancia
			mejor = unidad.id
	return mejor


## Edificio en pie de ese bando bajo el cursor, contando toda su altura, o null.
func edificio_en(en_pantalla: Vector2, bando: int) -> Edificio:
	var origen := _camara.project_ray_origin(en_pantalla)
	var direccion := _camara.project_ray_normal(en_pantalla)
	for edificio in _simulacion.edificios:
		var zona := edificio.zona
		var bulto := AABB(Vector3(zona.position.x, 0.0, zona.position.y),
			Vector3(zona.size.x, edificio.datos.altura, zona.size.y))
		if edificio.bando == bando and edificio.vida > 0.0 \
				and (bando == BANDO or edificio.descubierto) \
				and bulto.intersects_ray(origen, direccion) != null:
			return edificio
	return null


## La casa o el puente en pie bajo el cursor, o null.
func _por_derribar(en_pantalla: Vector2) -> Construccion:
	var casa := casa_en(en_pantalla)
	if casa:
		return casa
	var puente := puente_en(en_pantalla)
	return puente if puente and not puente.caido else null


## El puente bajo el cursor, en pie o caído, o null.
func puente_en(en_pantalla: Vector2) -> Puente:
	return _simulacion.puente_en(_camara.punto_en_suelo(en_pantalla))


## La casa en pie bajo el cursor, contando toda su altura, o null.
func casa_en(en_pantalla: Vector2) -> Casa:
	var origen := _camara.project_ray_origin(en_pantalla)
	var direccion := _camara.project_ray_normal(en_pantalla)
	var mejor: Casa = null
	var cerca := INF
	for casa in _simulacion.casas:
		if casa.vida <= 0.0:
			continue
		var bulto := AABB(Vector3(casa.zona.position.x, 0.0, casa.zona.position.y),
			Vector3(casa.zona.size.x, VistaCasas.altura_de(casa.zona), casa.zona.size.y))
		var toque: Variant = bulto.intersects_ray(origen, direccion)
		if toque != null and origen.distance_to(toque) < cerca:
			cerca = origen.distance_to(toque)
			mejor = casa
	return mejor


## Unidades propias que tocan el rectángulo de pantalla, aunque sea en parte.
func unidades_en(zona: Rect2) -> PackedInt32Array:
	var dentro: PackedInt32Array = []
	for unidad in _simulacion.unidades:
		if unidad.bando != BANDO:
			continue
		var silueta := _silueta(unidad)
		if zona.intersects(Rect2(silueta[0], Vector2.ZERO).expand(silueta[1]).grow(2.0)):
			dentro.append(unidad.id)
	return dentro


## Pies y cabeza de la unidad en la pantalla.
func _silueta(unidad: Unidad) -> PackedVector2Array:
	var pies := VistaUnidades.pies_de(_simulacion, unidad, _fraccion)
	return [_camara.unproject_position(pies), _camara.unproject_position(pies + Vector3.UP * unidad.datos.altura)]


func _caja() -> Rect2:
	var esquina := _camara.unproject_position(Vector3(_inicio_suelo.x, 0.0, _inicio_suelo.y))
	return Rect2(esquina, _raton - esquina).abs()


func _draw() -> void:
	if _es_caja:
		draw_rect(_caja(), Color(COLOR_CAJA, 0.12))
		draw_rect(_caja(), Color(COLOR_CAJA, 0.9), false, 1.5)
	for pago in pagos:
		var fuente := get_theme_default_font()
		var sitio := _camara.unproject_position(Vector3(pago.lugar.x, 0.0, pago.lugar.y)) + Vector2(-110.0, 26.0)
		draw_string_outline(fuente, sitio, pago.texto, HORIZONTAL_ALIGNMENT_CENTER, 220.0, TAMANO_PAGO, 7, Color(0, 0, 0, 0.85))
		draw_string(fuente, sitio, pago.texto, HORIZONTAL_ALIGNMENT_CENTER, 220.0, TAMANO_PAGO, Estilo.AMARILLO if pago.propio else Estilo.HUESO)
	if motivo_fuego:
		_escribir_junto([motivo_fuego], [EstadoTropa.COLOR_NORMAL if motivo_fuego.contains("a tiro") or motivo_fuego == "A tiro"
			else EstadoTropa.COLOR_FUEGO])
	if rotulo_area:
		_escribir_junto([rotulo_area], [EstadoTropa.COLOR_NORMAL])
	if rotulo_obra:
		_escribir_junto(rotulo_obra, [Estilo.AMARILLO,
			Estilo.HUESO if rotulo_obra[1].begins_with("Clic") else EstadoTropa.COLOR_FUEGO])


## Unos renglones junto al cursor, sobre fondo oscuro y sin salirse de la pantalla.
func _escribir_junto(renglones: PackedStringArray, colores: Array[Color]) -> void:
	var letra := get_theme_default_font()
	var ancho := 0.0
	for renglon in renglones:
		ancho = maxf(ancho, letra.get_string_size(renglon, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_MOTIVO).x)
	var marco := Rect2(_raton + Vector2(18.0, 14.0), Vector2(ancho + 16.0, 6.0 + 20.0 * renglones.size()))
	marco.position = marco.position.min(size - marco.size)
	draw_rect(marco, Color(0.03, 0.04, 0.04, 0.88))
	for i in renglones.size():
		draw_string(letra, marco.position + Vector2(8.0, 19.0 + 20.0 * i), renglones[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_MOTIVO, colores[i])
