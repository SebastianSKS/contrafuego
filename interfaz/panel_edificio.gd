extends PanelContainer
## Abajo al centro: el edificio propio elegido, sus soldados y la cola de reclutas.

signal reclutar(cual: int)
## Pedir eso una y otra vez, o dejar de hacerlo.
signal repetir(cual: int)
signal cancelar
signal mejorar(cual: int)
signal desmontar

const POR_FILA := 9
const LADO_RETRATO := 84.0
const LADO_COLA := 34.0
const ANCHO_TEXTO := 440.0
## El renglón de la cola y los dos de texto se apartan siempre: así el panel no brinca.
const ALTO_TEXTO := 42.0
const ALTO_ESPERA := 36.0
const AYUDA_REPETIR := "Clic derecho, o Ctrl y su tecla: pedirlo una y otra vez."

var _retrato: TextureRect
var _titulo: Label
var _vida := ProgressBar.new()
var _estado: Label
var _avance := ProgressBar.new()
## Su renglón está siempre: con lo que se prepara o, si no hay nada, con la pista.
var _espera := HBoxContainer.new()
var _pista: Label
var _cola := HBoxContainer.new()
var _fila := GridContainer.new()
var _escuadras := GridContainer.new()
var _rotulos: Array[Label] = []
var _oferta := HBoxContainer.new()
## Quién dirige desde aquí. Ver PanelMando.
var mando := PanelMando.new()
var _cancelar: Button
var _parar: Button
## Lo que se le puede comprar, a la derecha de sus datos, y el botón de quitarlo.
var _mejoras := HBoxContainer.new()
var _lado_mejoras := VBoxContainer.new()
var _encabezado := HBoxContainer.new()
var _rotulo_mejoras: Label
var _casillas_mejora: Array[Casilla] = []
var _desmontar: Button
var _botones: Array[Casilla] = []
## Lo que pide cada botón: ver DatosEdificio.miembros_de().
var _cuales: Array[int] = []
## De qué tipo de edificio son los botones que se ven.
var _datos: DatosEdificio
var _cual := 0
var _en_cola: Array[int] = []
var _faccion: DatosFaccion


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override(&"separation", 8)
	add_child(columna)
	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override(&"separation", 14)
	columna.add_child(arriba)
	_retrato = Estilo.simbolo(null, LADO_RETRATO, Color.WHITE, arriba)
	var textos := VBoxContainer.new()
	textos.custom_minimum_size.x = ANCHO_TEXTO
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override(&"separation", 3)
	arriba.add_child(textos)
	_titulo = Estilo.letrero("", 20, textos)
	_titulo.add_theme_font_override(&"font", Estilo.NEGRITA)
	textos.add_child(_vida)
	_estado = Estilo.letrero("", 15, textos)
	_estado.add_theme_color_override(&"font_color", Estilo.SUAVE)
	_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_estado.custom_minimum_size = Vector2(ANCHO_TEXTO, ALTO_TEXTO)
	_espera.add_theme_constant_override(&"separation", 8)
	_espera.custom_minimum_size.y = ALTO_ESPERA
	textos.add_child(_espera)
	_pista = Estilo.letrero("Clic derecho en el suelo: a dónde irán.", 15, _espera)
	_pista.add_theme_color_override(&"font_color", Estilo.AMARILLO)
	_cola.add_theme_constant_override(&"separation", 3)
	_espera.add_child(_cola)
	_avance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avance.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_espera.add_child(_avance)
	_parar = Estilo.boton("No repetir", func() -> void: repetir.emit(-1))
	_parar.tooltip_text = "Termina lo que ya se está preparando y no pide más"
	_cancelar = Estilo.boton("Cancelar", func() -> void: cancelar.emit())
	_cancelar.tooltip_text = "Quita el último de la fila y devuelve lo que costó"
	for boton: Button in [_parar, _cancelar]:
		boton.custom_minimum_size.y = 30
		_espera.add_child(boton)
	for barra: ProgressBar in [_vida, _avance]:
		barra.custom_minimum_size.y = 7
		barra.max_value = 1.0
		barra.step = 0.001
		barra.show_percentage = false
	arriba.add_child(_lado_mejoras)
	_lado_mejoras.add_child(_encabezado)
	_rotulo_mejoras = Estilo.letrero("Mejoras del edificio", 15, _encabezado)
	_rotulo_mejoras.add_theme_color_override(&"font_color", Estilo.AMARILLO)
	_rotulo_mejoras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_encabezado.custom_minimum_size.y = 30
	_mejoras.add_theme_constant_override(&"separation", 6)
	_lado_mejoras.add_child(_mejoras)
	columna.add_child(mando)
	_oferta.add_theme_constant_override(&"separation", 14)
	columna.add_child(_oferta)
	for par: Array in [["Parejas (Mayús + tecla)", _escuadras], ["Uno por uno", _fila]]:
		var parte := VBoxContainer.new()
		_oferta.add_child(parte)
		var rotulo := Estilo.letrero(par[0], 15, parte)
		rotulo.add_theme_color_override(&"font_color", Estilo.AMARILLO)
		_rotulos.append(rotulo)
		var en: GridContainer = par[1]
		en.columns = POR_FILA
		en.add_theme_constant_override(&"h_separation", 6)
		en.add_theme_constant_override(&"v_separation", 6)
		parte.add_child(en)
	add_to_group(Acciones.GRUPO)
	hide()


