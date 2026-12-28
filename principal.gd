extends Node3D
## Arranque y ritmo de la partida: avanza la simulación a pasos fijos y
## le pide a la vista que la dibuje en cada cuadro.

## Godot no libera los guiones al salir si este se carga después que la vista.
const _SOLDADO := preload("res://vista/unidades/modelo_soldado.gd")
const _VEHICULO := preload("res://vista/unidades/modelo_vehiculo.gd")
## Si la PC se traba, se pierde tiempo de juego en vez de congelarse para alcanzarlo.
const TICKS_MAXIMOS_POR_CUADRO := 5
## Segundos entre el final y su pantalla, para ver caer el edificio.
const PAUSA_FINAL := 2.5
## Con menos de esta parte de su vida se avisa que una casa ocupada puede caer.
const CASA_POR_CAER := 0.4
## Zoom desde el que se empieza a pintar el terreno de cada quien, y desde el que se pinta del todo.
const FRENTE_DESDE := 34.0
const FRENTE_PLENO := 62.0

@export var datos_mapa: DatosMapa
## Una por bando. El bando 0 es el del jugador.
@export var facciones: Array[DatosFaccion]
## Cuántos soldados del primer tipo de su Puesto recibe cada bando, en lugares opuestos.
@export var soldados_iniciales := 4
## Si no está vacía, los dos empiezan con esto. La usan las pruebas.
@export var unidades_iniciales: Array[DatosUnidad]

## Ciudad que se eligió al empezar. Sin ella se juega en la de la escena.
static var ciudad: DatosMapa
## Con quién juega: 0, la primera facción de la escena; 1, la segunda.
static var lado := 0
## Qué tan bien dirige el rival.
static var dificultad: DatosDificultad = preload("res://datos/dificultades/normal.tres")
## Si se gana por puntos, además de destruyendo el Puesto.
static var por_puntos := false
## Si el mapa se toma por zonas. Va antes que lo anterior.
static var por_zonas := false
## Partida que debe continuar la próxima escena que se abra. Vacía: empieza una nueva.
static var por_continuar := {}

var mapa: MapaSim
var simulacion: Simulacion
## Dirige al enemigo. Sin él, sus soldados solo se defienden. Por zonas no hay: los manda Zonas.
var comandante: Comandante
var seleccion := Seleccion.new()
var pausado := false

var _acumulado := 0.0
var _desde_el_final := 0.0
var _frente: Frente
## Si ya estaba en pausa al abrir el menú, así sigue al cerrarlo.
var _pausa_previa := false
## Ya se explicó qué hacer con los heridos.
var _explico_heridos := false
var _explico_rendidos := false
var _explico_drones := false
var _explico_tiradores := false
var _explico_camiones := false
var _explico_minas := false
var _explico_artilleria := false
var _explico_tanques := false
var _explico_casas := false
var _explico_granadas := false
var _explico_humo := false
var _explico_aire := false
var _panel_zonas := PanelZonas.new()
var _parte := ParteFrente.new()
var _radio := PanelRadio.new()
var _senales_radio := SenalesRadio.new()
## Lo último que se le dijo a los comandantes sobre la ofensiva enemiga.
var _fase_avisada := Comandante.Fase.ESPERA
## Ya se dijo que la reserva se mueve por esta ofensiva.
var _dijo_alerta := false
var _explico_radio := false
var _senales_zonas := SenalesZonas.new()
var _explico_helicoptero := false
## Mientras se vuela un dron. Va sobre la interfaz.
var piloto := PilotoDron.new()
## Para avisar una vez por cada racha en que el rival está por ganar.
var _en_apuros := false
## Casas de las que ya se avisó que están por caer.
var _por_caer: Dictionary[int, bool] = {}

@onready var _camara: CamaraRts = $Camara
@onready var _sol: DirectionalLight3D = $Sol
@onready var _vista_mapa: VistaMapa = $VistaMapa
@onready var _vista_unidades: VistaUnidades = $VistaUnidades
@onready var _vista_drones: VistaDrones = $VistaDrones
@onready var _vista_aire: VistaAire = $VistaAire
@onready var _vista_defensas: VistaDefensas = $VistaDefensas
@onready var _vista_puntos: VistaPuntos = $VistaPuntos
@onready var _vista_edificios: VistaEdificios = $VistaEdificios
@onready var _vista_ordenes: VistaOrdenes = $VistaOrdenes
@onready var _vista_combate: VistaCombate = $VistaCombate
## Solo en un mapa nevado.
var _invierno: Invierno
var _ambiente := Ambiente.new()
var _manchas := Manchas.new()
var _rescoldos := Rescoldos.new()
var _rodadas := Rodadas.new()
@onready var _niebla: NieblaGuerra = $Niebla
@onready var _sonido: Sonido = $Sonido
@onready var _letreros: LetrerosMapa = $Interfaz/Letreros
@onready var _barras: Control = $Interfaz/BarrasVida
@onready var _decisiones: Control = $Interfaz/Decisiones
@onready var _control: ControlOrdenes = $Interfaz/Control
@onready var _panel_seleccion: PanelContainer = $Interfaz/PanelSeleccion
@onready var _panel_edificio: PanelContainer = $Interfaz/PanelEdificio
@onready var _grupos: BarraGrupos = $Interfaz/Grupos
@onready var _aviso_pausa: Label = $Interfaz/Pausa
@onready var _panel_economia: PanelContainer = $Interfaz/PanelEconomia
@onready var _minimapa: Minimapa = $Interfaz/Minimapa
@onready var _avisos: Label = $Interfaz/Avisos
@onready var _marcador: Marcador = $Interfaz/Marcador
@onready var _final: PanelContainer = $Interfaz/Final
@onready var _menu: MenuPausa = $Interfaz/Menu


## El inicio abre directo en la lista de ciudades: se viene de terminar una partida.
static var otra_ciudad := false


func _enter_tree() -> void:
	PanelOpciones.aplicar(get_window())
	# Antes de que se armen los paneles: llevan el color de tu ejército.
	var mia: DatosFaccion = facciones[lado] if por_continuar.is_empty() else EstadoPartida.recurso(por_continuar.facciones[0])
	Estilo.acento = mia.color


