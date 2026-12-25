extends PanelContainer
## Resumen de lo seleccionado, abajo al centro. Sin selección se oculta.

var _texto := Label.new()


func _ready() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.07, 0.08, 0.78)
	fondo.set_corner_radius_all(4)
	fondo.set_content_margin_all(12)
	add_theme_stylebox_override(&"panel", fondo)
	_texto.add_theme_font_size_override(&"font_size", 18)
	add_child(_texto)
	hide()


func actualizar(simulacion: Simulacion, seleccion: Seleccion) -> void:
	visible = not seleccion.esta_vacia()
	if visible:
		_texto.text = resumen(simulacion, seleccion)


static func resumen(simulacion: Simulacion, seleccion: Seleccion) -> String:
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for id in seleccion.ids():
		var datos := simulacion.unidad(id).datos
		cuantos[datos] = cuantos.get(datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos],
			datos.nombre if cuantos[datos] == 1 else datos.nombre_plural])
	return "   ".join(partes)
