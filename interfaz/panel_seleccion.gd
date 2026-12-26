extends PanelContainer
## Resumen de lo seleccionado, abajo al centro. Sin selección se oculta.

var _texto := Label.new()


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	_texto.add_theme_font_size_override(&"font_size", 18)
	add_child(_texto)
	hide()


func actualizar(simulacion: Simulacion, seleccion: Seleccion) -> void:
	visible = not seleccion.esta_vacia()
	if visible:
		_texto.text = resumen(simulacion, seleccion)


static func resumen(simulacion: Simulacion, seleccion: Seleccion) -> String:
	if seleccion.ids().size() == 1:
		var unidad := simulacion.unidad(seleccion.ids()[0])
		if not unidad.datos.es_vehiculo:
			return _ficha(unidad)
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for id in seleccion.ids():
		var datos := simulacion.unidad(id).datos
		cuantos[datos] = cuantos.get(datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos],
			datos.nombre if cuantos[datos] == 1 else datos.nombre_plural])
	return "   ".join(partes)


## Quién es, qué ha hecho y cuánto le falta para ascender.
static func _ficha(unidad: Unidad) -> String:
	var falta := "Rango máximo"
	if unidad.rango < Escalafon.UMBRALES.size() - 1:
		falta = "Experiencia: %d de %d para %s" % [unidad.experiencia,
			Escalafon.UMBRALES[unidad.rango + 1], Escalafon.RANGOS[unidad.rango + 1].to_lower()]
	return "%s   %s\nDerribados: %d   %s" % [
		Escalafon.tratamiento(unidad), unidad.datos.nombre, unidad.derribados, falta]