func _ready() -> void:
	var guardada := por_continuar
	por_continuar = {}
	if not guardada.is_empty():
		ciudad = EstadoPartida.restaurar_mapa(guardada.mapa)
		var suyas: Array[DatosFaccion] = []
		suyas.assign(guardada.facciones.map(EstadoPartida.recurso))
		lado = int(suyas[0] != facciones[0])
		facciones = suyas
	elif lado == 1:
		facciones = [facciones[1], facciones[0]]
	if ciudad:
		datos_mapa = ciudad
	mapa = MapaSim.desde_datos(datos_mapa)
	if mapa == null:
		var detalle := "\n".join(MapaSim.problemas_de(datos_mapa))
		push_error("Mapa inválido: " + detalle)
		OS.alert(detalle, "El mapa no se puede cargar")
		set_process(false)
		get_tree().quit(1)
		return
	# Antes de poner edificios y de cargar: aquí el pueblo está entero.
	_vista_mapa.dibujar(mapa, datos_mapa)
	add_child(_ambiente)
	_ambiente.preparar(Ambiente.clima_de(datos_mapa), _sol, $Ambiente.environment, _niebla)
	_sonido.poner_clima(_ambiente.clima)
	add_child(_rescoldos)
	_rescoldos.preparar(mapa, datos_mapa)
	_rescoldos.viento = _ambiente.clima.viento
	_vista_combate.crateres.sembrar(mapa)
	if datos_mapa.nieve:
		_invierno = Invierno.new()
		add_child(_invierno)
		_invierno.preparar(mapa, _vista_mapa)
	add_child(_rodadas)
	_rodadas.preparar(mapa)
	_camara.preparar(Rect2(0, 0, mapa.ancho, mapa.alto), Vector2(mapa.inicio_jugador))
	if guardada.is_empty():
		_empezar_partida()
	else:
		simulacion = EstadoPartida.restaurar(guardada.simulacion, mapa)
		por_puntos = simulacion.conquista.activa
		por_zonas = simulacion.zonas.activa
	for bando in 2:
		simulacion.construibles[bando] = facciones[bando].edificios
		simulacion.aviacion.propios[bando] = facciones[bando].paracaidistas
	_prender_radio()
	if not por_zonas:
		comandante = Comandante.new(ControlOrdenes.RIVAL, mapa, randi(), facciones[ControlOrdenes.RIVAL], dificultad)
	_vista_mapa.casas.actualizar(simulacion.casas, false)
	_vista_mapa.destrozos.actualizar(simulacion, false)
	_vista_puntos.preparar(simulacion.economia.puntos)
	_panel_economia.preparar(facciones[ControlOrdenes.BANDO])
	_panel_economia.ayuda.connect($Interfaz/Panel.alternar)
	_panel_seleccion.preparar(facciones[ControlOrdenes.BANDO])
	_panel_edificio.preparar(facciones[ControlOrdenes.BANDO])
	_panel_economia.construir.connect(_control.colocar)
	_panel_seleccion.fortificar.connect(_control.fortificar)
	_panel_seleccion.ordenar.connect(_control.pedir)
	_panel_seleccion.tarjetas.elegir.connect(_control.elegir)
	_panel_seleccion.tarjetas.quitar.connect(_control.quitar)
	_panel_seleccion.tarjetas.centrar.connect(_control.centrar)
	_grupos.llamar.connect(_control.llamar_grupo)
	_grupos.formar.connect(_control.formar_grupo)
	_panel_economia.menu.connect(abrir_menu)
	_menu.continuar.connect(cerrar_menu)
	_menu.guardar.connect(_guardar_desde_el_menu)
	_menu.cargar.connect(func(cual: String) -> void: _menu.avisar(_abrir_guardada(cual)))
	_panel_edificio.reclutar.connect(_control.reclutar)
	_panel_edificio.repetir.connect(_control.repetir)
	_panel_edificio.cancelar.connect(_control.cancelar_recluta)
	_panel_edificio.mejorar.connect(_control.mejorar)
	_panel_edificio.desmontar.connect(_control.desmontar)
	_panel_economia.ritmo.connect(_cambiar_ritmo)
	_control.aviso.connect(_avisos.decir)
	_control.aviso.connect(_sonido.al_quejarse)
	_control.ordeno.connect(_sonido.al_ordenar)
	seleccion.eligio.connect(_sonido.al_elegir)
	_niebla.preparar(mapa)
	_frente = Frente.new(mapa)
	_niebla.preparar_frente(_frente.textura, facciones[0].color.lightened(0.15), facciones[1].color.lightened(0.15))
	add_child(_manchas)
	_vista_unidades.manchas = _manchas
	_vista_unidades.caidos.manchas = _manchas
	_vista_combate.manchas = _manchas
	_vista_combate.edificios = _vista_edificios
	_vista_combate.aire = _vista_aire
	_vista_combate.colores = [facciones[0].color, facciones[1].color]
	_vista_combate.retumba.connect(_camara.sacudir)
	_rodadas.particulas = _vista_combate.particulas
	_rescoldos.particulas = _vista_combate.particulas
	$Interfaz.add_child(_parte)
	$Interfaz.move_child(_parte, _marcador.get_index() + 1)
	_parte.ver.connect(_camara.ir_a)
	_parte.aviso.connect(_dar_parte)
	$Interfaz.add_child(_radio)
	$Interfaz.move_child(_radio, _parte.get_index() + 1)
	_radio.ver.connect(_camara.ir_a)
	_radio.contestar.connect(_control.contestar)
	_radio.abrir.connect(func(rama: int) -> void:
		if _control.abrir_mando(rama):
			_panel_edificio.mando.escoger(seleccion.edificio))
	_panel_edificio.mando.designar.connect(_control.designar)
	_panel_edificio.mando.permitir.connect(_control.permitir)
	_panel_edificio.mando.relevar.connect(_control.relevar)
	$Interfaz.add_child(_senales_radio)
	$Interfaz.move_child(_senales_radio, _barras.get_index() + 1)
	_senales_radio.preparar(simulacion, _camara)
	$Interfaz.add_child(piloto)
	_avisos.move_to_front()
	$Interfaz/Panel.move_to_front()
	_final.move_to_front()
	_menu.move_to_front()
	piloto.aviso.connect(_avisos.decir)
	piloto.termino.connect(_dejar_de_pilotar)
	_control.pilotar.connect(_pilotar)
	_panel_economia.apoyo.connect(_control.pedir_aire)
	_control.preparar(simulacion, seleccion, _camara, _vista_ordenes, _vista_edificios, _vista_defensas)
	_minimapa.preparar(simulacion, datos_mapa, facciones, _camara, _control, _niebla, _frente)
	_letreros.preparar(simulacion, _camara)
	_marcador.preparar(facciones)
	_preparar_zonas()
	if guardada.is_empty():
		_avisos.presentar(facciones[ControlOrdenes.RIVAL], por_puntos, simulacion.zonas.lista.size())
	else:
		if comandante:
			comandante.restaurar(guardada.comandante)
			dificultad = comandante.dificultad
		else:
			dificultad = EstadoPartida.recurso(guardada.dificultad)
		seleccion.restaurar(guardada.seleccion)
		_camara.restaurar(guardada.camara)
		_niebla.restaurar(guardada.explorado)
		# En pausa: da tiempo a recordar cómo iba.
		_pausar(true)
		_avisos.decir("Partida cargada. {pausa} para continuar.")


