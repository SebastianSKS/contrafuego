class_name EstadoPartida
extends RefCounted
## Convierte una partida en datos simples y la reconstruye exactamente igual.
##
## Las variables de cada objeto se copian por nombre: una nueva se guarda sola.
## Las de los Resources no: de ellos solo se anota su ruta. Lo que se puede volver
## a calcular (rutas, coberturas, terreno) no se guarda.

## Solo se cargan datos del propio juego, diga lo que diga el archivo.
const CARPETA_DATOS := "res://datos/"


## No comparte nada con la partida: puede seguir jugándose mientras se escribe.
static func guardar(sim: Simulacion) -> Dictionary:
	var datos := {
		tick = sim.tick,
		siguiente_id = sim._siguiente_id,
		bajas = sim.bajas,
		salvados = sim.salvados,
		desenlace = sim.desenlace,
		azar = [sim.combate._azar.seed, sim.combate._azar.state],
		en_vuelo = sim.combate._en_vuelo,
		humos = sim.humos,
		suministros = sim.economia.suministros,
		iniciales = sim.economia.iniciales,
		convoyes = sim.economia.convoyes.activos,
		puntos = sim.economia.puntos.map(campos),
		edificios = sim.edificios.map(campos),
		casas = sim.casas.map(campos),
		puentes = sim.puentes.map(campos),
		destrozos = {rotas = sim.destrozos.rotas, golpes = sim.destrozos.golpes},
		unidades = sim.unidades.map(campos),
		heridos = sim.heridos.map(campos),
		a_bordo = sim.a_bordo.map(campos),
		rendidos = sim.rendidos.map(campos),
		presos = sim.presos,
		pelotones = sim.pelotones.guardar(),
		turnos = {turnos = sim.pelotones.turnos, salieron = sim.pelotones.salieron},
		cuentas = sim.economia.cuentas,
		informe = campos(sim.informe),
		conquista = campos(sim.conquista),
		zonas = sim.zonas.guardar(),
		mando = sim.mando.guardar(),
		patrullas = sim.patrullas.map(campos),
		drones = sim.drones.map(campos),
		naves = sim.aviacion.naves.map(campos),
		fuegos = sim.aviacion.fuegos,
		saltos = sim.aviacion.saltos,
		aire_listo_en = sim.aviacion.listo_en,
		defensas = sim.defensas.map(campos),
		# En pausa se pueden dar órdenes que aún no se aplican.
		ordenes = sim._ordenes.map(func(o: Orden) -> Dictionary: return o.a_diccionario()),
	}
	return bytes_to_var(var_to_bytes(datos))


