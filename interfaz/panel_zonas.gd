class_name PanelZonas
extends PanelContainer
## Arriba al centro en el modo por zonas: qué zona se pelea, el contador, la oleada que
## sigue, los contraataques y, en preparación, el botón de desbloquear la siguiente.
## Solo pide: quien manda la orden es Principal.

signal desbloquear(cual: int)
signal ver(lugar: Vector2)
signal empezar

const ANCHO := 560.0
const COLOR_CERRADA := Color(0.31, 0.31, 0.29)
const COLOR_ATAQUE := Color(0.87, 0.34, 0.25)

## La zona que se está considerando abrir, o -1. El minimapa la señala.
var elegida := -1

var _simulacion: Simulacion
var _colores: Array[Color] = []
var _titulo: Label
var _reloj: Label
var _detalle: Label
var _alerta: Label
var _barra := ProgressBar.new()
var _relleno := StyleBoxFlat.new()
var _fichas: Array[ColorRect] = []
var _botones := HBoxContainer.new()
## Con lo que se armaron los botones: solo se rehacen si cambia.
var _armados: Array = []
## Ya se pidió abrir esta. En pausa la orden espera a que siga el juego.
var _pedida := -1


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	custom_minimum_size.x = ANCHO
	set_anchors_preset(PRESET_CENTER_TOP)
	grow_horizontal = GROW_DIRECTION_BOTH
	offset_left = -ANCHO / 2.0
	offset_right = ANCHO / 2.0
	offset_top = 8.0
	offset_bottom = 8.0
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 4)
	add_child(columna)
	var arriba := HBoxContainer.new()
	columna.add_child(arriba)
	_titulo = Estilo.letrero("", 20, arriba)
	_titulo.add_theme_font_override(&"font", Estilo.NEGRITA)
	_titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	_reloj = Estilo.letrero("", 26, arriba)
	_reloj.add_theme_font_override(&"font", Estilo.NEGRITA)
	_barra.show_percentage = false
	_barra.custom_minimum_size.y = 10
	_barra.max_value = 1.0
	_barra.add_theme_stylebox_override(&"fill", _relleno)
	var hueco := StyleBoxFlat.new()
	hueco.bg_color = Color(1, 1, 1, 0.12)
	_barra.add_theme_stylebox_override(&"background", hueco)
	columna.add_child(_barra)
	_detalle = _linea(columna, Estilo.HUESO)
	_alerta = _linea(columna, COLOR_ATAQUE)
	_botones.add_theme_constant_override(&"separation", 8)
	columna.add_child(_botones)
	hide()


func _linea(en: Control, color: Color) -> Label:
	var linea := Estilo.letrero("", 16, en)
	linea.add_theme_color_override(&"font_color", color)
	linea.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linea.custom_minimum_size.x = ANCHO - 24.0
	return linea


func preparar(simulacion: Simulacion, facciones: Array[DatosFaccion]) -> void:
	_simulacion = simulacion
	visible = simulacion.zonas.activa
	if not visible:
		return
	for faccion in facciones:
		_colores.append(faccion.color.lightened(0.3))
	# Una ficha por zona, en su orden: de un vistazo, cuántas van.
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 4)
	_titulo.get_parent().add_child(fila)
	fila.get_parent().move_child(fila, 1)
	for zona in simulacion.zonas.lista:
		var ficha := ColorRect.new()
		ficha.custom_minimum_size = Vector2(16, 16)
		ficha.size_flags_vertical = SIZE_SHRINK_CENTER
		ficha.mouse_filter = MOUSE_FILTER_PASS
		fila.add_child(ficha)
		_fichas.append(ficha)
	var aire := Control.new()
	aire.custom_minimum_size.x = 10
	fila.add_child(aire)


func actualizar() -> void:
	if not visible:
		return
	var zonas := _simulacion.zonas
	for i in _fichas.size():
		var estado := zonas.lista[i].estado
		_fichas[i].color = _color_de(estado)
		_fichas[i].tooltip_text = "%s: %s" % [zonas.lista[i].nombre, _como_esta(estado)]
	var cual := en_juego()
	if cual == -1:
		_mostrar_preparacion()
	else:
		_mostrar_ataque(zonas.lista[cual])
	_mostrar_contraataque()
	_armar_botones()