func _empezar_partida() -> void:
	# Cada partida es distinta, pero con la misma semilla se repite igual.
	simulacion = Simulacion.new(mapa, randi())
	for bando in 2:
		var esquina := mapa.puesto_jugador if bando == ControlOrdenes.BANDO else mapa.puesto_enemigo
		var puesto := simulacion.crear_edificio(facciones[bando].puesto, bando, esquina)
		assert(puesto, "El Puesto de Mando no cabe en %s" % esquina)
		simulacion.economia.empezar_con(bando, facciones[bando].suministros_iniciales)
	simulacion.economia.convoyes.activos = true
	for lugar in datos_mapa.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		simulacion.economia.puntos.append(punto)
	if por_zonas:
		simulacion.zonas.empezar(simulacion, Zonas.de_mapa(datos_mapa), facciones[ControlOrdenes.RIVAL], dificultad.tropas_de_zonas)
	elif por_puntos:
		simulacion.conquista.empezar(simulacion)
	# Por zonas, el enemigo llega con cada zona que se abre.
	for bando in 1 if por_zonas else 2:
		var iniciales := unidades_iniciales.duplicate()
		# De cuántos es cada pelotón. Las que vengan de fuera van sueltas.
		var partes: PackedInt32Array = []
		if por_zonas and iniciales.is_empty():
			for peloton in facciones[bando].pelotones_de_zonas:
				iniciales.append_array(peloton.miembros)
				partes.append(peloton.miembros.size())
		while unidades_iniciales.is_empty() and partes.is_empty() and iniciales.size() < soldados_iniciales:
			iniciales.append(facciones[bando].puesto.recluta[0])
		var ids: PackedInt32Array = []
		for i in iniciales.size():
			# En dos filas, con espacio para distinguirlos.
			var lugar := Vector2(mapa.inicio_jugador) + Vector2(i % 4 - 1.5, floorf(i / 4.0)) * 2.0
			if bando != ControlOrdenes.BANDO:
				lugar = Vector2(mapa.ancho, mapa.alto) - lugar
			var nuevo := simulacion.crear_unidad(iniciales[i], bando, lugar)
			if nuevo and unidades_iniciales.is_empty():
				ids.append(nuevo.id)
		if partes.is_empty():
			for i in range(0, ids.size(), 4):
				partes.append(mini(4, ids.size() - i))
		var van := 0
		for cuantos in partes:
			simulacion.agrupar(ids.slice(van, van + cuantos))
			van += cuantos


## Tus tropas piden ayuda por radio y tus comandantes las atienden. El rival se dirige de otra
## forma: ver Comandante.
func _prender_radio() -> void:
	var mando := simulacion.mando
	Radio.faccion = facciones[ControlOrdenes.BANDO]
	Radio.lugares = Zonas.de_mapa(datos_mapa)
	for bando in 2:
		mando.candidatos[bando] = facciones[bando].oficiales
	if not mando.escucha[ControlOrdenes.BANDO]:
		mando.escucha[ControlOrdenes.BANDO] = true
		for unidad in simulacion.unidades:
			unidad.de_reserva = unidad.bando == ControlOrdenes.BANDO


## Cuando el enemigo se concentra, los comandantes apuestan a la reserva de ese lado.
func _alertar() -> void:
	var fase: Comandante.Fase = _parte.parte.get("fase", Comandante.Fase.ESPERA)
	if fase == _fase_avisada:
		return
	_fase_avisada = fase
	_dijo_alerta = _dijo_alerta and fase != Comandante.Fase.ESPERA
	simulacion.ordenar(Orden.alerta(ControlOrdenes.BANDO, Vector2.INF if fase == Comandante.Fase.ESPERA else _parte.parte.lugar))


func _preparar_zonas() -> void:
	var interfaz := $Interfaz
	interfaz.add_child(_senales_zonas)
	interfaz.move_child(_senales_zonas, _barras.get_index() + 1)
	interfaz.add_child(_panel_zonas)
	interfaz.move_child(_panel_zonas, _marcador.get_index() + 1)
	_senales_zonas.preparar(simulacion, _camara)
	_panel_zonas.preparar(simulacion, facciones)
	_panel_zonas.ver.connect(_camara.ir_a)
	_panel_zonas.desbloquear.connect(func(cual: int) -> void:
		simulacion.ordenar(Orden.desbloquear(ControlOrdenes.BANDO, cual)))
	_panel_zonas.empezar.connect(func() -> void: simulacion.ordenar(Orden.empezar_oleadas(ControlOrdenes.BANDO)))
	_minimapa.panel_zonas = _panel_zonas
	_minimapa.senales = _senales_zonas
	if por_zonas:
		_niebla.tapar_zonas(mapa)


## Cómo se llama el modo que se juega.
static func modo() -> String:
	return "Por zonas" if por_zonas else "Conquista" if por_puntos else "Destrucción"


