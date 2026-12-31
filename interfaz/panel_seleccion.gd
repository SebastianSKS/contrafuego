extends PanelContainer
## Los elegidos, abajo al centro: una tarjeta por cada uno y los botones de lo que
## pueden hacer. Sin selección se oculta.

signal fortificar(cual: int)
## Se pulsó el botón de esa orden: el nombre de su tecla en Acciones.
signal ordenar(cual: StringName)

const ICONOS: Dictionary[StringName, Texture2D] = {
	&"orden_avanzar": preload("res://arte/iconos/orden_avanzar.svg"),
	&"orden_alto": preload("res://arte/iconos/orden_alto.svg"),
	&"orden_mantener": preload("res://arte/iconos/orden_mantener.svg"),
	&"orden_patrullar": preload("res://arte/iconos/orden_patrullar.svg"),
	&"orden_dron": preload("res://arte/iconos/orden_dron.svg"),
	&"volar_dron": preload("res://arte/iconos/orden_volar.svg"),
	&"orden_bombardear": preload("res://arte/iconos/orden_bombardear.svg"),
	&"orden_bajar": preload("res://arte/iconos/orden_bajar.svg"),
	&"orden_granada": preload("res://arte/iconos/orden_granada.svg"),
	&"orden_humo": preload("res://arte/iconos/orden_humo.svg"),
	&"orden_alto_el_fuego": preload("res://arte/iconos/orden_alto_el_fuego.svg"),
	&"orden_orientar": preload("res://arte/iconos/orden_orientar.svg"),
	&"orden_atrincherar": preload("res://arte/iconos/orden_atrincherar.svg"),
	&"orden_escuadra": preload("res://arte/iconos/orden_escuadra.svg"),
	&"orden_replegar": preload("res://arte/iconos/orden_replegar.svg"),
	&"orden_reserva": preload("res://arte/iconos/orden_reserva.svg"),
}
const SUPRIMIR := preload("res://arte/iconos/orden_suprimir.svg")
const BOMBARDEAR := "Morteros, obuses y cohetes tiran una salva a donde hagas clic, aunque nadie vea qué hay ahí"
const BARRER := "Las ametralladoras barren el lugar donde hagas clic: quien esté ahí casi no se asoma ni dispara. Matan menos.\nArrastrando se reparten a lo largo"
## Con más tipos que estos, el renglón solo dice cuántos son: el resto está en las tarjetas.
const TIPOS_EN_TEXTO := 3

var tarjetas := FichasTropa.new()

var _texto := Label.new()
var _quienes := BoxContainer.new()
var _fila := HBoxContainer.new()
var _botones: Array[Casilla] = []
var _casa: Casilla
var _espera := &""
var _avanzar: Casilla
var _dron: Casilla
var _volar: Casilla
var _fuego: Casilla
var _bajar: Casilla
var _patrullar: Casilla
var _callar: Casilla
var _orientar: Casilla
var _cavar: Casilla
var _juntar: Casilla
var _reserva: Casilla
## En el orden de Granadas: la que estalla y la de humo.
var _lanzar: Array[Casilla] = []
var _ordenes: Dictionary[StringName, Casilla] = {}
## De quién son los botones que se ven.
var _datos: DatosUnidad
var _faccion: DatosFaccion


func preparar(faccion: DatosFaccion) -> void:
	_faccion = faccion


