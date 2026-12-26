extends PanelContainer
## Resumen de lo seleccionado, abajo al centro. Sin selección se oculta. Con
## ingenieros elegidos trae los botones de lo que pueden construir y con morteros
## u obuses, el de bombardear.

signal fortificar(cual: int)
signal bombardear
signal bajar
signal patrullar

var _texto := Label.new()
var _fila := HBoxContainer.new()
var _botones: Array[Button] = []
var _fuego: Button
var _bajar: Button
var _patrullar: Button
## De quién son los botones que se ven.
var _datos: DatosUnidad


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	_texto.add_theme_font_size_override(&"font_size", 18)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override(&"separation", 8)
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.add_theme_constant_override(&"separation", 8)
	add_child(columna)
	columna.add_child(_texto)
	columna.add_child(_fila)
	_fuego = Estilo.boton("Bombardear un lugar   (%s)" % Estilo.tecla(&"orden_bombardear"),
		func() -> void: bombardear.emit())
	_fuego.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(_fuego)
	_bajar = Estilo.boton("Bajar a todos   (%s)" % Estilo.tecla(&"orden_bajar"), func() -> void: bajar.emit())
	_bajar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(_bajar)
	_patrullar = Estilo.boton("Patrullar una zona   (%s)" % Estilo.tecla(&"orden_patrullar"),
		func() -> void: patrullar.emit())
	_patrullar.tooltip_text = "Registran la zona casa por casa: unos cubren y otros entran"
	_patrullar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(_patrullar)
	hide()


func actualizar(simulacion: Simulacion, seleccion: Seleccion) -> void:
	visible = not seleccion.esta_vacia()
	if visible:
		_texto.text = resumen(simulacion, seleccion)
		_poner_botones(simulacion, seleccion)
		_fuego.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return simulacion.unidad(id).datos.arma.indirecta)
		_patrullar.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return Patrullas.puede(simulacion.unidad(id).datos))
		_bajar.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return not Transporte.pasajeros(simulacion, simulacion.unidad(id)).is_empty())


func _poner_botones(simulacion: Simulacion, seleccion: Seleccion) -> void:
	var datos: DatosUnidad = null
	for id in seleccion.ids():
		if datos == null and Ingenieria.es_ingeniero(simulacion.unidad(id).datos):
			datos = simulacion.unidad(id).datos
	_fila.visible = datos != null
	if datos == null:
		return
	if datos != _datos:
		_datos = datos
		for boton in _botones:
			boton.queue_free()
		_botones.clear()
		for i in datos.defensas.size():
			var defensa := datos.defensas[i]
			var boton := Estilo.boton("%s: %s   (%s)" % [defensa.nombre, defensa.costo if defensa.costo else "gratis",
				Estilo.tecla(ControlOrdenes.TECLAS_RECLUTAR[i])], func() -> void: fortificar.emit(i))
			boton.tooltip_text = defensa.descripcion
			_fila.add_child(boton)
			_botones.append(boton)
	for i in _botones.size():
		_botones[i].modulate = Color.WHITE \
			if simulacion.economia.suministros[ControlOrdenes.BANDO] >= datos.defensas[i].costo else Estilo.COLOR_IMPEDIDO


static func resumen(simulacion: Simulacion, seleccion: Seleccion) -> String:
	return _elegidos(simulacion, seleccion) + _de_patrulla(simulacion, seleccion)


## Cuánto lleva registrado la patrulla del primero que esté en una.
static func _de_patrulla(simulacion: Simulacion, seleccion: Seleccion) -> String:
	for id in seleccion.ids():
		var unidad := simulacion.unidad(id)
		var patrulla := simulacion.patrulla(unidad.patrulla)
		if patrulla == null:
			continue
		var casas := Patrullas.casas_de(simulacion, patrulla.centro, patrulla.radio)
		var listas := casas.filter(func(c: Casa) -> bool: return patrulla.revisadas.has(c.id)).size()
		var avance := "\nPatrulla: %d de %d casas registradas" % [listas, casas.size()] if casas else "\nPatrulla: recorre la zona"
		if patrulla.vueltas:
			avance += "   (vuelta %d)" % (patrulla.vueltas + 1)
		return avance + ("   %s" % Patrullas.texto(simulacion, unidad) if seleccion.ids().size() == 1 else "")
	return ""


