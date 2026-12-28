extends PanelContainer
## Resultado de la partida e informe de lo que pasó, con lo necesario para jugar otra o salir.

const COLOR_VICTORIA := Color(0.13, 0.36, 0.2)
const COLOR_DERROTA := Estilo.SELLO
const COLOR_EMPATE := Estilo.TINTA
const SUAVE := Color(1.0, 1.0, 1.0, 0.68)
## Los colores de los bandos se eligieron para fondo oscuro: en papel van más cargados.
const OSCURO := 0.3
const LETRA := 16
const Grafica := preload("res://interfaz/grafica_tropas.gd")
## Concepto de Economia.cuentas y cómo se dice. "antes" solo sale en partidas viejas.
const INGRESOS: Dictionary[String, String] = {
	"antes": "Movido antes del informe", "base": "Pago del Puesto", "puntos": "Puntos capturados",
	"camiones": "Entregas de camiones", "zonas": "Zonas tomadas", "botin": "Quitado a camiones", "chatarra": "Chatarra", "presos": "Prisioneros"}
const GASTOS: Dictionary[String, String] = {
	"tropas": "Reclutar", "edificios": "Construir", "defensas": "Fortificar", "aire": "Apoyo aéreo"}
const EDIFICIOS_CONTADOS := 3
## Cómo murió cada quien. Hay varias maneras de decirlo para que la lista no suene a trámite.
const FINALES: Dictionary[String, Array] = {
	"sangre": ["Se desangró esperando ayuda.", "Nadie llegó a tiempo.", "Murió donde cayó.", "Pidió ayuda cuarenta y cinco segundos."],
	"estallido": ["Murió en una explosión.", "No quedó qué enterrar.", "Le cayó el proyectil encima."],
	"a bordo": ["Murió dentro del vehículo.", "No alcanzó a salir."],
	"preso": ["Cayó en manos del enemigo.", "Se rindió. No se supo más."]}
const NOMBRES_POR_FILA := 3
const NOMBRES_A_LA_VISTA := 240
const ALTO_LISTA := 470.0

var grafica: Control

var _simulacion: Simulacion
var _bando_tropas := ControlOrdenes.BANDO
var _tropas: VBoxContainer
var _lista := ScrollContainer.new()
var _ver_lista: Button

@onready var _titulo: Label = $Columna/Titulo
@onready var _motivo: Label = $Columna/Motivo
@onready var _informe: HBoxContainer = $Columna/Informe


func _ready() -> void:
	Estilo.de_papel(self)
	_titulo.add_theme_font_override(&"font", Estilo.TITULAR)
	_titulo.add_theme_font_size_override(&"font_size", 60)
	$Columna/Botones/Otra.pressed.connect(func() -> void: get_tree().reload_current_scene())
	$Columna/Botones/Ciudad.pressed.connect(func() -> void:
		(load("res://principal.gd") as GDScript).set(&"otra_ciudad", true)
		get_tree().change_scene_to_file("res://inicio.tscn"))
	$Columna/Botones/Salir.pressed.connect(func() -> void: get_tree().quit())
	_lista.name = "Caidos"
	_lista.custom_minimum_size = Vector2(1250.0, ALTO_LISTA)
	_lista.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lista.hide()
	$Columna.add_child(_lista)
	$Columna.move_child(_lista, _informe.get_index() + 1)
	_ver_lista = Estilo.boton("", func() -> void: _poner_lista(not _lista.visible))
	_ver_lista.name = "VerCaidos"
	_ver_lista.custom_minimum_size = Vector2(270, 46)
	_ver_lista.add_theme_font_size_override(&"font_size", 18)
	$Columna/Botones.add_child(_ver_lista)
	$Columna/Botones.move_child(_ver_lista, 0)