func _ready() -> void:
	add_theme_stylebox_override(&"panel", Estilo.fondo_panel())
	_texto.add_theme_font_size_override(&"font_size", 17)
	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_theme_constant_override(&"separation", 8)
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila.add_theme_constant_override(&"separation", 8)
	add_child(columna)
	_quienes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quienes.add_theme_constant_override(&"separation", 8)
	_quienes.add_child(_texto)
	_quienes.add_child(tarjetas)
	tarjetas.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	columna.add_child(_quienes)
	# Primero, a dónde y cómo se mueven. Luego, cómo pelean.
	var renglon := HBoxContainer.new()
	renglon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	renglon.add_theme_constant_override(&"separation", 16)
	columna.add_child(renglon)
	var ordenes := _renglon(renglon)
	var de_combate := _renglon(renglon)
	columna.add_child(_fila)
	_avanzar = _boton(ordenes, &"orden_avanzar", "Avanzar", "Van hacia donde hagas clic y se detienen a pelear con quien encuentren")
	_boton(ordenes, &"orden_alto", "Alto", "Se detienen donde están. Si hace falta, se cubren solos")
	_boton(ordenes, &"orden_mantener", "Mantener", "Se detienen y no hacen nada por su cuenta, ni cubrirse")
	_patrullar = _boton(ordenes, &"orden_patrullar", "Patrullar", "Registran la zona casa por casa: unos cubren y otros entran.\nClic en el centro; arrastrando se escoge el tamaño")
	_orientar = _boton(ordenes, &"orden_orientar", "Orientar", "Cuidan el lado hacia donde hagas clic o arrastres: se cubren de él, y un vehículo le da el frente.\nSi van en camino, lo hacen al llegar")
	_cavar = _boton(ordenes, &"orden_atrincherar", "Atrincherar", "Cada soldado cava un pozo donde está y se queda en él: gratis, cubre por todos lados.\nSi los atacan, tiran mientras cavan. Con Mayús, al llegar a donde van")
	_juntar = _boton(ordenes, &"orden_escuadra", "Pelotón", "Los elegidos quedan como un solo pelotón. Sirve para partir uno o juntar varios.\nPara elegir solo a algunos: Alt y clic en cada uno, o sus tarjetas")
	_boton(ordenes, &"orden_replegar", "Replegarse", "Vuelven corriendo a tu hospital, taller o base más a la mano. No tiran, pero cuesta mucho darles.\nSirve para salvar a un pelotón antes de perderlo: junto a un hospital se cura y se completa solo")
	_reserva = _boton(ordenes, &"orden_reserva", "Reserva", "Quedan a disposición de tus comandantes: los mandan a donde alguien pida ayuda por radio y luego los regresan.\nLos que reclutas entran solos a la reserva. En cuanto les das una orden, salen de ella")
	_lanzar.append(_boton(de_combate, &"orden_granada", "Granada", "Uno la lanza a donde hagas clic, por encima de los muros. En una casa alcanza a todos los de adentro.\nCon Mayús sigues lanzando. El número dice cuántas hay listas"))
	_lanzar.append(_boton(de_combate, &"orden_humo", "Humo", "Tapa la vista y los tiros de los dos bandos. Sirve para cruzar o para sacar a alguien.\nLos morteros tiran igual. El número dice cuántas hay listas"))
	_callar = _boton(de_combate, &"orden_alto_el_fuego", "Alto el fuego", "No disparan hasta que les mandes pelear o vuelvas a pulsarlo. Para emboscar")
	_dron = _boton(de_combate, &"orden_dron", "Dron", "Vuela a donde hagas clic y vigila.\nPara estrellarlo: clic derecho en un enemigo")
	_volar = _boton(de_combate, &"volar_dron", "Volar", "Lo manejas tú, viendo por su cámara")
	_fuego = _boton(de_combate, &"orden_bombardear", "Bombardear", BOMBARDEAR)
	_bajar = _boton(de_combate, &"orden_bajar", "Bajar", "Bajan todos los que lleva")
	add_to_group(Acciones.GRUPO)
	hide()


func _renglon(en: Control) -> HBoxContainer:
	var renglon := HBoxContainer.new()
	renglon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	renglon.add_theme_constant_override(&"separation", 4)
	en.add_child(renglon)
	return renglon


func poner_teclas() -> void:
	for cual in _ordenes:
		_ordenes[cual].tecla = Estilo.tecla(cual)
	# Los de fortificar se vuelven a hacer.
	_datos = null