## "mapa" es el terreno original, sin los edificios de la partida. Devuelve null
## si los datos piden algo que el juego no tiene.
static func restaurar(datos: Dictionary, mapa: MapaSim) -> Simulacion:
	var zonas := Zonas.restaurar(datos.get("zonas", {}), mapa)
	if zonas == null:
		return null
	var edificios: Array[Edificio] = []
	for guardado: Dictionary in datos.edificios:
		var edificio := Edificio.new()
		if not poner_campos(edificio, guardado) or not edificio.datos is DatosEdificio:
			return null
		edificios.append(edificio)
		# También los destruidos: así el suelo queda como estaba.
		mapa.edificar(edificio.zona)
		if edificio.vida <= 0.0:
			mapa.despejar(edificio.zona)
	# Las partidas anteriores a las casas destruibles no las traen: siguen enteras.
	var casas := Casa.de_mapa(mapa)
	var guardadas: Array = datos.get("casas", [])
	if not guardadas.is_empty() and guardadas.size() != casas.size():
		return null
	for i in guardadas.size():
		if guardadas[i].zona != casas[i].zona:
			return null
		poner_campos(casas[i], guardadas[i])
		if casas[i].vida <= 0.0:
			mapa.derrumbar(casas[i].zona)
	# Las partidas anteriores a los destrozos no traen nada roto.
	var puentes := Puente.de_mapa(mapa)
	var pasos: Array = datos.get("puentes", [])
	if not pasos.is_empty() and pasos.size() != puentes.size():
		return null
	for i in pasos.size():
		if pasos[i].zona != puentes[i].zona:
			return null
		poner_campos(puentes[i], pasos[i])
		if puentes[i].caido:
			for celda in puentes[i].celdas:
				mapa.cambiar(celda, MapaSim.Celda.VADO)
	var destrozos := Destrozos.new()
	if datos.has("destrozos"):
		destrozos.rotas.assign(datos.destrozos.rotas)
		destrozos.golpes.assign(datos.destrozos.golpes)
		destrozos.restaurar(mapa)
	var sim := Simulacion.new(mapa)
	sim.zonas = zonas
	for puente in puentes:
		if puente.caido:
			sim.rutas.pesar(puente.zona)
	sim.puentes = puentes
	sim.destrozos = destrozos
	sim.casas = casas
	sim.edificios = edificios
	for guardada: Dictionary in datos.unidades:
		var unidad := Unidad.new()
		if not poner_campos(unidad, guardada) or not unidad.datos is DatosUnidad:
			return null
		sim.unidades.append(unidad)
		sim._por_id[unidad.id] = unidad
	# Las partidas anteriores a los médicos no traen heridos.
	for guardado: Dictionary in datos.get("heridos", []):
		var caido := Unidad.new()
		if not poner_campos(caido, guardado) or not caido.datos is DatosUnidad:
			return null
		sim.heridos.append(caido)
	for guardado: Dictionary in datos.get("a_bordo", []):
		var pasajero := Unidad.new()
		if not poner_campos(pasajero, guardado) or not pasajero.datos is DatosUnidad:
			return null
		sim.a_bordo.append(pasajero)
	for guardado: Dictionary in datos.get("rendidos", []):
		var rendido := Unidad.new()
		if not poner_campos(rendido, guardado) or not rendido.datos is DatosUnidad:
			return null
		sim.rendidos.append(rendido)
	for guardado: Dictionary in datos.get("drones", []):
		var dron := Dron.new()
		if not poner_campos(dron, guardado) or not dron.datos is DatosDron:
			return null
		sim.drones.append(dron)
	for guardada: Dictionary in datos.get("naves", []):
		var nave := Aeronave.new()
		if not poner_campos(nave, guardada) or not nave.datos is DatosAereo:
			return null
		sim.aviacion.naves.append(nave)
	sim.aviacion.fuegos.assign(datos.get("fuegos", []))
	sim.aviacion.saltos.assign(datos.get("saltos", []))
	sim.aviacion.listo_en.assign(datos.get("aire_listo_en", [[], []]))
	for listos in sim.aviacion.listo_en:
		# Las partidas viejas no traen lo que se agregó después.
		while listos.size() < Aviacion.CATALOGO.size():
			listos.append(0)
	for guardada: Dictionary in datos.get("defensas", []):
		var defensa := Defensa.new()
		if not poner_campos(defensa, guardada) or not defensa.datos is DatosDefensa:
			return null
		sim.defensas.append(defensa)
	sim.tick = datos.tick
	sim.humos.assign(datos.get("humos", []))
	Granadas.tapar(sim)
	sim.ingenieria.restaurar(sim)
	for guardada: Dictionary in datos.get("patrullas", []):
		var patrulla := Patrulla.new()
		poner_campos(patrulla, guardada)
		sim.patrullas.append(patrulla)
	for guardado: Dictionary in datos.puntos:
		var punto := PuntoSuministro.new()
		poner_campos(punto, guardado)
		sim.economia.puntos.append(punto)
	sim.economia.suministros.assign(datos.suministros)
	sim.economia.iniciales.assign(datos.get("iniciales", sim.economia.iniciales))
	# Las anteriores a los camiones de la retaguardia siguen sin ellos.
	sim.economia.convoyes.activos = datos.get("convoyes", false)
	if datos.has("informe"):
		poner_campos(sim.informe, datos.informe)
		sim.economia.cuentas.assign(datos.cuentas)
	else:
		sim.informe.empezar_a_media(sim)
		for bando in 2:
			sim.economia.cuentas[bando]["antes"] = sim.economia.suministros[bando] - sim.economia.iniciales[bando]
	# Las anteriores a este modo se ganan destruyendo el Puesto.
	poner_campos(sim.conquista, datos.get("conquista", {}))
	for guardada: Dictionary in datos.ordenes:
		sim.ordenar(Orden.desde_diccionario(guardada))
	if not datos.has("pelotones"):
		sim.pelotones.empezar_a_media(sim)
	elif not sim.pelotones.restaurar(datos.pelotones):
		return null
	sim.pelotones.restaurar_turnos(sim, datos.get("turnos", {}))
	if not sim.mando.restaurar(datos.get("mando", {})):
		return null
	sim._siguiente_id = datos.siguiente_id
	sim.bajas = datos.bajas
	sim.salvados = datos.get("salvados", sim.salvados)
	sim.presos = datos.get("presos", sim.presos)
	sim.desenlace = datos.desenlace
	sim.combate._en_vuelo.assign(datos.en_vuelo)
	sim.combate._azar.seed = datos.azar[0]
	sim.combate._azar.state = datos.azar[1]
	# Las partidas anteriores a los rangos traen soldados sin nombre.
	for unidad: Unidad in sim.unidades + sim.heridos:
		if unidad.nombre.is_empty():
			Escalafon.bautizar(sim, unidad)
	return sim


