extends Node3D
## Arranque y ritmo de la partida: avanza la simulación a pasos fijos y
## le pide a la vista que la dibuje en cada cuadro.

## Godot no libera los guiones al salir si este se carga después que la vista.
const _SOLDADO := preload("res://vista/unidades/modelo_soldado.gd")
## Si la PC se traba, se pierde tiempo de juego en vez de congelarse para alcanzarlo.
const TICKS_MAXIMOS_POR_CUADRO := 5
## Segundos entre el final y su pantalla, para ver caer el edificio.
const PAUSA_FINAL := 2.5

@export var datos_mapa: DatosMapa
## Una por bando. El bando 0 es el del jugador.
@export var facciones: Array[DatosFaccion]
@export var unidades_iniciales: Array[DatosUnidad]
## Dónde empieza cada soldado enemigo. Después los dirige su Comandante.
@export var puestos_enemigos: PackedVector2Array
@export var puesto_de_mando: DatosEdificio

var mapa: MapaSim
var simulacion: Simulacion
## Dirige al enemigo. Sin él, sus soldados solo se defienden.
var comandante: Comandante
var seleccion := Seleccion.new()
var pausado := false

var _acumulado := 0.0
var _desde_el_final := 0.0

@onready var _camara: CamaraRts = $Camara
@onready var _sol: DirectionalLight3D = $Sol
@onready var _vista_mapa: VistaMapa = $VistaMapa
@onready var _vista_unidades: VistaUnidades = $VistaUnidades
@onready var _vista_puntos: VistaPuntos = $VistaPuntos
@onready var _vista_edificios: VistaEdificios = $VistaEdificios
@onready var _vista_ordenes: VistaOrdenes = $VistaOrdenes
@onready var _vista_combate: VistaCombate = $VistaCombate
@onready var _niebla: NieblaGuerra = $Niebla
@onready var _barras: Control = $Interfaz/BarrasVida
@onready var _decisiones: Control = $Interfaz/Decisiones
@onready var _control: ControlOrdenes = $Interfaz/Control
@onready var _panel_seleccion: PanelContainer = $Interfaz/PanelSeleccion
@onready var _aviso_pausa: Label = $Interfaz/Pausa
@onready var _panel_economia: PanelContainer = $Interfaz/PanelEconomia
@onready var _avisos: Label = $Interfaz/Avisos
@onready var _final: PanelContainer = $Interfaz/Final


func _enter_tree() -> void:
	Acciones.registrar()


func _ready() -> void:
	mapa = MapaSim.desde_datos(datos_mapa)
	if mapa == null:
		var detalle := "\n".join(MapaSim.problemas_de(datos_mapa))
		push_error("Mapa inválido: " + detalle)
		OS.alert(detalle, "El mapa no se puede cargar")
		set_process(false)
		get_tree().quit(1)
		return
	# Cada partida es distinta, pero con la misma semilla se repite igual.
	simulacion = Simulacion.new(mapa, randi())
	_vista_mapa.dibujar(mapa)
	# Después de dibujar el terreno: los edificios de la partida tienen su propio modelo.
	for bando in 2:
		var esquina := mapa.puesto_jugador if bando == ControlOrdenes.BANDO else mapa.puesto_enemigo
		var puesto := simulacion.crear_edificio(puesto_de_mando, bando, esquina)
		assert(puesto, "El Puesto de Mando no cabe en %s" % esquina)
		simulacion.construibles[bando] = facciones[bando].edificios
	for lugar in datos_mapa.puntos_suministro:
		var punto := PuntoSuministro.new()
		punto.lugar = lugar
		simulacion.economia.puntos.append(punto)
	_vista_puntos.preparar(simulacion.economia.puntos)
	_panel_economia.preparar(facciones[ControlOrdenes.BANDO].edificios)
	_panel_economia.construir.connect(_control.colocar)
	_control.aviso.connect(_avisos.decir)
	comandante = Comandante.new(ControlOrdenes.RIVAL, mapa, randi())
	_niebla.preparar(mapa)
	_camara.preparar(Rect2(0, 0, mapa.ancho, mapa.alto), Vector2(mapa.inicio_jugador))
	_control.preparar(simulacion, seleccion, _camara, _vista_ordenes, _vista_edificios)
	for i in unidades_iniciales.size():
		# En dos filas, con espacio para distinguirlos.
		var lugar := Vector2(mapa.inicio_jugador) + Vector2(i % 4 - 1.5, floorf(i / 4.0)) * 2.0
		simulacion.crear_unidad(unidades_iniciales[i], ControlOrdenes.BANDO, lugar)
	for i in puestos_enemigos.size():
		simulacion.crear_unidad(unidades_iniciales[i * 3 % unidades_iniciales.size()],
			ControlOrdenes.RIVAL, puestos_enemigos[i])