func _boton(en: Control, cual: StringName, texto: String, ayuda: String) -> Casilla:
	var boton := Casilla.de_orden(ICONOS[cual], texto, ayuda, ordenar.emit.bind(cual))
	boton.tecla = Estilo.tecla(cual)
	en.add_child(boton)
	_ordenes[cual] = boton
	return boton


## "espera" es la orden que aguarda un clic en el mapa, o nada.
func actualizar(simulacion: Simulacion, seleccion: Seleccion, espera: StringName, delta: float) -> void:
	visible = not seleccion.esta_vacia()
	_espera = espera
	if visible:
		_texto.text = resumen(simulacion, seleccion)
		tarjetas.actualizar(simulacion, seleccion, delta)
		# Uno solo: su ficha va junto a su tarjeta. Varios: el resumen va arriba.
		var varios := seleccion.ids().size() > 1
		if _quienes.vertical != varios or tarjetas.get_index() != int(varios):
			_quienes.vertical = varios
			_quienes.move_child(tarjetas, int(varios))
		for cual in _ordenes:
			_ordenes[cual].activa = cual == espera
		_avanzar.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return not Acarreo.es_camion(simulacion.unidad(id).datos))
		_cavar.visible = Array(seleccion.ids()).any(func(id: int) -> bool: return not simulacion.unidad(id).datos.es_vehiculo)
		_juntar.visible = _son_varias(simulacion, seleccion)
		_poner_reserva(simulacion, seleccion)
		_poner_de_combate(simulacion, seleccion)
		_dron.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return simulacion.unidad(id).datos.dron != null)
		_volar.visible = _dron.visible
		_poner_botones(simulacion, seleccion)
		_patrullar.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return Patrullas.puede(simulacion.unidad(id).datos))
		_bajar.visible = Array(seleccion.ids()).any(func(id: int) -> bool:
			return not Transporte.pasajeros(simulacion, simulacion.unidad(id)).is_empty())


func _poner_reserva(simulacion: Simulacion, seleccion: Seleccion) -> void:
	_reserva.visible = simulacion.mando.escucha[ControlOrdenes.BANDO] and _avanzar.visible
	if not _reserva.visible:
		return
	var suyos: Array[Unidad] = []
	for id in seleccion.ids():
		suyos.append(simulacion.unidad(id))
	_reserva.activa = Mando.a_su_cargo(suyos)


## Si con los elegidos se puede hacer una escuadra distinta de las que ya hay.
static func _son_varias(simulacion: Simulacion, seleccion: Seleccion) -> bool:
	var primera := simulacion.unidad(seleccion.ids()[0]).escuadra
	for id in seleccion.ids():
		if simulacion.unidad(id).escuadra != primera:
			return true
	var suyos := simulacion.unidades.filter(func(u: Unidad) -> bool: return u.bando == ControlOrdenes.BANDO and u.escuadra == primera).size()
	return seleccion.ids().size() > 1 if primera == 0 else suyos != seleccion.ids().size()


## Cuántas granadas hay listas y si los elegidos están callados.
func _poner_de_combate(simulacion: Simulacion, seleccion: Seleccion) -> void:
	_callar.visible = _avanzar.visible
	_orientar.visible = _avanzar.visible
	var callados := true
	var llevan := [0, 0]
	var listas := [0, 0]
	for id in seleccion.ids():
		var unidad := simulacion.unidad(id)
		callados = callados and (unidad.sin_fuego or Acarreo.es_camion(unidad.datos))
		for cual in 2:
			llevan[cual] += int(Granadas.de(unidad.datos, cual) != null)
			listas[cual] += int(Granadas.lista(simulacion, unidad, cual))
	for cual in 2:
		_lanzar[cual].visible = llevan[cual] > 0
		_lanzar[cual].cantidad = listas[cual]
		_lanzar[cual].self_modulate = Color.WHITE if listas[cual] else Estilo.COLOR_IMPEDIDO
	_poner_fuego(simulacion, seleccion)
	_callar.nombre = "Fuego libre" if callados else "Alto el fuego"
	_callar.activa = callados