func mostrar(simulacion: Simulacion, facciones: Array[DatosFaccion], dificultad: DatosDificultad) -> void:
	_simulacion = simulacion
	var final := simulacion.desenlace
	if final.ganador == Simulacion.EMPATE:
		_titulo.text = "EMPATE"
		_titulo.add_theme_color_override(&"font_color", COLOR_EMPATE)
		_motivo.text = "Cayeron los dos Puestos de Mando."
	elif final.ganador == ControlOrdenes.BANDO:
		_titulo.text = "VICTORIA"
		_titulo.add_theme_color_override(&"font_color", COLOR_VICTORIA)
		_motivo.text = "El Puesto de Mando enemigo ya no existe."
	else:
		_titulo.text = "DERROTA"
		_titulo.add_theme_color_override(&"font_color", COLOR_DERROTA)
		_motivo.text = "Tu Puesto de Mando ya no existe."
	if final.get("por_puntos", false):
		_motivo.text = "Llegaron juntos a la meta." if final.ganador == Simulacion.EMPATE \
			else "Llegaste primero a la meta de puntos." if final.ganador == ControlOrdenes.BANDO \
			else "El enemigo llegó primero a la meta de puntos."
	if final.get("por_zonas", false):
		_motivo.text = "Tomaste las %d zonas del mapa." % simulacion.zonas.lista.size()
	_motivo.text += "   Duración: %s   Dificultad: %s" % [Grafica.reloj(final.tick), dificultad.nombre]
	_motivo.text += "\n" + cuantos_murieron(simulacion.informe)
	if simulacion.informe.desde:
		_motivo.text += "\nEsta partida se guardó antes de que hubiera informe: cuenta desde %s." \
			% Grafica.reloj(simulacion.informe.desde)
	_poner_comparacion()
	_poner_momentos(facciones)
	_tropas = _columna(330)
	_llenar_tropas()
	_llenar_lista()
	_poner_lista(false)
	show()
	$Columna/Botones/Otra.grab_focus()


func _poner_comparacion() -> void:
	var informe := _simulacion.informe
	var economia := _simulacion.economia
	var columna := _columna(360)
	_encabezado(columna, "Comparación")
	var tabla := _tabla(columna, ["", "Tú", "Enemigo"])
	if _simulacion.zonas.activa:
		var mias := _simulacion.zonas.en(Zona.Estado.PROPIA).size()
		_fila(tabla, "Zonas al final", [mias, _simulacion.zonas.lista.size() - mias])
	if _simulacion.conquista.activa:
		_fila(tabla, "Puntos de conquista", _simulacion.conquista.tanteo)
	_fila(tabla, "Tropas que llegaron", [informe.total(0, Informe.LLEGARON), informe.total(1, Informe.LLEGARON)])
	_fila(tabla, "Tropas perdidas", [informe.total(0, Informe.PERDIDOS), informe.total(1, Informe.PERDIDOS)])
	_fila(tabla, "Heridos salvados", _simulacion.salvados)
	_fila(tabla, "Prisioneros tomados", _simulacion.presos)
	_fila(tabla, "Puntos capturados", informe.capturas)
	_fila(tabla, "Edificios terminados", informe.levantados)
	_fila(tabla, "Edificios perdidos", informe.derrumbados)
	_encabezado(columna, "Suministros")
	tabla = _tabla(columna, ["", "Tú", "Enemigo"])
	_fila(tabla, "Al empezar", [Economia.INICIALES, Economia.INICIALES])
	for conceptos: Dictionary[String, String] in [INGRESOS, GASTOS]:
		for concepto in conceptos:
			var montos: Array = economia.cuentas.map(func(c: Dictionary) -> int: return c.get(concepto, 0))
			if montos != [0, 0]:
				_fila(tabla, conceptos[concepto], montos)
	_fila(tabla, "Sin usar al final", economia.suministros, true)