## Una ciudad se guarda por su ruta. Un mapa generado, entero: así la partida sigue
## abriendo aunque después cambie el generador.
static func guardar_mapa(datos: DatosMapa) -> Variant:
	return datos.resource_path if datos.resource_path else bytes_to_var(var_to_bytes(campos(datos)))


## Devuelve null si no es un mapa que este juego pueda abrir.
static func restaurar_mapa(guardado: Variant) -> DatosMapa:
	if guardado is String:
		return load(guardado) as DatosMapa if guardado.begins_with(CARPETA_DATOS) and ResourceLoader.exists(guardado) else null
	if not guardado is Dictionary:
		return null
	var datos := DatosMapa.new()
	poner_campos(datos, guardado)
	return datos if MapaSim.problemas_de(datos).is_empty() else null


## Un dato del juego por su ruta, o null si no existe o está fuera de su carpeta.
static func recurso(ruta: Variant) -> Resource:
	return load(ruta) if ruta is String and ruta.begins_with(CARPETA_DATOS) and ResourceLoader.exists(ruta) else null


## Las variables de un objeto, por nombre.
static func campos(objeto: Object) -> Dictionary:
	var copia := {}
	for propiedad in objeto.get_property_list():
		if propiedad.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			copia[String(propiedad.name)] = _a_simple(objeto.get(propiedad.name))
	return copia


## Lo que el archivo no traiga conserva su valor inicial. Devuelve si todo existe.
static func poner_campos(objeto: Object, guardados: Dictionary) -> bool:
	for nombre: String in guardados:
		var valor: Variant = guardados[nombre]
		match nombre:
			"datos":
				if not String(valor).begins_with(CARPETA_DATOS) or not ResourceLoader.exists(valor):
					return false
				objeto.set(nombre, load(valor))
			"vehiculo":
				# Solo lo traen los restos: el de una defensa va vacío.
				objeto.set(nombre, recurso(valor) as DatosUnidad)
			"clima":
				objeto.set(nombre, recurso(valor) as DatosClima)
			"tarea":
				objeto.set(nombre, _tarea(valor) if valor else null)
			"pendientes":
				(objeto as Unidad).pendientes.assign(valor.map(_tarea))
			_:
				var actual: Variant = objeto.get(nombre)
				if actual is Array or actual is Dictionary:
					actual.assign(valor)
				else:
					objeto.set(nombre, valor)
	return true


static func _a_simple(valor: Variant) -> Variant:
	if valor is Resource:
		return valor.resource_path
	if valor is RandomNumberGenerator:
		return [valor.seed, valor.state]
	if valor is Object:
		return campos(valor)
	if valor is Array:
		return valor.map(_a_simple)
	return valor


static func _tarea(guardada: Dictionary) -> Tarea:
	var tarea := Tarea.new(guardada.tipo, guardada.destino)
	poner_campos(tarea, guardada)
	return tarea