## El mismo botón sirve a la artillería y a las ametralladoras: dice lo que harían los elegidos.
func _poner_fuego(simulacion: Simulacion, seleccion: Seleccion) -> void:
	var armas := Array(seleccion.ids()).map(func(id: int) -> DatosArma: return simulacion.unidad(id).datos.arma)
	var bombardean := armas.any(func(a: DatosArma) -> bool: return a.indirecta)
	var barren := armas.any(func(a: DatosArma) -> bool: return a.barrido > 0.0)
	_fuego.visible = bombardean or barren
	_fuego.imagen = ICONOS[&"orden_bombardear"] if bombardean else SUPRIMIR
	_fuego.nombre = "Fuego al área" if bombardean and barren else "Suprimir" if barren else "Bombardear"
	_fuego.explicar("%s.\n%s" % [BARRER, BOMBARDEAR] if bombardean and barren else BARRER if barren else BOMBARDEAR)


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
		if _casa:
			_casa.queue_free()
		for i in datos.defensas.size():
			var defensa := datos.defensas[i]
			var boton := Casilla.de(_faccion.retrato_de(defensa.icono), defensa.nombre, defensa.costo, defensa.descripcion, fortificar.emit.bind(i))
			boton.tecla = Estilo.tecla(ControlOrdenes.tecla_de_defensa(i))
			_fila.add_child(boton)
			_botones.append(boton)
		_casa = Casilla.de_orden(preload("res://arte/iconos/casa.svg"), "Casa",
			"Llena de costales la casa en la que hagas clic: aguanta más y protege más a quien esté dentro, sea de quien sea",
			ordenar.emit.bind(ControlOrdenes.TECLA_CASA))
		_casa.costo = Casa.COSTO_OBRA
		_casa.custom_minimum_size = Casilla.RETRATO
		_casa.tecla = Estilo.tecla(ControlOrdenes.TECLA_CASA)
		_fila.add_child(_casa)
	_casa.activa = _espera == ControlOrdenes.TECLA_CASA
	_casa.modulate = Color.WHITE if simulacion.economia.suministros[ControlOrdenes.BANDO] >= Casa.COSTO_OBRA else Estilo.COLOR_IMPEDIDO
	for i in _botones.size():
		_botones[i].modulate = Color.WHITE \
			if simulacion.economia.suministros[ControlOrdenes.BANDO] >= datos.defensas[i].costo else Estilo.COLOR_IMPEDIDO


static func resumen(simulacion: Simulacion, seleccion: Seleccion) -> String:
	return _nombre_de_peloton(simulacion, seleccion) + _elegidos(simulacion, seleccion) + _de_patrulla(simulacion, seleccion)


## Cómo se llama en la radio, si todos son del mismo pelotón.
static func _nombre_de_peloton(simulacion: Simulacion, seleccion: Seleccion) -> String:
	var primera := simulacion.unidad(seleccion.ids()[0])
	if primera.datos.es_vehiculo or Array(seleccion.ids()).any(func(id: int) -> bool: return simulacion.unidad(id).escuadra != primera.escuadra):
		return ""
	var nombre := Radio.peloton(simulacion, primera.escuadra)
	return nombre + ".   " if nombre else ""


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
			return "%s%s\n%s" % [unidad.datos.nombre, _humo(simulacion, unidad), _pasaje(simulacion, unidad)]
		if unidad.datos.arma.indirecta:
			return "%s\n%s" % [unidad.datos.nombre, _tiro(simulacion, unidad)]
		if unidad.datos.cortina or unidad.datos.arma.barrido > 0.0:
			return unidad.datos.nombre + _humo(simulacion, unidad) + _barrido(unidad)
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for id in seleccion.ids():
		var datos := simulacion.unidad(id).datos
		cuantos[datos] = cuantos.get(datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos],
			datos.nombre if cuantos[datos] == 1 else datos.nombre_plural])
	if cuantos.size() > TIPOS_EN_TEXTO:
		partes = ["%d elegidos" % seleccion.ids().size()]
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
	return "   ".join(partes) + _faltan(simulacion, simulacion.unidad(seleccion.ids()[0]))


