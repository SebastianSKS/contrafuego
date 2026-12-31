class_name Casilla
extends Button
## Un botón con imagen: el retrato de lo que se pide o el símbolo de una orden, con su
## nombre, lo que cuesta, cuántos hay y la tecla que hace lo mismo.

## Clic derecho sobre ella.
signal otro_clic

const RETRATO := Vector2(86.0, 82.0)
const ORDEN := Vector2(62.0, 56.0)
const LETRA := 12
## Las teclas de nombre largo, como vienen escritas en muchos teclados: enteras taparían el dibujo.
const TECLAS_CORTAS: Dictionary[String, String] = {"Retroceso": "Retr", "Insertar": "Ins", "Suprimir": "Supr", "Espacio": "Esp", "Escape": "Esc"}
const CAJA := preload("res://arte/iconos/suministros.svg")

var imagen: Texture2D:
	set(valor):
		if imagen != valor:
			imagen = valor
			queue_redraw()
var nombre := "":
	set(valor):
		if nombre != valor:
			nombre = valor
			queue_redraw()
var tecla := "":
	set(valor):
		if tecla != valor:
			tecla = valor
			queue_redraw()
## Lo que cuesta. Con -1 no se dice.
var costo := -1:
	set(valor):
		if costo != valor:
			costo = valor
			queue_redraw()
## Cuántos hay listos. Con -1 no se dice.
var cantidad := -1:
	set(valor):
		if cantidad != valor:
			cantidad = valor
			queue_redraw()
## Tapa el retrato: por qué hay que esperar.
var nota := "":
	set(valor):
		if nota != valor:
			nota = valor
			queue_redraw()
## Es lo que se está haciendo o lo que espera un clic en el mapa.
var activa := false:
	set(valor):
		if activa == valor:
			return
		activa = valor
		if activa:
			add_theme_stylebox_override(&"normal", Estilo.fondo_boton(&"pressed"))
			add_theme_stylebox_override(&"hover", Estilo.fondo_boton(&"hover_pressed"))
		else:
			remove_theme_stylebox_override(&"normal")
			remove_theme_stylebox_override(&"hover")
## Se vuelve a pedir solo cada vez que sale.
var repite := false:
	set(valor):
		if repite != valor:
			repite = valor
			queue_redraw()
var _es_orden := false
## Los demás de una escuadra: se asoman detrás del primero.
var detras: Array[Texture2D] = []


## El retrato de algo que se recluta o se construye.
static func de(cual: Texture2D, como: String, cuanto: int, ayuda: String, al_pulsar: Callable) -> Casilla:
	return _nueva(cual, como, cuanto, ayuda, al_pulsar, RETRATO)


static func de_orden(cual: Texture2D, como: String, ayuda: String, al_pulsar: Callable) -> Casilla:
	var nueva := _nueva(cual, como, -1, ayuda, al_pulsar, ORDEN)
	nueva._es_orden = true
	return nueva


static func _nueva(cual: Texture2D, como: String, cuanto: int, ayuda: String, al_pulsar: Callable, tamano: Vector2) -> Casilla:
	var nueva := Casilla.new()
	nueva.imagen = cual
	nueva.nombre = como
	nueva.costo = cuanto
	nueva.explicar(ayuda)
	nueva.custom_minimum_size = tamano
	nueva.focus_mode = Control.FOCUS_NONE
	nueva.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	nueva.clip_contents = true
	nueva.pressed.connect(al_pulsar)
	return nueva


## Lo que se lee al dejarle el cursor encima.
func explicar(ayuda: String) -> void:
	tooltip_text = "%s\n%s" % [nombre, ayuda] if ayuda else nombre


func _gui_input(evento: InputEvent) -> void:
	var clic := evento as InputEventMouseButton
	if clic and clic.pressed and clic.button_index == MOUSE_BUTTON_RIGHT and otro_clic.has_connections():
		otro_clic.emit()
		accept_event()