func _process(delta: float) -> void:
	# Sombras nítidas de cerca y completas de lejos.
	_sol.directional_shadow_max_distance = PilotoDron.LEJOS if piloto.activo else _camara.far
	if not pausado and simulacion.desenlace.is_empty():
		_acumulado = minf(_acumulado + delta * Ritmo.valor, TICKS_MAXIMOS_POR_CUADRO * Simulacion.DURACION_TICK)
	while _acumulado >= Simulacion.DURACION_TICK:
		_acumulado -= Simulacion.DURACION_TICK
		if comandante:
			comandante.avanzar(simulacion)
		simulacion.avanzar()
		_atender_eventos()
		if not simulacion.desenlace.is_empty():
			_acumulado = 0.0
			_sonido.terminar(simulacion.desenlace.ganador)
	if not simulacion.desenlace.is_empty() and not _final.visible:
		_avisos.hide()
		_control.dejar_de_colocar()
		piloto.salir()
		_desde_el_final += delta
		if _desde_el_final >= PAUSA_FINAL:
			_final.mostrar(simulacion, facciones, dificultad)
			# Se transparentan, no se ocultan: algunos deciden solos si se ven.
			for panel: Control in [_panel_economia, _panel_seleccion, _panel_edificio, _grupos, _barras, _letreros, _marcador, _parte, _radio, _senales_radio,
					_panel_zonas, _senales_zonas, _decisiones, _minimapa, $Interfaz/Panel]:
				panel.modulate.a = 0.0
	var fraccion := _acumulado / Simulacion.DURACION_TICK
	var delta_vista := 0.0 if pausado else delta * Ritmo.valor
	_control.actualizar(fraccion)
	_vista_mapa.casas.abrir(simulacion.casas, _control.casas_abiertas())
	_vista_unidades.actualizar(simulacion, facciones, seleccion, fraccion, delta_vista)
	_rodadas.actualizar(simulacion, _vista_unidades, delta_vista)
	_vista_drones.actualizar(simulacion, facciones, fraccion, delta_vista)
	_vista_aire.actualizar(simulacion, facciones, fraccion, delta_vista)
	_vista_aire.bajar(simulacion, facciones, fraccion)
	piloto.actualizar(fraccion, delta_vista)
	if piloto.activo:
		# Al soltarlo, la cámara de siempre ya está ahí; mientras, desde ahí se oye.
		_camara.ir_a(piloto.lugar())
	_vista_edificios.actualizar(simulacion, facciones, delta_vista)
	_vista_defensas.actualizar(simulacion, facciones)
	_vista_mapa.casas.actualizar(simulacion.casas)
	_vista_mapa.destrozos.actualizar(simulacion, true, delta_vista)
	_vista_puntos.actualizar(simulacion.economia.puntos, facciones)
	_panel_economia.actualizar(simulacion)
	_marcador.actualizar(simulacion)
	_vista_ordenes.actualizar(simulacion, seleccion, fraccion, delta)
	_manchas.actualizar(delta_vista)
	_ambiente.actualizar(_camara.punto_en_suelo(get_viewport().get_visible_rect().size / 2.0), delta_vista)
	_rescoldos.actualizar(Rect2(_camara.foco() - _camara.a_la_vista() / 2.0, _camara.a_la_vista()), delta_vista)
	if _invierno:
		_invierno.actualizar(simulacion, delta_vista)
	_vista_combate.humear(simulacion.edificios, delta_vista)
	_vista_combate.consumir(simulacion.defensas, simulacion.tick, delta_vista)
	_vista_combate.fabricar(delta_vista)
	_vista_combate.nublar(simulacion.humos, simulacion.tick, delta_vista)
	_vista_combate.arder(simulacion.aviacion.fuegos, simulacion.tick, delta_vista)
	_vista_combate.actualizar(delta_vista)
	_sonido.actualizar(simulacion, _camara, delta_vista)
	_niebla.actualizar(simulacion, delta)
	_frente.actualizar(simulacion, delta)
	_niebla.pintar_frente(smoothstep(FRENTE_DESDE, FRENTE_PLENO, _camara.size))
	_letreros.actualizar(fraccion, delta_vista)
	_barras.actualizar(simulacion, facciones, seleccion, _camara, fraccion, _control.casa_senalada + _control.transporte_senalado,
		_control.que_hara_en_casa())
	if por_zonas:
		_panel_zonas.actualizar()
		_senales_zonas.actualizar()
		# Los avisos van debajo, mida lo que mida.
		_avisos.offset_top = maxf(116.0, _panel_zonas.get_rect().end.y + 12.0)
	_parte.actualizar(simulacion, comandante)
	_minimapa.parte = _parte.parte
	if comandante:
		_alertar()
	_radio.position = Vector2(16.0, _parte.get_rect().end.y + 6.0 if _parte.visible else 16.0)
	_radio.actualizar(simulacion, ControlOrdenes.BANDO)
	_senales_radio.actualizar()
	_minimapa.actualizar(delta)
	_decisiones.actualizar(simulacion, seleccion, _camara, fraccion)
	_panel_seleccion.actualizar(simulacion, seleccion, _control.modo(), delta)
	_grupos.actualizar(simulacion, seleccion, delta)
	_panel_edificio.actualizar(simulacion, seleccion)
	# En pausa también avanza: se sigue avisando de guardar o de lo que falta.
	if simulacion.desenlace.is_empty():
		_avisos.actualizar(simulacion, delta)