func _poner_momentos(facciones: Array[DatosFaccion]) -> void:
	var informe := _simulacion.informe
	var columna := _columna(480)
	_encabezado(columna, "Tropas en el campo")
	grafica = Grafica.new()
	grafica.custom_minimum_size = Vector2(480, 210)
	columna.add_child(grafica)
	var colores: Array[Color] = [facciones[0].color_grafica.darkened(OSCURO), facciones[1].color_grafica.darkened(OSCURO)]
	grafica.preparar(informe, colores)
	if informe.momentos.any(func(m: Dictionary) -> bool: return m.edificio != ""):
		_texto(columna, "Triángulo: edificio perdido, del color de su dueño", SUAVE).add_theme_font_size_override(&"font_size", 14)
	_encabezado(columna, "Momentos clave")
	for linea in momentos(informe):
		_texto(columna, linea)
	_encabezado(columna, "Tus más destacados")
	var mejores := informe.destacados(_simulacion, ControlOrdenes.BANDO)
	for ficha: Dictionary in mejores:
		_texto(columna, "%s   Derribó: %d%s" % [ficha.quien, ficha.derribados,
			{"": "", "murió": "   Murió en combate", "preso": "   Cayó prisionero"}[ficha.fin]])
	if mejores.is_empty():
		_texto(columna, "Nadie llegó a ganar experiencia.", SUAVE)


static func cuantos_murieron(informe: Informe) -> String:
	var mios := informe.caidos[ControlOrdenes.BANDO].size()
	var suyos := informe.caidos[ControlOrdenes.RIVAL].size()
	if mios == 0:
		return "Todos los tuyos volvieron. De ellos, faltan %d." % suyos if suyos else "Nadie murió hoy."
	return "%s de los tuyos. De ellos, %d." % ["Murió uno" if mios == 1 else "Murieron %d" % mios, suyos]


## La lista de nombres ocupa el lugar del informe.
func _poner_lista(si: bool) -> void:
	_lista.visible = si
	_informe.visible = not si
	_ver_lista.text = "Volver al informe" if si else "Los que no volvieron"
	_ver_lista.visible = not _simulacion.informe.caidos[ControlOrdenes.BANDO].is_empty()


func _llenar_lista() -> void:
	var caidos: Array = _simulacion.informe.caidos[ControlOrdenes.BANDO]
	var hoja := VBoxContainer.new()
	hoja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_child(hoja)
	var tabla := GridContainer.new()
	tabla.columns = NOMBRES_POR_FILA
	tabla.add_theme_constant_override(&"h_separation", 24)
	tabla.add_theme_constant_override(&"v_separation", 14)
	hoja.add_child(tabla)
	for caido: Dictionary in caidos.slice(0, NOMBRES_A_LA_VISTA):
		var ficha := VBoxContainer.new()
		ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ficha.add_theme_constant_override(&"separation", -2)
		tabla.add_child(ficha)
		_texto(ficha, caido.quien).add_theme_font_override(&"font", Estilo.NEGRITA)
		_texto(ficha, "%s   %s. %s" % [Grafica.reloj(caido.tick), caido.oficio, como_murio(caido)], SUAVE).add_theme_font_size_override(&"font_size", 14)
	if caidos.size() > NOMBRES_A_LA_VISTA:
		_texto(hoja, "Y %d más." % (caidos.size() - NOMBRES_A_LA_VISTA), SUAVE)


## Siempre lo mismo para la misma persona.
static func como_murio(caido: Dictionary) -> String:
	var maneras := FINALES[caido.como]
	return maneras[absi(hash(caido.quien)) % maneras.size()]


## Lo más importante, en el orden en que pasó.
static func momentos(informe: Informe) -> PackedStringArray:
	var lineas: Array[Array] = []
	var edificios: Array[Dictionary] = []
	for momento in informe.momentos:
		var mio: bool = momento.bando == ControlOrdenes.BANDO
		if momento.edificio:
			edificios.append(momento)
		else:
			lineas.append([momento.tick, "Tu primera baja" if mio else "Primera baja enemiga"])
	# Al final casi siempre caen varios: importan los últimos.
	for momento in edificios.slice(-EDIFICIOS_CONTADOS):
		lineas.append([momento.tick, "%s: %s" % ["Perdiste" if momento.bando == ControlOrdenes.BANDO
			else "El enemigo perdió", momento.edificio]])
	for bando in 2:
		var racha := informe.peor_racha(bando)
		if racha.get("perdidos", 0) > 1:
			lineas.append([racha.desde, "%s en un minuto: %d" % ["Tus más bajas" if bando == ControlOrdenes.BANDO
				else "Más bajas enemigas", racha.perdidos]])
	lineas.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[0] == b[0] else a[0] < b[0])
	var textos: PackedStringArray = []
	for linea in lineas:
		textos.append("%s   %s" % [Grafica.reloj(linea[0]), linea[1]])
	return textos