func _draw() -> void:
	var letra := get_theme_default_font()
	var pie := size.y - 18.0
	if _es_orden:
		var lado := minf(pie - 8.0, 40.0)
		draw_texture_rect(imagen, Rect2((size.x - lado) / 2.0, 5.0, lado, lado), false, Estilo.AMARILLO if activa else Estilo.HUESO)
	else:
		# Se asienta en el renglón del nombre, como en un aparador.
		draw_rect(Rect2(1.0, 3.0, size.x - 2.0, pie - 3.0), Color(Estilo.acento, 0.16))
		for i in mini(detras.size(), 2):
			var lado := (pie - 2.0) * 0.86
			draw_texture_rect(detras[i], Rect2((size.x - lado) / 2.0 + (19.0 if i else -19.0), pie - lado, lado, lado), false, Color(0.72, 0.78, 0.8))
		draw_texture_rect(imagen, Rect2((size.x - pie + 2.0) / 2.0, 2.0, pie - 2.0, pie - 2.0), false)
		draw_rect(Rect2(1.0, pie, size.x - 8.0, 17.0), Color(0.05, 0.065, 0.07, 0.9))
	# Un nombre largo se achica, y si ni así cabe se aprieta a lo ancho: nunca se corta.
	var cabe := size.x - 6.0
	var tamano := LETRA if letra.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x <= cabe else LETRA - 2
	var ancho_nombre := letra.get_string_size(nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	var aprieta := minf(cabe / maxf(ancho_nombre, 1.0), 1.0)
	draw_set_transform(Vector2(3.0 + (cabe - ancho_nombre * aprieta) / 2.0, size.y - 5.0), 0.0, Vector2(aprieta, 1.0))
	draw_string(letra, Vector2.ZERO, nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, Estilo.HUESO)
	draw_set_transform(Vector2.ZERO)
	if nota:
		draw_rect(Rect2(1.0, 3.0, size.x - 2.0, pie - 3.0), Color(0.05, 0.065, 0.07, 0.72))
		draw_string(Estilo.NEGRITA, Vector2(0.0, pie / 2.0 + 7.0), nota, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Estilo.AMARILLO)
	elif costo >= 0:
		var texto := str(costo) if costo else "gratis"
		var ancho := Estilo.NEGRITA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		var desde := size.x - ancho - 5.0
		_sombreado(texto, Vector2(desde, pie - 4.0), 14, Estilo.AMARILLO)
		if costo:
			draw_texture_rect(CAJA, Rect2(desde - 14.0, pie - 15.0, 12.0, 12.0), false, Estilo.AMARILLO)
	if tecla:
		var corta: String = TECLAS_CORTAS.get(tecla, tecla if tecla.length() <= 5 else tecla.left(4) + ".")
		var chica := corta.length() > 2
		_sombreado(corta, Vector2(5.0 if chica else 8.0, 14.0 if chica else 16.0), 11 if chica else 13, Estilo.HUESO if _es_orden else Color.WHITE)
	if cantidad >= 0:
		_sombreado(str(cantidad), Vector2(size.x - 16.0, 17.0), 15, Estilo.AMARILLO if cantidad else Estilo.SUAVE)
	if repite:
		_dibujar_vuelta(Vector2(13.0, pie - 12.0))


## Dos flechas que se persiguen.
func _dibujar_vuelta(centro: Vector2) -> void:
	draw_circle(centro, 10.5, Color(0.03, 0.04, 0.045, 0.9))
	for media in 2:
		var desde := PI * media + 0.2
		draw_arc(centro, 6.0, desde, desde + 2.1, 10, Estilo.AMARILLO, 2.0, true)
		var punta := desde + 2.1
		var en := centro + Vector2.from_angle(punta) * 6.0
		var sigue := Vector2.from_angle(punta + PI / 2.0)
		var afuera := Vector2.from_angle(punta)
		draw_colored_polygon([en + sigue * 4.5, en + afuera * 3.4, en - afuera * 3.4], Estilo.AMARILLO)


func _sombreado(texto: String, donde: Vector2, tamano: int, color: Color) -> void:
	draw_string_outline(Estilo.NEGRITA, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 5, Color(0.03, 0.04, 0.045))
	draw_string(Estilo.NEGRITA, donde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, color)
