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
			return _ficha(simulacion, unidad)
		if Acarreo.es_camion(unidad.datos):
			return "%s\n%s" % [unidad.datos.nombre, _labor(simulacion, unidad)]
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for id in seleccion.ids():
		var datos := simulacion.unidad(id).datos
		cuantos[datos] = cuantos.get(datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos],
			datos.nombre if cuantos[datos] == 1 else datos.nombre_plural])
	var drones := 0
	var listos := 0
	for id in seleccion.ids():
		var unidad := simulacion.unidad(id)
		drones += int(unidad.datos.dron != null)
		listos += int(unidad.dron == 0 and Vuelo.disponible(simulacion, unidad))
	if drones:
		partes.append("(drones listos: %d de %d)" % [listos, drones])
	return "   ".join(partes)


## Quién es, qué ha hecho y cuánto le falta para ascender.
static func _ficha(simulacion: Simulacion, unidad: Unidad) -> String:
	var falta := "Rango máximo"
	if unidad.rango < Escalafon.UMBRALES.size() - 1:
		falta = "Experiencia: %d de %d para %s" % [unidad.experiencia,
			Escalafon.UMBRALES[unidad.rango + 1], Escalafon.RANGOS[unidad.rango + 1].to_lower()]
	return "%s   %s\nDerribados: %d   %s%s" % [Escalafon.tratamiento(unidad), unidad.datos.nombre,
		unidad.derribados, falta, _especialidad(simulacion, unidad)]


## Qué está haciendo un camión.
static func _labor(simulacion: Simulacion, camion: Unidad) -> String:
	var lleva := "Lleva %d suministros. " % camion.carga if camion.carga else ""
	if not camion.acarrea:
		return lleva + "Parado: clic derecho en un punto tuyo o en tu Puesto"
	if camion.tarea:
		return lleva + "Cumple tu orden y luego sigue acarreando"
	if camion.carga:
		return lleva + ("Descargando" if camion.faena else "Va al Puesto de Mando")
	if camion.punto == -1:
		return "Sin trabajo: necesita un punto capturado sin otro camión"
	var trae := Acarreo.carga_de(simulacion, camion.datos, camion.bando, camion.punto) \
		if simulacion.nucleo(camion.bando) else 0
	if camion.faena:
		return "Cargando %d suministros: %d %%" % [trae, 100 * camion.faena / Acarreo.TICKS_AL_CARGAR]
	return "Va por %d suministros" % trae


## Lo que hay que saber del tirador y del operador de dron en este momento.
static func _especialidad(simulacion: Simulacion, unidad: Unidad) -> String:
	if unidad.datos.sigilo > 0.0:
		return "\nOculto: solo lo ven de cerca" if Combate.escondida(simulacion, unidad) \
			else "\nA la vista: se oculta quieto y sin disparar"
	if unidad.datos.dron == null:
		return ""
	var volando := simulacion.dron(unidad.dron)
	if volando == null:
		var espera := ceili(float(unidad.dron_listo_en - simulacion.tick) / Simulacion.TICKS_POR_SEGUNDO)
		return "\nDron listo: D y clic, o clic derecho en un enemigo" if espera <= 0 \
			else "\nDron listo en %d s" % espera
	if volando.regresa:
		return "\nDron de regreso"
	return "\nDron %s   Batería: %d s" % ["al ataque" if volando.objetivo else "en vuelo",
		ceili(float(maxi(volando.bateria, 0)) / Simulacion.TICKS_POR_SEGUNDO)]