## Si los elegidos empiezan por un pelotón incompleto, cuántos le faltan y cómo se reponen.
static func _faltan(simulacion: Simulacion, unidad: Unidad) -> String:
	var cuantos := simulacion.pelotones.faltan(simulacion, unidad.escuadra).size()
	return "" if cuantos == 0 else "\nAl pelotón le falta%s %d: llega%s solo%s junto a un hospital" % \
		["n" if cuantos > 1 else "", cuantos, "n" if cuantos > 1 else "", "s" if cuantos > 1 else ""]


## Si tiene lista la cortina que suelta solo, o cuánto le falta.
static func _humo(simulacion: Simulacion, unidad: Unidad) -> String:
	if unidad.datos.cortina == null:
		return ""
	var falta := Cortinas.espera(simulacion, unidad)
	return "   Humo automático: %s" % ("%d s" % falta if falta else "listo")


## A quiénes lleva un transporte.
static func _pasaje(simulacion: Simulacion, vehiculo: Unidad) -> String:
	var dentro := Transporte.pasajeros(simulacion, vehiculo)
	if dentro.is_empty():
		if vehiculo.datos.encima:
			return "Encima caben %d: elige soldados y haz clic derecho en él. Si le tiran, saltan solos" % vehiculo.datos.plazas
		return "Vacío: caben %d. Elige soldados y haz clic derecho en él" % vehiculo.datos.plazas
	var cuantos: Dictionary[DatosUnidad, int] = {}
	for unidad in dentro:
		cuantos[unidad.datos] = cuantos.get(unidad.datos, 0) + 1
	var partes: PackedStringArray = []
	for datos in cuantos:
		partes.append("%d %s" % [cuantos[datos], (datos.nombre if cuantos[datos] == 1 else datos.nombre_plural).to_lower()])
	return "Lleva %d de %d: %s\n%s" % [dentro.size(), vehiculo.datos.plazas, ", ".join(partes),
		"Van encima: si le tiran, saltan solos" if vehiculo.datos.encima else "Si lo destruyen, se pierden todos"]


## Quién es, qué ha hecho y cuánto le falta para ascender.
static func _ficha(simulacion: Simulacion, unidad: Unidad) -> String:
	var falta := "Rango máximo"
	if unidad.rango < Escalafon.UMBRALES.size() - 1:
		falta = "Experiencia: %d de %d para %s" % [unidad.experiencia,
			Escalafon.UMBRALES[unidad.rango + 1], Escalafon.RANGOS[unidad.rango + 1].to_lower()]
	return "%s   %s\nDerribados: %d   %s%s" % [Escalafon.tratamiento(unidad), unidad.datos.nombre,
		unidad.derribados, falta, _especialidad(simulacion, unidad)] \
		+ ("\nPor su cuenta: %s" % Iniciativa.NOMBRES[unidad.iniciativa] if unidad.iniciativa else "") + _faltan(simulacion, unidad)


## Qué está haciendo un camión.
static func _labor(simulacion: Simulacion, camion: Unidad) -> String:
	var lleva := "Lleva %d suministros. " % camion.carga if camion.carga else ""
	if not camion.acarrea:
		return lleva + ("Parado: con un clic derecho vuelve a trabajar" if camion.base
			else "Parado: clic derecho en un punto tuyo o en tu Puesto")
	if camion.tarea:
		return lleva + "Cumple tu orden y luego sigue acarreando"
	if camion.carga:
		var casa := Acarreo.casa_de(simulacion, camion)
		return lleva + ("Descargando" if camion.faena else "Va a tu %s" % casa.datos.nombre if casa else "")
	if camion.base:
		var base := simulacion.edificio(camion.base)
		return "Sin base" if base == null else "Cargando: %d %%" % (100 * camion.faena / Acarreo.TICKS_AL_CARGAR) if camion.faena \
			else "Va a la retaguardia por %d suministros para tu %s" % [Convoyes.carga_de(base, camion.datos), base.datos.nombre]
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