## La que se cuenta: la atacada o, si ya se tomó y falta recuperar alguna, esa. -1 en preparación.
func en_juego() -> int:
	var zonas := _simulacion.zonas
	if zonas.fase == Zonas.Fase.PREPARACION:
		return -1
	var perdidas := zonas.en(Zona.Estado.PERDIDA)
	for i in perdidas:
		# Si la tropa ya está recuperando una perdida, importa más ese contador.
		if zonas.lista[i].avance > 0 or zonas.atacada == -1:
			return i
	return zonas.atacada


func _color_de(estado: Zona.Estado) -> Color:
	match estado:
		Zona.Estado.PROPIA:
			return _colores[ControlOrdenes.BANDO]
		Zona.Estado.CERRADA:
			return COLOR_CERRADA
		Zona.Estado.ATACADA:
			return Estilo.AMARILLO
	return _colores[ControlOrdenes.RIVAL]


static func _como_esta(estado: Zona.Estado) -> String:
	return {Zona.Estado.PROPIA: "tuya", Zona.Estado.CERRADA: "cerrada", Zona.Estado.ATACADA: "en combate",
		Zona.Estado.PERDIDA: "perdida, hay que recuperarla"}[estado]


func _mostrar_preparacion() -> void:
	var zonas := _simulacion.zonas
	_titulo.text = "PREPARACIÓN"
	_reloj.text = ""
	_barra.show()
	var tope := zonas.datos.tope_de_produccion
	_barra.value = float(zonas.producido) / tope
	Estilo.rellenar(_relleno, Estilo.AMARILLO)
	_detalle.text = "Sin límite de tiempo y sin ataques. Producción: %d de %d." % [zonas.producido, tope] if zonas.producido < tope \
		else "Sin límite de tiempo y sin ataques. Ya produjiste los %d de esta fase." % tope


func _mostrar_ataque(zona: Zona) -> void:
	var zonas := _simulacion.zonas
	var perdida := zona.estado == Zona.Estado.PERDIDA
	var se_acomodan := zona.limpia and not zona.atacantes and not zona.en_disputa and zona.tregua > 0
	_titulo.text = ("ACOMÓDATE: %s" if se_acomodan else "RECUPERA: %s" if perdida else "ATAQUE: %s") % zona.nombre
	var falta := zonas.hace_falta(zona) - zona.avance
	_reloj.text = Marcador.reloj(ceilf(float(zona.tregua if zona.tregua else falta) / Simulacion.TICKS_POR_SEGUNDO))
	_barra.show()
	_barra.value = 1.0 - float(zona.tregua) / (zonas.datos.segundos_para_acomodarse * Simulacion.TICKS_POR_SEGUNDO) if se_acomodan \
		else float(zona.avance) / zonas.hace_falta(zona)
	Estilo.rellenar(_relleno, COLOR_ATAQUE if zona.en_disputa else Estilo.AMARILLO if se_acomodan else _colores[ControlOrdenes.BANDO])
	Estilo.entintar(_reloj, COLOR_ATAQUE if zona.en_disputa else Estilo.HUESO)
	if not zona.limpia:
		var quedan := zonas.quedan(_simulacion, zona)
		_detalle.text = "Elimina a los defensores: quedan %d." % quedan if quedan != 1 else "Elimina al último defensor."
	elif zona.atacantes:
		_detalle.text = "Oleada %d de %d: %s %d. %s" % [zona.oleada, zonas.datos.oleadas_en.size(),
			"queda" if zona.atacantes.size() == 1 else "quedan", zona.atacantes.size(),
			"Están en el punto." if zona.en_disputa else "No viene otra hasta que caiga el último."]
	elif zona.en_disputa:
		_detalle.text = "En pausa: hay enemigos en el punto. Sácalos."
	elif zona.tregua > 0:
		_detalle.text = "Todavía no vienen. Cubre las calles y deja a alguien en la bandera: sin nadie ahí, el tiempo no corre."
	elif zona.avance == 0:
		_detalle.text = "Mete tropas al círculo de la bandera y aguanta %d s." % (zonas.hace_falta(zona) / Simulacion.TICKS_POR_SEGUNDO)
	elif zona.sola > 0:
		_detalle.text = "El punto está solo. Regresa o el contador vuelve a empezar."
	else:
		_detalle.text = "Aguanta en el punto." + _de_la_oleada(zona)