func _process(delta: float) -> void:
	# Sombras nítidas de cerca y completas de lejos.
	_sol.directional_shadow_max_distance = _camara.far
	if not pausado and simulacion.desenlace.is_empty():
		_acumulado = minf(_acumulado + delta, TICKS_MAXIMOS_POR_CUADRO * Simulacion.DURACION_TICK)
	while _acumulado >= Simulacion.DURACION_TICK:
		_acumulado -= Simulacion.DURACION_TICK
		if comandante:
			comandante.avanzar(simulacion)
		simulacion.avanzar()
		_atender_eventos()
		if not simulacion.desenlace.is_empty():
			_acumulado = 0.0
	if not simulacion.desenlace.is_empty() and not _final.visible:
		_avisos.hide()
		_control.dejar_de_colocar()
		_desde_el_final += delta
		if _desde_el_final >= PAUSA_FINAL:
			_final.mostrar(simulacion)
	var fraccion := _acumulado / Simulacion.DURACION_TICK
	var delta_vista := 0.0 if pausado else delta
	_control.actualizar(fraccion)
	_vista_unidades.actualizar(simulacion, facciones, seleccion, fraccion, delta_vista)
	_vista_edificios.actualizar(simulacion, facciones)
	_vista_puntos.actualizar(simulacion.economia.puntos, facciones)
	_panel_economia.actualizar(simulacion)
	_vista_ordenes.actualizar(simulacion, seleccion, fraccion, delta)
	_vista_combate.actualizar(delta_vista)
	_niebla.actualizar(simulacion, delta)
	_barras.actualizar(simulacion, facciones, seleccion, _camara, fraccion)
	_decisiones.actualizar(simulacion, seleccion, _camara, fraccion)
	_panel_seleccion.actualizar(simulacion, seleccion)
	if simulacion.desenlace.is_empty():
		_avisos.actualizar(simulacion, delta_vista)


func _atender_eventos() -> void:
	for evento in simulacion.eventos:
		match evento.tipo:
			Simulacion.Evento.BAJA:
				seleccion.olvidar(evento.id)
				_vista_unidades.dar_de_baja(evento.id)
			Simulacion.Evento.DERRUMBE:
				_atender_derrumbe(simulacion.edificios[-evento.id - 1])
			Simulacion.Evento.OBRA:
				_niebla.cambiar_edificio(simulacion.edificios[-evento.id - 1].zona, true)
			Simulacion.Evento.OBRA_TERMINADA:
				var obra := simulacion.edificio(evento.id)
				if obra and obra.bando == ControlOrdenes.BANDO:
					_avisos.decir("%s terminado." % obra.datos.nombre)
			Simulacion.Evento.CAPTURA:
				_avisar_captura(evento.bando)
			_:
				_vista_combate.mostrar(evento, simulacion, _vista_unidades)


func _atender_derrumbe(edificio: Edificio) -> void:
	_niebla.cambiar_edificio(edificio.zona, false)
	_vista_edificios.derrumbar(edificio.id)
	if VistaEdificios.lo_conoce_el_jugador(edificio):
		_vista_combate.derrumbe(edificio)
	if edificio.datos.es_nucleo:
		_camara.ir_a(edificio.centro())
	elif edificio.bando == ControlOrdenes.BANDO:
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
		pausado = not pausado
		_aviso_pausa.visible = pausado
	elif evento.is_action_pressed(&"pantalla_completa"):
		var ventana := get_window()
		ventana.mode = Window.MODE_MAXIMIZED if ventana.mode == Window.MODE_FULLSCREEN \
			else Window.MODE_FULLSCREEN