static func _elegidos(simulacion: Simulacion, seleccion: Seleccion) -> String:
	if seleccion.ids().size() == 1:
		var unidad := simulacion.unidad(seleccion.ids()[0])
		if not unidad.datos.es_vehiculo:
			return _ficha(simulacion, unidad)
		if Acarreo.es_camion(unidad.datos):
			return "%s\n%s" % [unidad.datos.nombre, _labor(simulacion, unidad)]
		if Transporte.lleva_tropa(unidad.datos):
			return "%s\n%s" % [unidad.datos.nombre, _pasaje(simulacion, unidad)]
		if unidad.datos.arma.indirecta:
			return "%s\n%s" % [unidad.datos.nombre, _tiro(simulacion, unidad)]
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
	var dentro := Array(seleccion.ids()).filter(func(id: int) -> bool: return simulacion.unidad(id).dentro != 0).size()
	var solos := Array(seleccion.ids()).filter(func(id: int) -> bool: return simulacion.unidad(id).iniciativa != 0).size()
	if solos:
		partes.append("(por su cuenta: %d)" % solos)
	if dentro:
		partes.append("(en casas: %d)" % dentro)
	if drones:
		partes.append("(drones listos: %d de %d)" % [listos, drones])
	return "   ".join(partes)


## A quiénes lleva un transporte.
static func _pasaje(simulacion: Simulacion, vehiculo: Unidad) -> String:
	var dentro := Transporte.pasajeros(simulacion, vehiculo)
	if dentro.is_empty():
		return "Vacío: caben %d. Elige soldados y haz clic derecho en él" % vehiculo.datos.plazas
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for unidad in dentro:
		cuantos[unidad.datos] = cuantos.get(unidad.datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos], (datos.nombre if cuantos[datos] == 1 else datos.nombre_plural).to_lower()])
	return "Lleva %d de %d: %s\nSi lo destruyen, se pierden todos" % [dentro.size(), vehiculo.datos.plazas, ", ".join(partes)]


## Quién es, qué ha hecho y cuánto le falta para ascender.
static func _ficha(simulacion: Simulacion, unidad: Unidad) -> String:
	var falta := "Rango máximo"
	if unidad.rango < Escalafon.UMBRALES.size() - 1:
		falta = "Experiencia: %d de %d para %s" % [unidad.experiencia,
			Escalafon.UMBRALES[unidad.rango + 1], Escalafon.RANGOS[unidad.rango + 1].to_lower()]
	return "%s   %s\nDerribados: %d   %s%s" % [Escalafon.tratamiento(unidad), unidad.datos.nombre,
		unidad.derribados, falta, _especialidad(simulacion, unidad)] \
		+ ("\nPor su cuenta: %s" % Iniciativa.NOMBRES[unidad.iniciativa] if unidad.iniciativa else "")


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


## Qué está haciendo un mortero u obús.
static func _tiro(simulacion: Simulacion, unidad: Unidad) -> String:
	var arma := unidad.datos.arma
	if unidad.camina():
		return "En marcha: tarda %s s en quedar listo al detenerse" % String.num(arma.preparacion, 1)
	if Combate.bombardea(unidad):
		return "Bombardea: tiro %d de %d" % [mini(unidad.tarea.objetivo + 1, Combate.SALVA), Combate.SALVA]
	if unidad.objetivo:
		return "Dispara a lo que ven tus tropas"
	return "Espera a que alguien vea un blanco, de %d a %d m" % [arma.alcance_minimo, arma.alcance]


## Qué está haciendo un ingeniero.
static func _obra(simulacion: Simulacion, unidad: Unidad) -> String:
	var defensa := simulacion.defensa(unidad.labora)
	if defensa and not unidad.camina():
		return "Construyendo %s: %d %%" % [defensa.datos.nombre.to_lower(), 100 * defensa.avance()] \
			if defensa.bando == unidad.bando and defensa.retiro == 0.0 \
			else "Quitando %s: %d %%" % [defensa.datos.nombre.to_lower(), 100 * defensa.retiro / Ingenieria.TICKS_AL_RETIRAR]
	var puente := simulacion.puente(unidad.labora)
	if puente and not unidad.camina():
		return "Reparando el puente: %d %%" % (100 * puente.vida / puente.vida_maxima())
	if unidad.repara_hasta > simulacion.tick:
		return "Reparando un vehículo"
	return "Repara vehículos a su lado y descubre minas a %d m" % Ingenieria.DETECCION


## Lo que hay que saber del tirador, del ingeniero y del operador de dron en este momento.
static func _especialidad(simulacion: Simulacion, unidad: Unidad) -> String:
	if unidad.dentro and unidad.datos.dron == null and not Ingenieria.es_ingeniero(unidad.datos):
		return "\nDentro de una casa: solo lo ven a %d m si no dispara" % Combate.sigilo_de(unidad) \
			if Combate.escondida(simulacion, unidad) else "\nDentro de una casa: a la vista por disparar"
	if unidad.datos.sigilo > 0.0:
		return "\nOculto: solo lo ven de cerca" if Combate.escondida(simulacion, unidad) \
			else "\nA la vista: se oculta quieto y sin disparar"
	if Ingenieria.es_ingeniero(unidad.datos):
		return "\n" + _obra(simulacion, unidad)
	if unidad.datos.arma.indirecta:
		return "\n" + _tiro(simulacion, unidad)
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