## Lo que lleva de una orden de suprimir. Nada si no tiene esa orden.
static func _barrido(unidad: Unidad) -> String:
	if unidad.tarea == null or unidad.tarea.tipo != Orden.Tipo.SUPRIMIR:
		return ""
	if not Combate.barre(unidad):
		return "\nVa a donde alcance a suprimir ese lugar"
	return "\nSuprime: ráfaga %d de %d. Ahí casi nadie se asoma" % [mini(unidad.tarea.objetivo / unidad.datos.arma.disparos_por_rafaga + 1, Combate.RAFAGAS), Combate.RAFAGAS]


## Qué está haciendo un ingeniero.
static func _obra(simulacion: Simulacion, unidad: Unidad) -> String:
	var defensa := simulacion.defensa(unidad.labora)
	if defensa and not unidad.camina():
		return "Construyendo %s: %d %%" % [defensa.datos.nombre.to_lower(), 100 * defensa.avance()] \
			if defensa.bando == unidad.bando and defensa.retiro == 0.0 \
			else "Quitando %s: %d %%" % [defensa.datos.nombre.to_lower(), 100 * defensa.retiro / Ingenieria.ticks_al_quitar(defensa)]
	var casa := simulacion.casa(unidad.labora)
	if casa and not unidad.camina():
		return "Fortificando la casa: %d %%" % (100 * casa.obra / Casa.TICKS_OBRA)
	var puente := simulacion.puente(unidad.labora)
	if puente and not unidad.camina():
		return "Reparando el puente: %d %%" % (100 * puente.vida / puente.vida_maxima())
	var edificio := simulacion.edificio(unidad.labora)
	if edificio and not unidad.camina():
		return "Reparando %s: %d %%" % [edificio.datos.nombre.to_lower(), 100 * edificio.vida / edificio.datos.vida] \
			if edificio.terminado() else "Ayuda en la obra de %s: %d %%" % [edificio.datos.nombre.to_lower(), 100 * edificio.avance]
	if unidad.repara_hasta > simulacion.tick:
		return "Reparando un vehículo"
	return "Repara vehículos a su lado y descubre minas a %d m" % Ingenieria.DETECCION


## Lo que hay que saber del tirador, del ingeniero y del operador de dron en este momento.
static func _especialidad(simulacion: Simulacion, unidad: Unidad) -> String:
	if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.ATRINCHERARSE:
		var pozo := simulacion.ingenieria.en_celda(Vector2i(unidad.tarea.destino.floor()))
		return "\nCavando su pozo: %d %%" % (100 * pozo.avance()) if pozo else "\nVa a cavar su pozo"
	if unidad.tarea and unidad.tarea.tipo == Orden.Tipo.SUPRIMIR:
		return _barrido(unidad)
	if unidad.en_azotea and unidad.datos.dron == null:
		return "\nEn la azotea: ve y tira más lejos, pero todos lo ven"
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
		return "\nDron listo: %s y clic, o clic derecho en un enemigo" % Acciones.letrero(&"orden_dron") if espera <= 0 \
			else "\nDron listo en %d s" % espera
	if volando.regresa:
		return "\nDron de regreso: hay interferencia" if volando.cortado else "\nDron de regreso"
	return "\nDron %s   Batería: %d s" % ["al ataque" if volando.objetivo else "en vuelo",
		ceili(float(maxi(volando.bateria, 0)) / Simulacion.TICKS_POR_SEGUNDO)]