func _llenar_tropas() -> void:
	for viejo in _tropas.get_children():
		_tropas.remove_child(viejo)
		viejo.queue_free()
	var informe := _simulacion.informe
	var mias := _bando_tropas == ControlOrdenes.BANDO
	_encabezado(_tropas, "Tus tropas" if mias else "Tropas del enemigo")
	var tabla := _tabla(_tropas, ["", "Llegaron", "Perdidas", "Derribó"])
	var tipos := informe.tropas[_bando_tropas].keys()
	tipos.sort_custom(func(a: String, b: String) -> bool:
		var de_a: int = informe.tropas[_bando_tropas][a][Informe.LLEGARON]
		var de_b: int = informe.tropas[_bando_tropas][b][Informe.LLEGARON]
		return a < b if de_a == de_b else de_a > de_b)
	for tipo: String in tipos:
		_fila(tabla, tipo, informe.tropas[_bando_tropas][tipo])
	var sueltos := informe.derribos_sin_autor(_bando_tropas)
	if sueltos:
		_fila(tabla, "Quien ya había caído", ["", "", sueltos])
	_fila(tabla, "Total", [informe.total(_bando_tropas, Informe.LLEGARON), informe.total(_bando_tropas, Informe.PERDIDOS),
		informe.derribadas[1 - _bando_tropas]], true)
	_texto(_tropas, "A un derribado lo puede levantar un médico:\npor eso no siempre es una baja.", SUAVE) \
		.add_theme_font_size_override(&"font_size", 14)
	var cambiar := Estilo.boton("Ver las del enemigo" if mias else "Ver las tuyas", func() -> void:
		_bando_tropas = 1 - _bando_tropas
		_llenar_tropas())
	cambiar.name = "Cambiar"
	cambiar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tropas.add_child(cambiar)


func _columna(ancho: float) -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.custom_minimum_size.x = ancho
	columna.add_theme_constant_override(&"separation", 4)
	_informe.add_child(columna)
	return columna


func _encabezado(en: Container, texto: String) -> void:
	var titulo := _texto(en, texto)
	titulo.add_theme_font_size_override(&"font_size", 18)
	titulo.add_theme_font_override(&"font", Estilo.NEGRITA)
	titulo.add_theme_color_override(&"font_color", Estilo.SELLO)
	titulo.custom_minimum_size.y = 34
	titulo.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


func _texto(en: Container, texto: String, color := Color.WHITE) -> Label:
	var letrero := Label.new()
	letrero.text = texto
	letrero.modulate = color
	letrero.add_theme_font_size_override(&"font_size", LETRA)
	en.add_child(letrero)
	return letrero


func _tabla(en: Container, columnas: PackedStringArray) -> GridContainer:
	var tabla := GridContainer.new()
	tabla.columns = columnas.size()
	tabla.add_theme_constant_override(&"h_separation", 14)
	tabla.add_theme_constant_override(&"v_separation", 1)
	en.add_child(tabla)
	for i in columnas.size():
		_celda(tabla, columnas[i], i, SUAVE)
	return tabla


func _fila(tabla: GridContainer, nombre: String, valores: Variant, total := false) -> void:
	_celda(tabla, nombre, 0, Color.WHITE if total else SUAVE)
	for i in valores.size():
		_celda(tabla, str(valores[i]), i + 1, Color.WHITE)


func _celda(tabla: GridContainer, texto: String, columna: int, color: Color) -> void:
	var letrero := _texto(tabla, texto, color)
	if columna == 0:
		letrero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		letrero.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