func preparar(faccion: DatosFaccion) -> void:
	_faccion = faccion


func poner_teclas() -> void:
	for i in _botones.size():
		# Si ofrece más cosas que teclas hay, las últimas solo se piden con el ratón.
		var cual := i % _datos.primeros().size()
		_botones[i].tecla = Estilo.tecla(ControlOrdenes.TECLAS_RECLUTAR[cual]) if cual < ControlOrdenes.TECLAS_RECLUTAR.size() else ""


func actualizar(simulacion: Simulacion, seleccion: Seleccion) -> void:
	var edificio := simulacion.edificio(seleccion.edificio)
	visible = edificio != null
	if edificio == null:
		return
	if edificio.datos != _datos or edificio.id != _cual:
		_cual = edificio.id
		_poner_botones(edificio.datos)
	mando.actualizar(simulacion, edificio)
	_titulo.text = "%s   %d/%d" % [edificio.datos.nombre, ceili(edificio.vida), edificio.datos.vida]
	if Fortines.es_fortin(edificio) and edificio.terminado():
		_titulo.text += "     Gente: %d de %d" % [Fortines.gente(edificio), edificio.datos.dotacion]
	_vida.value = edificio.vida / edificio.datos.vida
	_vida.modulate = EstadoTropa.color_de_vida(_vida.value) / Estilo.AMARILLO
	_estado.text = descripcion(edificio, simulacion.unidades.reduce(func(suma: int, u: Unidad) -> int:
		return suma + int(u.labora == edificio.id), 0))
	_avance.visible = not edificio.terminado() or not edificio.cola.is_empty() or edificio.repone != 0
	_avance.value = edificio.avance_recluta if edificio.terminado() else edificio.avance
	_espera.visible = _avance.visible or edificio.datos.opciones() > 0
	_pista.visible = not _avance.visible and edificio.repite == -1
	_parar.visible = edificio.repite != -1
	_fila.visible = edificio.terminado() and _fila.get_child_count() > 0
	_escuadras.visible = edificio.terminado() and not edificio.datos.escuadras.is_empty()
	for rotulo in _rotulos:
		rotulo.visible = _fila.visible and _escuadras.visible
	_oferta.visible = (_fila.visible or _escuadras.visible) and not mando.eligiendo
	_cancelar.visible = not edificio.cola.is_empty()
	_formar(edificio)
	_mejoras.visible = edificio.terminado() and not _casillas_mejora.is_empty()
	_rotulo_mejoras.text = "Mejoras del edificio" if _mejoras.visible else ""
	for i in _casillas_mejora.size():
		_pintar_mejora(_casillas_mejora[i], simulacion, edificio, i)
	if _desmontar:
		_desmontar.visible = simulacion.impedimento_desmontar(edificio) == Simulacion.Impedimento.NINGUNO
	for i in _botones.size():
		_botones[i].repite = edificio.repite == _cuales[i]
		_botones[i].modulate = Color.WHITE if simulacion.impedimento_recluta(edificio, _cuales[i]) \
			== Simulacion.Impedimento.NINGUNO else Estilo.COLOR_IMPEDIDO


static func _pintar_mejora(casilla: Casilla, simulacion: Simulacion, edificio: Edificio, cual: int) -> void:
	casilla.activa = edificio.mejora == cual
	casilla.nota = "Lista" if edificio.mejoras.has(cual) \
		else "%d s" % ceili((1.0 - edificio.avance_mejora) * edificio.datos.mejoras[cual].duracion) if casilla.activa else ""
	casilla.modulate = Color.WHITE if casilla.nota or simulacion.impedimento_mejora(edificio, cual) == Simulacion.Impedimento.NINGUNO \
		else Estilo.COLOR_IMPEDIDO


