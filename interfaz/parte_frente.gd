class_name ParteFrente
extends PanelContainer
## Arriba a la izquierda: en qué anda el enemigo y cuánto falta para su ofensiva. Sirve para
## saber si hay tiempo de construir o si ya toca cubrirse. Solo lee al comandante; con un clic
## lleva la cámara a donde se juntan o a donde van.

signal ver(lugar: Vector2)
## Cambió algo que hay que decir aunque nadie esté mirando el panel.
signal aviso(texto: String, urge: bool)

const ANCHO := 300.0
## El tiempo se dice redondeado: nadie sabe la hora exacta de un ataque.
const REDONDEO := 30
## Segundos que se sigue diciendo que la ofensiva se rompió.
const RESPIRO := 40
const COLOR_CALMA := Color(0.52, 0.6, 0.5)

var titulo := Label.new()
var detalle := Label.new()
## Lo último que dijo el comandante. Ver Comandante.parte().
var parte := {}

var _barra := ProgressBar.new()
var _relleno := StyleBoxFlat.new()
var _fondo: StyleBoxFlat


func _ready() -> void:
	_fondo = Estilo.placa(Estilo.COLOR_PANEL, Estilo.COLOR_BORDE, Estilo.CORTE, 10)
	_fondo.border_width_left = 4
	add_theme_stylebox_override(&"panel", _fondo)
	custom_minimum_size.x = ANCHO
	position = Vector2(16, 16)
	mouse_filter = MOUSE_FILTER_STOP
	var columna := VBoxContainer.new()
	columna.mouse_filter = MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override(&"separation", 3)
	add_child(columna)
	columna.add_child(titulo)
	titulo.add_theme_font_override(&"font", Estilo.NEGRITA)
	titulo.add_theme_font_size_override(&"font_size", 18)
	columna.add_child(detalle)
	detalle.add_theme_font_size_override(&"font_size", 15)
	detalle.add_theme_color_override(&"font_color", Estilo.HUESO)
	detalle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detalle.custom_minimum_size.x = ANCHO - 24.0
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.custom_minimum_size.y = 4
	_barra.mouse_filter = MOUSE_FILTER_IGNORE
	_barra.add_theme_stylebox_override(&"fill", _relleno)
	var hueco := StyleBoxFlat.new()
	hueco.bg_color = Color(1, 1, 1, 0.1)
	_barra.add_theme_stylebox_override(&"background", hueco)
	columna.add_child(_barra)
	hide()


func _gui_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT and donde() != Vector2.INF:
		accept_event()
		ver.emit(donde())


## A dónde lleva el clic, o INF si no hay nada que ver.
func donde() -> Vector2:
	return parte.get("lugar", Vector2.INF)


func actualizar(simulacion: Simulacion, comandante: Comandante) -> void:
	visible = comandante != null
	if not visible:
		return
	var antes: int = parte.get("fase", Comandante.Fase.ESPERA)
	var primera := parte.is_empty()
	parte = comandante.parte(simulacion)
	mouse_default_cursor_shape = CURSOR_ARROW if donde() == Vector2.INF else CURSOR_POINTING_HAND
	var color := COLOR_CALMA
	var avance := 0.0
	match parte.fase:
		Comandante.Fase.REUNION:
			color = Estilo.AMARILLO
			titulo.text = "SE CONCENTRAN"
			detalle.text = "Atacan en menos de %s. Clic: ver de dónde salen." % Marcador.reloj(maxi(parte.faltan, 1)) \
				if parte.faltan > 0 else "Pueden salir ya. Clic: ver de dónde."
			avance = 1.0 - float(parte.faltan) / maxf(comandante.dificultad.segundos_de_aviso, 1.0)
		Comandante.Fase.ASALTO:
			color = Estilo.COLOR_ALERTA
			titulo.text = "OFENSIVA ENEMIGA"
			detalle.text = "Vienen unos %d. Clic: ver a dónde van." % _mas_o_menos(parte.van)
			avance = 1.0
		_:
			var espera := comandante.dificultad.segundos_de_descanso if parte.asaltos else comandante.dificultad.segundos_primer_asalto
			avance = 1.0 - clampf(float(parte.faltan) / maxf(espera, 1.0), 0.0, 1.0)
			titulo.text = "SE RETIRARON" if parte.asaltos and parte.lleva < RESPIRO else "FRENTE EN CALMA"
			detalle.text = "Otra ofensiva en unos %s, si juntan gente." % reloj(parte.faltan) if parte.asaltos and parte.faltan \
				else "Primera ofensiva en unos %s." % reloj(parte.faltan) if parte.faltan \
				else "Juntan gente. Pueden atacar en cualquier momento."
			if parte.faltan == 0:
				titulo.text = "SE PREPARAN"
				color = Estilo.AMARILLO
	titulo.add_theme_color_override(&"font_color", color.lightened(0.15))
	_fondo.border_color = color
	_relleno.bg_color = color
	_barra.value = avance
	if primera or antes == parte.fase:
		return
	match parte.fase:
		Comandante.Fase.REUNION:
			aviso.emit("Se concentran para atacar. Tienes menos de %d segundos." % comandante.dificultad.segundos_de_aviso, true)
		Comandante.Fase.ASALTO:
			aviso.emit("Empezó la ofensiva enemiga.", true)
		Comandante.Fase.ESPERA when antes == Comandante.Fase.ASALTO:
			aviso.emit("Se rompió su ofensiva. Aprovecha para curar, completar pelotones y fortificar.", false)


static func reloj(segundos: int) -> String:
	return Marcador.reloj(ceili(float(segundos) / REDONDEO) * REDONDEO)


## Con muchos se cuenta por encima.
static func _mas_o_menos(cuantos: int) -> int:
	return cuantos if cuantos < 6 else roundi(cuantos / 5.0) * 5
