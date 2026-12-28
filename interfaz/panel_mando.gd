class_name PanelMando
extends VBoxContainer
## En el panel del edificio, en un solo renglón: quién dirige desde ahí las tropas de su rama y qué
## puede hacer sin preguntar. Si no hay nadie, o mientras se escoge, abre a los candidatos: el panel
## quita entonces a los reclutas, para no crecer ni tapar el mapa.

signal designar(cual: int)
signal permitir(hasta: int)
signal relevar

const LADO := 46.0
const CARTA := Vector2(280.0, 138.0)
const LADO_CARTA := 96.0
const NADIE: Array[String] = ["Nadie atiende lo que pide la infantería por radio.", "Nadie manda blindados ni morteros a quien los pide.",
	"Nadie contesta cuando piden un avión."]
## Uno por Oficial.Permiso: el botón y lo que quiere decir.
const PERMISOS: Array[Array] = [
	["Nada", "Propone y espera a que le digas que sí"],
	["La reserva", "Mueve solo a los que tengas en reserva. Para reclutar, para sacar a otros de su puesto o para gastar de más, pregunta"],
	["Todo", "Además recluta, pide aviones y saca de su puesto a pelotones que estén en calma.\nNunca toca a quien esté cumpliendo una orden tuya"],
]

## Se ven los candidatos.
var eligiendo := false

var _edificio := 0
## De quién son los controles que se ven: el comandante, o nadie.
var _de: DatosOficial
var _armado := false
var _permisos: Array[Button] = []
var _cuentas: Label
var _candidatos: Array[Button] = []
var _cuales: PackedInt32Array = []


func _ready() -> void:
	add_theme_constant_override(&"separation", 8)
	hide()


## Abre a los candidatos de ese edificio en cuanto se dibuje. No hace nada si ya hay quien mande.
func escoger(edificio: int) -> void:
	_edificio = edificio
	eligiendo = true
	_armado = false


func actualizar(simulacion: Simulacion, edificio: Edificio) -> void:
	var rama := Mando.rama_de(edificio)
	visible = rama != Mando.NINGUNA and simulacion.mando.escucha[edificio.bando] and edificio.terminado() \
		and not simulacion.mando.opciones(edificio.bando, rama).is_empty()
	if not visible:
		eligiendo = false
		return
	var suyo := simulacion.mando.oficial(edificio.bando, rama)
	if edificio.id != _edificio or suyo:
		eligiendo = false
	if not _armado or edificio.id != _edificio or _de != (suyo.datos if suyo else null):
		_edificio = edificio.id
		_de = suyo.datos if suyo else null
		_armar(simulacion, edificio, rama, suyo)
	if suyo:
		for i in _permisos.size():
			_permisos[i].set_pressed_no_signal(i == suyo.permiso)
		_cuentas.text = "Llamadas: %d. A tiempo: %d." % [suyo.atendidas, suyo.cumplidas]
	for i in _candidatos.size():
		_candidatos[i].modulate = Color.WHITE if simulacion.mando.impedimento(simulacion, edificio, _cuales[i]) \
			== Simulacion.Impedimento.NINGUNO else Estilo.COLOR_IMPEDIDO


func _armar(simulacion: Simulacion, edificio: Edificio, rama: int, suyo: Oficial) -> void:
	_armado = true
	_permisos.clear()
	_candidatos.clear()
	_cuales = []
	for viejo in get_children():
		remove_child(viejo)
		viejo.queue_free()
	var renglon := HBoxContainer.new()
	renglon.add_theme_constant_override(&"separation", 10)
	add_child(renglon)
	if suyo:
		_poner_al_mando(suyo, rama, edificio.id != suyo.edificio, renglon)
	else:
		_poner_vacante(rama, renglon)
	if eligiendo:
		var cartas := HBoxContainer.new()
		cartas.add_theme_constant_override(&"separation", 6)
		add_child(cartas)
		for cual in simulacion.mando.opciones(edificio.bando, rama):
			_cuales.append(cual)
			_candidatos.append(_carta(simulacion.mando.candidatos[edificio.bando][cual], rama, cual))
			cartas.add_child(_candidatos[-1])