func _atender_eventos() -> void:
	_avisar_dron_enemigo()
	_avisar_helicoptero_enemigo()
	_avisar_camion_enemigo()
	_avisar_tanque_enemigo()
	_avisar_casas()
	_avisar_conquista()
	_vista_combate.empezar_tick()
	for evento in simulacion.eventos:
		_sonido.atender(evento, simulacion, _vista_unidades, _vista_drones)
		_letreros.atender(evento)
		match evento.tipo:
			Simulacion.Evento.BAJA:
				seleccion.olvidar(evento.id)
				var modelo := _vista_unidades.modelo_de(evento.id)
				if evento.vehiculo and modelo and modelo.visible:
					_vista_combate.explotar(evento.lugar, simulacion.mapa)
				if evento.restos:
					_vista_defensas.recibir(evento.restos, _vista_unidades.ceder(evento.id))
				else:
					_vista_unidades.dar_de_baja(evento.id, simulacion.mapa, _vista_combate.empuje_en(evento.lugar, simulacion.mapa),
						simulacion.aviacion.fuegos.any(func(fuego: Dictionary) -> bool: return fuego.lugar.distance_to(evento.lugar) < fuego.radio + 0.5))
				if evento.bando == ControlOrdenes.BANDO and evento.rango > 0:
					_avisos.decir("Murió: %s." % evento.quien)
				_avisar_camion_perdido(evento)
				_avisar_transporte_perdido(evento)
			Simulacion.Evento.SUBE:
				# Si ya subieron todos los elegidos, queda elegido su transporte.
				var elegido := seleccion.contiene(evento.id)
				seleccion.soltar(evento.id)
				if elegido and seleccion.esta_vacia():
					seleccion.sumar([evento.vehiculo])
				_vista_unidades.retirar(evento.id)
			Simulacion.Evento.HERIDO:
				seleccion.soltar(evento.id)
				if evento.bando == ControlOrdenes.BANDO and not _explico_heridos:
					_explico_heridos = true
					_avisos.decir("Cayó un herido. Un médico puede salvarlo en 45 segundos. Otro soldado puede llevárselo: clic derecho en él.")
			Simulacion.Evento.SALVADO:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Se levantó %s." % evento.quien)
			Simulacion.Evento.REFUERZO:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Llegó %s a completar su pelotón." % evento.quien)
					# Si ya lo tenías elegido, el nuevo también queda elegido.
					if Array(seleccion.ids()).any(func(id: int) -> bool: return simulacion.unidad(id) and simulacion.unidad(id).escuadra == evento.escuadra):
						seleccion.sumar([evento.id])
			Simulacion.Evento.RENDIDO, Simulacion.Evento.PRESO, Simulacion.Evento.ENTREGADO, Simulacion.Evento.LIBRE:
				_atender_rendido(evento)
			Simulacion.Evento.ZONA_LIMPIA:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Zona registrada: %d casa%s. Siguen patrullando." % [evento.casas, "" if evento.casas == 1 else "s"]
						if evento.casas else "Zona recorrida. Siguen patrullando.")
			Simulacion.Evento.ASCENSO:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Ascenso: %s." % evento.quien)
			Simulacion.Evento.DERRUMBE:
				_atender_derrumbe(simulacion.edificios[-evento.id - 1], evento.has("desmontado"))
			Simulacion.Evento.DERRUMBE_CASA:
				var casa := simulacion.casa(evento.id)
				_niebla.cambiar_edificio(casa.zona, false)
				_minimapa.repintar(casa.zona)
				_vista_combate.derrumbe_casa(casa.zona, VistaCasas.altura_de(casa.zona))
			Simulacion.Evento.ROTURA:
				_vista_combate.romper(evento.lugar, evento.era == MapaSim.Celda.ARBOL)
			Simulacion.Evento.DERRUMBE_PUENTE:
				_vista_combate.derrumbe_puente(simulacion.puente(evento.id))
				_minimapa.repintar(simulacion.puente(evento.id).zona)
				_avisos.decir("Cayó un puente: solo se cruza a pie. Un ingeniero puede repararlo.")
			Simulacion.Evento.PUENTE_LISTO:
				_minimapa.repintar(simulacion.puente(evento.id).zona)
				_avisos.decir("Puente reparado: ya aguanta vehículos." if evento.bando == ControlOrdenes.BANDO
					else "El enemigo reparó un puente.")
			Simulacion.Evento.OBRA:
				var trazada := simulacion.edificios[-evento.id - 1]
				_niebla.cambiar_edificio(trazada.zona, true)
				if VistaEdificios.lo_conoce_el_jugador(trazada):
					_vista_combate.levantar_polvo(trazada.zona)
			Simulacion.Evento.OBRA_TERMINADA:
				var obra := simulacion.edificio(evento.id)
				if obra and VistaEdificios.lo_conoce_el_jugador(obra):
					_vista_combate.levantar_polvo(obra.zona)
				if obra and obra.bando == ControlOrdenes.BANDO:
					_avisos.decir("Obra terminada: %s.%s" % [obra.datos.nombre, " Ya viene su camión." if obra.datos.avanzada else ""])
			Simulacion.Evento.RADIO:
				if evento.bando == ControlOrdenes.BANDO:
					_atender_radio(evento)
			Simulacion.Evento.VOZ:
				pass
			Simulacion.Evento.MEJORA_LISTA:
				var mejorado := simulacion.edificio(evento.id)
				if mejorado and evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("%s: %s." % [mejorado.datos.nombre, mejorado.datos.mejoras[evento.cual].nombre.to_lower()])
			Simulacion.Evento.FORTIN_VACIO:
				var vacio := simulacion.edificio(evento.id)
				if vacio and VistaEdificios.lo_conoce_el_jugador(vacio):
					_avisos.decir("Tu %s quedó vacío. Mete a un soldado antes que ellos." % vacio.datos.nombre.to_lower() if evento.bando == ControlOrdenes.BANDO
						else "%s enemigo vacío. Acerca un soldado a pie y es tuyo." % vacio.datos.nombre)
			Simulacion.Evento.CADENA_CORTADA:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Te cortaron la cadena: %s. Sus relevos tardarán más." % ("un fortín quedó aislado"
						if evento.ids.size() == 1 else "%d fortines quedaron aislados" % evento.ids.size()))
				elif evento.ids.any(func(id: int) -> bool: return VistaEdificios.lo_conoce_el_jugador(simulacion.edificio(id))):
					_avisos.decir("Les cortaste la cadena: su fortín quedó aislado.")
			Simulacion.Evento.FORTIN_TOMADO:
				seleccion.olvidar(evento.id)
				_avisos.decir(("Tomaste un %s." if evento.bando == ControlOrdenes.BANDO else "El enemigo tomó un %s.") % simulacion.edificio(evento.id).datos.nombre.to_lower())
			Simulacion.Evento.CORTINA:
				if evento.bando == ControlOrdenes.BANDO and simulacion.unidad(evento.id):
					_avisos.decir("%s: le pegaron y se tapó con humo." % simulacion.unidad(evento.id).datos.nombre)
			Simulacion.Evento.AIRE_VIENE:
				_avisar_aire(evento)
			Simulacion.Evento.AIRE_CAE:
				_atender_derribo(evento)
			Simulacion.Evento.BOMBA:
				_vista_combate.incendiar(evento, simulacion.mapa)
			Simulacion.Evento.DRON_CAE:
				if _vista_drones.derribar(evento.id):
					_vista_combate.averia(evento.lugar)
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Perdiste un dron: la interferencia enemiga le cortó la señal." if evento.has("interferencia")
						else "Perdiste un dron.")
			Simulacion.Evento.DRON_SIN_SENAL:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir(PilotoDron.INTERFERENCIA)
			Simulacion.Evento.DRON_ESTALLA:
				_vista_drones.quitar(evento.id)
				_vista_combate.estallar(evento.lugar, simulacion.mapa)
			Simulacion.Evento.MINA:
				_vista_combate.estallar(evento.lugar, simulacion.mapa)
				_avisar_mina(evento.bando)
			Simulacion.Evento.DEFENSA_LISTA:
				var lista := simulacion.defensa(evento.id)
				if lista and evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Defensa lista: %s." % lista.datos.nombre.to_lower())
			Simulacion.Evento.DEFENSA_CAE:
				if evento.a_la_vista:
					_vista_combate.deshacer(evento.lugar)
			Simulacion.Evento.DEFENSA_IMPEDIDA:
				if evento.bando == ControlOrdenes.BANDO:
					_control.avisar_defensa(evento.motivo)
			Simulacion.Evento.CHATARRA:
				if evento.bando == ControlOrdenes.BANDO:
					_avisos.decir("Tu ingeniero le sacó %d de chatarra: %s." % [evento.cantidad, evento.vehiculo.nombre.to_lower()])
			Simulacion.Evento.DISPARO:
				_avisar_tirador(simulacion.unidad(evento.id))
				if evento.has("llega"):
					_avisar_caida(evento)
				_vista_combate.mostrar(evento, simulacion, _vista_unidades)
			Simulacion.Evento.LANZA:
				_avisar_granada(evento)
				_vista_combate.mostrar(evento, simulacion, _vista_unidades)
			Simulacion.Evento.ENTREGA:
				if evento.bando == ControlOrdenes.BANDO:
					_panel_economia.sumar(evento.cantidad)
			Simulacion.Evento.CAPTURA:
				_avisar_captura(evento.bando)
			Simulacion.Evento.SE_FUE:
				seleccion.olvidar(evento.id)
				_vista_unidades.retirar(evento.id)
			Simulacion.Evento.ZONA_ABIERTA, Simulacion.Evento.ZONA_SIN_DEFENSORES, Simulacion.Evento.ZONA_REINICIA, \
			Simulacion.Evento.OLEADA_VIENE, Simulacion.Evento.OLEADA_CAE, Simulacion.Evento.ZONA_TOMADA, Simulacion.Evento.ZONA_PERDIDA, \
			Simulacion.Evento.CONTRAATAQUE:
				_atender_zona(evento)
			_:
				_vista_combate.mostrar(evento, simulacion, _vista_unidades)