## "ayudan" son los ingenieros que trabajan en él.
static func descripcion(edificio: Edificio, ayudan := 0) -> String:
	if not edificio.terminado():
		return "En construcción: %d %%. %s" % [floori(edificio.avance * 100.0), "Con ingenieros termina antes." if ayudan == 0
			else "Le ayuda un ingeniero." if ayudan == 1 else "Le ayudan %d ingenieros." % ayudan]
	if ayudan:
		return "Un ingeniero lo repara." if ayudan == 1 else "Lo reparan %d ingenieros." % ayudan
	if Fortines.es_fortin(edificio):
		return "Lugar %d en la cadena: llega un relevo cada 12 s, y puedes poner otro fortín más adelante." % edificio.eslabon \
			if edificio.eslabon else "Aislado: los relevos tardan 30 s. Recupera lo que lo une a tu base, o construye otro fortín en medio."
	if edificio.repone:
		return "Prepara a uno que le falta al pelotón de afuera"
	var repite := edificio.datos.nombre_de(edificio.repite) if edificio.repite != -1 else ""
	if edificio.cola.is_empty():
		return "Pedirá otra vez en cuanto pueda: %s" % repite if repite else edificio.datos.descripcion
	return "Preparando: %s%s" % [edificio.datos.nombre_de(edificio.cola[0]), "     Se repite: %s" % repite if repite else ""]


## "3 fusileros, 1 médico".
static func de_quienes(escuadra: DatosEscuadra) -> String:
	var cuantos: Dictionary[String, int] = {}
	for miembro in escuadra.miembros:
		cuantos[miembro.nombre] = cuantos.get(miembro.nombre, 0) + 1
	return ", ".join(cuantos.keys().map(func(n: String) -> String: return "%d × %s" % [cuantos[n], n]))


## Los que esperan turno, del primero al último.
func _formar(edificio: Edificio) -> void:
	_cola.visible = not edificio.cola.is_empty()
	if _en_cola == Array(edificio.cola):
		return
	_en_cola.assign(edificio.cola)
	for viejo in _cola.get_children():
		viejo.queue_free()
	for cual in _en_cola:
		Estilo.simbolo(edificio.datos.miembros_de(cual)[0].icono, LADO_COLA, Color.WHITE, _cola)


func _poner_botones(datos: DatosEdificio) -> void:
	_datos = datos
	_en_cola.clear()
	_retrato.texture = _faccion.retrato_de(datos.icono)
	for boton in _botones:
		boton.queue_free()
	_botones.clear()
	_cuales.clear()
	for i in datos.recluta.size():
		if not datos.se_pide(i):
			continue
		_cuales.append(i)
		var suyo := datos.recluta[i]
		_botones.append(Casilla.de(suyo.icono, suyo.nombre, suyo.costo,
			"%s\n%s" % [suyo.que_hace(), AYUDA_REPETIR] if suyo.descripcion else AYUDA_REPETIR, reclutar.emit.bind(i)))
		_botones[-1].otro_clic.connect(repetir.emit.bind(i))
		_fila.add_child(_botones[-1])
	# Las que no caben en una fila van en dos.
	var en_dos := _botones.size() > POR_FILA
	_fila.columns = ceili(_botones.size() / 2.0) if en_dos else POR_FILA
	_escuadras.columns = 1 if en_dos else POR_FILA
	for vieja in _casillas_mejora:
		vieja.queue_free()
	_casillas_mejora.clear()
	for i in datos.mejoras.size():
		var suya := datos.mejoras[i]
		_casillas_mejora.append(Casilla.de(suya.icono, suya.nombre, suya.costo,
			"%s\nTarda %d s. Otro clic mientras se prepara: cancelar." % [suya.descripcion, suya.duracion], mejorar.emit.bind(i)))
		_mejoras.add_child(_casillas_mejora[i])
	if _desmontar:
		_desmontar.queue_free()
		_desmontar = null
	if not datos.es_nucleo:
		_desmontar = Estilo.boton_seguro("Desmontar", "¿Seguro?", desmontar.emit)
		_desmontar.tooltip_text = "Se quita y recuperas la mitad de lo que costó, menos lo que tenga dañado"
		_desmontar.custom_minimum_size.y = 30
		_encabezado.add_child(_desmontar)
	for i in datos.escuadras.size():
		var suya := datos.escuadras[i]
		var casilla := Casilla.de(suya.miembros[0].icono, suya.nombre, suya.costo(),
			"%s\n%s\n%s" % [de_quienes(suya), suya.descripcion, AYUDA_REPETIR], reclutar.emit.bind(datos.recluta.size() + i))
		casilla.otro_clic.connect(repetir.emit.bind(datos.recluta.size() + i))
		casilla.cantidad = suya.miembros.size()
		for miembro in suya.miembros.slice(-2 if suya.miembros.size() > 2 else -1):
			casilla.detras.append(miembro.icono)
		_botones.append(casilla)
		_cuales.append(datos.recluta.size() + i)
		_escuadras.add_child(casilla)
	poner_teclas()