func _de_la_oleada(zona: Zona) -> String:
	var zonas := _simulacion.zonas
	var falta := zonas.falta_oleada(zona)
	if falta < 0.0:
		return "" if zona.estado == Zona.Estado.PERDIDA else " Era la última oleada."
	return " Oleada %d de %d en %d s%s." % [zona.oleada + 1, zonas.datos.oleadas_en.size(), ceili(falta),
		", por la flecha roja" if zona.viene != Vector2.INF else ""]


func _mostrar_contraataque() -> void:
	var zonas := _simulacion.zonas
	var lineas: PackedStringArray = []
	if not zonas.contraataque.is_empty():
		lineas.append("Contraataque a %s en %s. Deja tropas ahí." % [zonas.lista[zonas.contraataque.zona].nombre,
			Marcador.reloj(ceilf(float(zonas.contraataque.llega - _simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO))])
	for i in zonas.lista.size():
		var zona := zonas.lista[i]
		if zona.asedio > 0:
			lineas.append("Te quitan %s. La pierdes en %d s." % [zona.nombre,
				ceili(zonas.datos.segundos_para_perder - float(zona.asedio) / Simulacion.TICKS_POR_SEGUNDO)])
		elif zona.estado == Zona.Estado.PERDIDA and i != en_juego():
			lineas.append("Perdiste %s. Elimina a quienes la cuidan y aguanta en su punto." % zona.nombre)
	_alerta.text = "\n".join(lineas)
	_alerta.visible = not lineas.is_empty()


func _armar_botones() -> void:
	var abren := Array(_simulacion.zonas.disponibles())
	if abren.is_empty():
		_pedida = -1
		elegida = -1
	var atacada := _simulacion.zonas.atacada
	var espera := atacada != -1 and _simulacion.zonas.lista[atacada].tregua > 0
	var ahora: Array = [abren, elegida, _pedida, espera]
	if ahora == _armados:
		return
	_armados = ahora
	for viejo in _botones.get_children():
		_botones.remove_child(viejo)
		viejo.queue_free()
	_botones.visible = not abren.is_empty() or espera
	if espera:
		_boton("Estamos listos: que vengan", empezar.emit, true)
	if abren.is_empty():
		return
	if _pedida != -1:
		Estilo.letrero("Abriendo %s..." % _simulacion.zonas.lista[_pedida].nombre, 17, _botones)
	elif abren.size() == 1:
		_boton("Desbloquear siguiente zona: %s" % _simulacion.zonas.lista[abren[0]].nombre, _pedir.bind(abren[0]), true)
	elif elegida == -1:
		Estilo.letrero("Desbloquear siguiente zona:", 17, _botones)
		for cual: int in abren:
			_boton(_simulacion.zonas.lista[cual].nombre, _elegir.bind(cual), false)
	else:
		_boton("Atacar %s" % _simulacion.zonas.lista[elegida].nombre, _pedir.bind(elegida), true)
		_boton("Elegir otra", _elegir.bind(-1), false)


func _boton(texto: String, al_pulsar: Callable, resalta: bool) -> void:
	var boton := Estilo.boton(texto, al_pulsar)
	boton.size_flags_horizontal = SIZE_EXPAND_FILL
	boton.add_theme_font_override(&"font", Estilo.NEGRITA)
	if resalta:
		boton.add_theme_stylebox_override(&"normal", Estilo.placa(Estilo.acento.darkened(0.35), Estilo.acento.lightened(0.15), Estilo.CORTE, 6))
		boton.add_theme_stylebox_override(&"hover", Estilo.placa(Estilo.acento.darkened(0.12), Estilo.HUESO, Estilo.CORTE, 6))
	_botones.add_child(boton)


## Escoge sin abrir: la cámara la enseña y falta confirmar.
func _elegir(cual: int) -> void:
	elegida = cual
	if cual != -1:
		ver.emit(_simulacion.zonas.lista[cual].lugar)


func _pedir(cual: int) -> void:
	_pedida = cual
	desbloquear.emit(cual)