## Lo que dice el panel de la radio no se repite arriba: solo lo que cambia quién manda.
func _atender_radio(evento: Dictionary) -> void:
	match evento.clase:
		Mando.Clase.DESIGNADO:
			_avisos.decir("%s toma el mando: dirige %s." % [simulacion.mando.oficial(evento.bando, evento.rama).datos.nombre, Radio.QUE_DIRIGE[evento.rama]])
		Mando.Clase.CAIDO:
			_avisos.decir("%s murió en el edificio. Ya nadie dirige %s." % [evento.quien, Radio.QUE_DIRIGE[evento.rama]])
		Mando.Clase.ALERTA when not _dijo_alerta:
			_dijo_alerta = true
			_avisos.decir("%s ya mueve a la reserva hacia donde vienen." % simulacion.mando.oficial(evento.bando, evento.rama).datos.nombre)
		Mando.Clase.PIDE:
			if not _explico_radio and not simulacion.mando.oficiales[evento.bando].any(func(o: Oficial) -> bool: return o != null):
				_explico_radio = true
				_avisos.decir("Piden ayuda por radio y nadie les contesta. Elige tu Puesto, un Cuartel o un Taller y designa a un comandante.")


func _atender_zona(evento: Dictionary) -> void:
	var zona := simulacion.zonas.lista[evento.zona]
	match evento.tipo:
		Simulacion.Evento.ZONA_ABIERTA:
			_niebla.tapar_zonas(mapa)
			_avisos.decir("%s está abierta. Elimina a sus defensores." % zona.nombre)
		Simulacion.Evento.ZONA_SIN_DEFENSORES:
			_avisos.decir("%s, sin defensores. Toma la bandera y acomoda a tu gente antes de las oleadas." % zona.nombre if zona.tregua
				else "%s, sin defensores. Aguanta en la bandera %d s." % [zona.nombre, simulacion.zonas.hace_falta(zona) / Simulacion.TICKS_POR_SEGUNDO])
		Simulacion.Evento.ZONA_REINICIA:
			_avisos.decir("Te quedaste sin nadie en el punto: el contador vuelve a empezar y la oleada se repliega.")
		Simulacion.Evento.OLEADA_VIENE:
			_avisos.decir("Oleada %d de %d: viene por la flecha roja." % [evento.oleada, simulacion.zonas.datos.oleadas_en.size()])
		Simulacion.Evento.OLEADA_CAE:
			var espera := simulacion.zonas.falta_oleada(zona)
			_avisos.decir("Oleada %d rechazada. %s" % [evento.oleada, "La siguiente, en %d s." % ceili(espera) if espera >= 0.0 else "Era la última: aguanta un poco más."])
		Simulacion.Evento.CONTRAATAQUE:
			_avisos.decir("Contraataque. Van por %s en %d s. Decide a quién dejas ahí." % [zona.nombre, simulacion.zonas.datos.segundos_de_alerta])
			if Ritmo.con_pausa:
				_pausar(true)
		Simulacion.Evento.ZONA_PERDIDA:
			_avisos.decir("Perdiste %s. Puedes recuperarla." % zona.nombre)
		Simulacion.Evento.ZONA_TOMADA:
			_avisos.decir("%s es tuya. +%d suministros." % [zona.nombre, evento.premio] if evento.premio else "Recuperaste %s." % zona.nombre)
			if evento.premio:
				_panel_economia.sumar(evento.premio)


func _atender_rendido(evento: Dictionary) -> void:
	var era_mio: bool = evento.bando == ControlOrdenes.BANDO
	match evento.tipo:
		Simulacion.Evento.RENDIDO:
			seleccion.soltar(evento.id)
			if era_mio:
				_avisos.decir("Se rindió %s. Acerca a alguien para rescatarle." % evento.quien)
			elif _vista_unidades.modelo_de(evento.id).visible and not _explico_rendidos:
				_explico_rendidos = true
				_avisos.decir("Un enemigo se rinde. Acerca a un soldado a pie para tomarlo prisionero.")
		Simulacion.Evento.PRESO:
			_avisos.decir("Capturaron a %s. Alcanza a quien le lleva para rescatarle." % evento.quien if era_mio
				else "Tomaste un prisionero. Camina solo a tu base.")
		Simulacion.Evento.ENTREGADO:
			seleccion.olvidar(evento.id)
			_vista_unidades.retirar(evento.id)
			if era_mio:
				_avisos.decir("Perdiste a %s: ya está en la base enemiga." % evento.quien)
			else:
				_panel_economia.sumar(evento.cantidad)
				_avisos.decir("Tu prisionero habló: +%d suministros." % evento.cantidad)
		Simulacion.Evento.LIBRE:
			if era_mio:
				_avisos.decir(("%s se escapó y sigue contigo." if evento.escapo else "Rescataste a %s.") % evento.quien)


## Todo lo de la partida se esconde mientras se ve por la cámara del dron.
func _pilotar(operador: int) -> void:
	for panel in _tapados():
		panel.modulate.a = 0.0
	_camara.set_process_unhandled_input(false)
	piloto.empezar(simulacion, _vista_drones, operador, _camara.giro())


func _dejar_de_pilotar() -> void:
	if simulacion.desenlace.is_empty():
		for panel in _tapados():
			panel.modulate.a = 1.0
	_camara.set_process_unhandled_input(true)
	_camara.make_current()


func _tapados() -> Array[Control]:
	return [_panel_economia, _panel_seleccion, _panel_edificio, _grupos, _barras, _letreros, _marcador, _parte, _radio, _senales_radio, _panel_zonas, _senales_zonas, _decisiones,
		_minimapa, _control, $Interfaz/Panel]