func _poner_al_mando(suyo: Oficial, rama: int, en_otro: bool, en: Control) -> void:
	var foto := Estilo.simbolo(suyo.datos.retrato if suyo.datos.retrato else PanelRadio.SIN_MANDO[rama], LADO, Color.WHITE, en)
	foto.mouse_filter = MOUSE_FILTER_STOP
	foto.tooltip_text = ayuda(suyo.datos) + ("\nDirige desde otro edificio igual." if en_otro else "")
	var textos := VBoxContainer.new()
	textos.size_flags_horizontal = SIZE_EXPAND_FILL
	textos.size_flags_vertical = SIZE_SHRINK_CENTER
	textos.add_theme_constant_override(&"separation", 0)
	en.add_child(textos)
	Estilo.letrero("%s. %s" % [suyo.datos.nombre, suyo.datos.rasgo], 17, textos).add_theme_font_override(&"font", Estilo.NEGRITA)
	_cuentas = _suave("", 15, textos)
	_suave("Mueve sin preguntarte:", 15, en)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override(&"separation", 5)
	fila.size_flags_vertical = SIZE_SHRINK_CENTER
	en.add_child(fila)
	Estilo.opciones(fila, PERMISOS.map(func(p: Array) -> String: return p[0]), suyo.permiso, permitir.emit)
	for i in PERMISOS.size():
		var boton: Button = fila.get_child(i)
		boton.tooltip_text = PERMISOS[i][1]
		boton.custom_minimum_size.y = 32
		_permisos.append(boton)
	var quitar := Estilo.boton_seguro("Relevar", "¿Seguro?", relevar.emit)
	quitar.custom_minimum_size = Vector2(92, 32)
	quitar.size_flags_vertical = SIZE_SHRINK_CENTER
	quitar.tooltip_text = "Deja libre el puesto. No se recupera lo que costó"
	en.add_child(quitar)


func _poner_vacante(rama: int, en: Control) -> void:
	Estilo.simbolo(PanelRadio.SIN_MANDO[rama], 28.0, Estilo.AMARILLO, en)
	Estilo.letrero("Mando vacante: %s." % Radio.RAMAS[rama].to_lower(), 17, en).add_theme_font_override(&"font", Estilo.NEGRITA)
	_suave("Escoge a quién se lo das." if eligiendo else NADIE[rama], 15, en).size_flags_horizontal = SIZE_EXPAND_FILL
	var boton := Estilo.boton("Volver" if eligiendo else "Designar", func() -> void:
		eligiendo = not eligiendo
		_armado = false)
	boton.custom_minimum_size = Vector2(110, 32)
	en.add_child(boton)


## Un candidato: su cara, cómo es y lo que cuesta ponerlo.
func _carta(datos: DatosOficial, rama: int, cual: int) -> Button:
	var carta := Estilo.boton("", designar.emit.bind(cual))
	carta.custom_minimum_size = CARTA
	carta.tooltip_text = ayuda(datos)
	var dentro := HBoxContainer.new()
	dentro.mouse_filter = MOUSE_FILTER_IGNORE
	dentro.add_theme_constant_override(&"separation", 9)
	carta.add_child(dentro)
	dentro.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	Estilo.simbolo(datos.retrato if datos.retrato else PanelRadio.SIN_MANDO[rama], LADO_CARTA, Color.WHITE, dentro)
	var textos := VBoxContainer.new()
	textos.mouse_filter = MOUSE_FILTER_IGNORE
	textos.size_flags_horizontal = SIZE_EXPAND_FILL
	textos.add_theme_constant_override(&"separation", -2)
	dentro.add_child(textos)
	Estilo.letrero(datos.nombre, 15, textos).add_theme_font_override(&"font", Estilo.NEGRITA)
	var medio := HBoxContainer.new()
	medio.mouse_filter = MOUSE_FILTER_IGNORE
	medio.add_theme_constant_override(&"separation", 4)
	textos.add_child(medio)
	var rasgo := Estilo.letrero(datos.rasgo, 14, medio)
	rasgo.size_flags_horizontal = SIZE_EXPAND_FILL
	Estilo.simbolo(Casilla.CAJA, 13.0, Estilo.AMARILLO, medio)
	Estilo.letrero(str(datos.costo), 14, medio)
	for letrero: Label in [rasgo, medio.get_child(2)]:
		letrero.add_theme_color_override(&"font_color", Estilo.AMARILLO)
	var como := _suave(datos.descripcion, 13, textos)
	como.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	como.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	como.size_flags_vertical = SIZE_EXPAND_FILL
	como.clip_text = true
	return carta


static func ayuda(datos: DatosOficial) -> String:
	return "%s. %s\n%s" % [datos.nombre, datos.rasgo, datos.descripcion]


func _suave(texto: String, tamano: int, en: Control) -> Label:
	var nuevo := Estilo.letrero(texto, tamano, en)
	nuevo.add_theme_color_override(&"font_color", Estilo.SUAVE)
	nuevo.mouse_filter = MOUSE_FILTER_IGNORE
	return nuevo