func _avisar_aire(evento: Dictionary) -> void:
	if evento.bando == ControlOrdenes.BANDO:
		_avisos.decir(["Avión en camino: quema la franja en %d s. A los tuyos no les hace daño." % Aviacion.CATALOGO[Aviacion.AVION].aviso,
			"Helicóptero en camino. Tira solo; pídelo otra vez para moverlo.",
			"Paracaidistas en camino. Al caer quedan en un pelotón."][evento.cual])
	elif evento.cual == Aviacion.PARACAIDISTAS:
		_avisos.decir("Paracaidistas enemigos. Van a caer detrás de tus líneas: cuida tus banderas.")
	elif evento.cual == Aviacion.AVION:
		_avisos.decir("Ataque aéreo. Sal de la franja roja." if _explico_aire
			else "Ataque aéreo. Sal de la franja roja. Una camioneta antiaérea, del taller, puede derribarlo antes.")
		_explico_aire = true


func _avisar_helicoptero_enemigo() -> void:
	if not _explico_helicoptero and simulacion.aviacion.naves.any(func(n: Aeronave) -> bool:
			return n.bando != ControlOrdenes.BANDO and n.datos.es_helicoptero() and VistaAire.la_ve_el_jugador(simulacion, n)):
		_explico_helicoptero = true
		_avisos.decir("Helicóptero enemigo. Tíralo con antiaéreas o métete en una casa: se va en %d s." % Aviacion.CATALOGO[Aviacion.HELICOPTERO].estancia)


func _atender_derribo(evento: Dictionary) -> void:
	var modelo := _vista_aire.modelo_de(evento.id)
	var altura := modelo.position.y if modelo else 0.0
	if _vista_aire.derribar(evento.id, func(donde: Vector2) -> void: _vista_combate.explotar(donde, simulacion.mapa)):
		_vista_combate.averia(evento.lugar, altura)
	var que := "helicóptero" if evento.cual == Aviacion.HELICOPTERO else "avión"
	var con := " Iban %d por saltar." % evento.perdidos if evento.perdidos else ""
	_avisos.decir(("Derribaron tu %s." % que if evento.bando == ControlOrdenes.BANDO else "Derribaste un %s." % que) + con)


## La primera vez que aparece uno se dice cómo responder.
func _avisar_dron_enemigo() -> void:
	if not _explico_drones and simulacion.drones.any(func(dron: Dron) -> bool:
			return dron.bando != ControlOrdenes.BANDO and VistaDrones.lo_ve_el_jugador(simulacion, dron)):
		_explico_drones = true
		_avisos.decir("Dron enemigo. Tus soldados le tiran solos: mantenlos juntos.")


func _avisar_camion_perdido(baja: Dictionary) -> void:
	var era_mio: bool = baja.bando == ControlOrdenes.BANDO
	if baja.carga > 0:
		_avisos.decir(("Destruyeron tu camión: perdiste %d suministros y el enemigo se llevó %d." % [baja.carga, baja.botin])
			if era_mio else "Emboscada: le quitaste %d suministros al enemigo." % baja.botin)
	elif era_mio and baja.camion:
		_avisos.decir("Destruyeron tu camión. Iba vacío.")


func _avisar_transporte_perdido(baja: Dictionary) -> void:
	if baja.pasajeros > 0:
		_avisos.decir(("Destruyeron tu transporte con %d a bordo." if baja.bando == ControlOrdenes.BANDO
			else "Destruiste un transporte con %d a bordo.") % baja.pasajeros)


func _avisar_camion_enemigo() -> void:
	if not _explico_camiones and simulacion.unidades.any(func(u: Unidad) -> bool:
			return u.bando != ControlOrdenes.BANDO and Acarreo.es_camion(u.datos) and simulacion.es_visible(u)):
		_explico_camiones = true
		_avisos.decir("Camión enemigo. Si lo destruyes cargado, te quedas con la mitad.")


func _avisar_tanque_enemigo() -> void:
	if not _explico_tanques and simulacion.unidades.any(func(u: Unidad) -> bool:
			return u.bando != ControlOrdenes.BANDO and u.datos.dano_de_frente < 1.0 and simulacion.es_visible(u)):
		_explico_tanques = true
		_avisos.decir("Tanque enemigo. De frente aguanta mucho: cohetes por un lado o por detrás, minas o drones.")


## Que hay enemigos en una casa, la primera vez, y que una con gente propia está por caer.
func _avisar_casas() -> void:
	for unidad in simulacion.unidades:
		if unidad.dentro == 0:
			continue
		if unidad.bando != ControlOrdenes.BANDO:
			if not _explico_casas and simulacion.es_visible(unidad):
				_explico_casas = true
				_avisos.decir("Enemigos en una casa. Tírala con cohetes, cañón o morteros, o asáltala: clic derecho en ella.")
			continue
		var casa := simulacion.casa(unidad.dentro)
		if casa.vida < casa.vida_maxima() * CASA_POR_CAER and not _por_caer.has(casa.id):
			_por_caer[casa.id] = true
			_avisos.decir("Una casa con tu gente adentro está por caer. Sácalos.")


func _avisar_conquista() -> void:
	var conquista := simulacion.conquista
	if not conquista.activa:
		return
	var apuros := conquista.le_falta(simulacion, ControlOrdenes.RIVAL) <= Marcador.APURO \
		and conquista.le_falta(simulacion, ControlOrdenes.BANDO) > conquista.le_falta(simulacion, ControlOrdenes.RIVAL)
	if apuros and not _en_apuros:
		_avisos.decir("El enemigo está por ganar. Quítale banderas, sobre todo la central.")
	_en_apuros = apuros


func _avisar_caida(disparo: Dictionary) -> void:
	var quien := simulacion.unidad(disparo.id)
	var enemiga := quien != null and quien.bando != ControlOrdenes.BANDO
	_vista_ordenes.avisar_caida(disparo, simulacion.tick, enemiga)
	if enemiga and not _explico_artilleria:
		_explico_artilleria = true
		_avisos.decir("Te bombardean. Sal del anillo rojo. Quien dispara queda a la vista: mándale un dron.")


## Las que estallan, con su anillo, igual que un mortero.
func _avisar_granada(evento: Dictionary) -> void:
	var enemiga: bool = evento.bando != ControlOrdenes.BANDO
	if not evento.humo:
		_vista_ordenes.avisar_caida(evento, simulacion.tick, enemiga)
		if enemiga and not _explico_granadas:
			_explico_granadas = true
			_avisos.decir("Granada. Sal del anillo rojo. Tú también tienes: {orden_granada} y clic.")
	elif enemiga and not _explico_humo and VistaUnidades.la_ve_el_jugador(simulacion, simulacion.unidad(evento.id)):
		_explico_humo = true
		_avisos.decir("El enemigo lanzó humo: ahí nadie ve ni tira. Rodéalo o usa morteros.")


func _avisar_mina(de_quien: int) -> void:
	if de_quien == ControlOrdenes.BANDO:
		_avisos.decir("El enemigo pisó tus minas.")
	elif not _explico_minas:
		_explico_minas = true
		_avisos.decir("Minas enemigas. Un ingeniero las descubre a %d metros y las quita." % Ingenieria.DETECCION)


func _avisar_tirador(quien: Unidad) -> void:
	if not _explico_tiradores and quien and quien.bando != ControlOrdenes.BANDO and quien.datos.sigilo > 0.0:
		_explico_tiradores = true
		_avisos.decir("Un tirador enemigo dispara de lejos. Mándale un dron o acércate entre las casas.")


func _atender_derrumbe(edificio: Edificio, desmontado := false) -> void:
	_niebla.cambiar_edificio(edificio.zona, false)
	seleccion.olvidar(edificio.id)
	_vista_edificios.derrumbar(edificio.id)
	if VistaEdificios.lo_conoce_el_jugador(edificio):
		_vista_combate.derrumbe(edificio)
	if edificio.datos.es_nucleo:
		_camara.ir_a(edificio.centro())
	elif edificio.bando == ControlOrdenes.BANDO and not desmontado:
		_avisos.decir("Destruyeron tu %s." % edificio.datos.nombre)


func _avisar_captura(bando: int) -> void:
	match bando:
		ControlOrdenes.BANDO:
			_avisos.decir("Punto capturado: ahora cobras %d por minuto."
				% simulacion.economia.pago_por_minuto(bando))
		ControlOrdenes.RIVAL:
			_avisos.decir("El enemigo capturó un punto de suministro.")


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed(&"camara_base_enemiga"):
		var rival := simulacion.nucleo(ControlOrdenes.RIVAL)
		if rival:
			_camara.ir_a(rival.centro())
	elif evento.is_action_pressed(&"pausa") and simulacion.desenlace.is_empty():
		_pausar(not pausado)
	elif evento.is_action_pressed(&"cancelar") and simulacion.desenlace.is_empty():
		abrir_menu()
	elif evento.is_action_pressed(&"ritmo_menos"):
		_cambiar_ritmo(-1)
	elif evento.is_action_pressed(&"ritmo_mas"):
		_cambiar_ritmo(1)
	elif evento.is_action_pressed(&"guardar"):
		guardar_partida()
	elif evento.is_action_pressed(&"cargar"):
		cargar_partida()
	elif evento.is_action_pressed(&"volumen"):
		var nuevo := Sonido.cambiar_volumen()
		_avisos.decir("Volumen: %d %%." % roundi(nuevo * 100.0) if nuevo > 0.0 else "Sin sonido.")
	elif evento.is_action_pressed(&"pantalla_completa"):
		PanelOpciones.poner_pantalla_completa(get_window(), get_window().mode != Window.MODE_FULLSCREEN)


func _cambiar_ritmo(hacia: int) -> void:
	Ritmo.poner(Ritmo.lugar() + hacia)
	_avisos.decir("Ritmo: %s." % Ritmo.nombre().to_lower())


## La ofensiva enemiga cambió de fase.
func _dar_parte(texto: String, urge: bool) -> void:
	_avisos.decir(texto)
	if urge:
		_sonido.tocar_interfaz(&"alarma")
	if Ritmo.con_pausa and _parte.parte.fase == Comandante.Fase.REUNION:
		_pausar(true)


func _pausar(si: bool) -> void:
	pausado = si
	_aviso_pausa.visible = si
	_sonido.pausar(si)


func abrir_menu() -> void:
	if _menu.visible or not simulacion.desenlace.is_empty():
		return
	_pausa_previa = pausado
	_pausar(true)
	_aviso_pausa.hide()
	_control.soltar_raton()
	_camara.set_process(false)
	_menu.abrir(datos_mapa.nombre, facciones[ControlOrdenes.BANDO], dificultad, simulacion.tick, modo())


func cerrar_menu() -> void:
	_menu.hide()
	_camara.set_process(true)
	_pausar(_pausa_previa)


func guardar_partida() -> void:
	if not simulacion.desenlace.is_empty():
		_avisos.decir("La partida ya terminó.")
		return
	var fallo := _guardar_en(Guardado.ruta, "")
	_avisos.decir("No se pudo guardar: %s." % error_string(fallo) if fallo
		else "Partida guardada. {cargar} para volver a este momento.")


func _guardar_desde_el_menu(en: String, nombre: String) -> void:
	var fallo := _guardar_en(en, nombre)
	_menu.avisar("No se pudo guardar: %s." % error_string(fallo) if fallo else "Partida guardada.")


func _guardar_en(en: String, nombre: String) -> Error:
	return Guardado.escribir({
		mapa = EstadoPartida.guardar_mapa(datos_mapa),
		simulacion = EstadoPartida.guardar(simulacion),
		comandante = comandante.estado() if comandante else {},
		dificultad = dificultad.resource_path,
		seleccion = seleccion.estado(),
		camara = _camara.estado(),
		explorado = _niebla.explorado(),
		facciones = facciones.map(func(f: DatosFaccion) -> String: return f.resource_path),
	}, en, {
		nombre = nombre, modo = modo(), ciudad = datos_mapa.nombre, tick = simulacion.tick,
		bando = facciones[ControlOrdenes.BANDO].nombre, dificultad = dificultad.nombre,
	})


func cargar_partida() -> void:
	var problema := _abrir_guardada(Guardado.ruta)
	if problema:
		_avisos.decir(problema)


## Devuelve por qué no se pudo, o nada. Se comprueba antes de dejar la partida actual.
func _abrir_guardada(cual: String) -> String:
	var leida := leer_guardada(cual)
	if leida.has("problema"):
		return leida.problema
	por_continuar = leida.datos
	get_tree().reload_current_scene()
	return ""


## Devuelve {datos} o {problema}. El mapa con que se comprueba se descarta.
static func leer_guardada(cual := Guardado.ruta) -> Dictionary:
	var leida := Guardado.leer(cual)
	if leida.has("problema"):
		return leida
	var datos: Dictionary = leida.datos
	var suyo := EstadoPartida.restaurar_mapa(datos.mapa)
	if datos.facciones.size() != 2 or datos.facciones.any(func(f: Variant) -> bool: return not EstadoPartida.recurso(f) is DatosFaccion) \
			or suyo == null or EstadoPartida.restaurar(datos.simulacion, MapaSim.desde_datos(suyo)) == null \
			or (datos.comandante.is_empty() and not EstadoPartida.recurso(datos.get("dificultad", "")) is DatosDificultad):
		return {problema = "La partida usa datos que este juego no tiene."}
	return leida
