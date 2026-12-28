class_name Radio
## Con qué palabras se dice lo que pasa en la radio: quién llama, dónde está, qué le pasa y qué
## le contestaron. Solo lee. Lo usan el panel, las señales del mapa y los globos.

const RUMBOS: Array[String] = ["este", "sureste", "sur", "suroeste", "oeste", "noroeste", "norte", "noreste"]
## Más cerca que esto, se dice el nombre del lugar y ya.
const EN_EL_LUGAR := 24.0
const RAMAS: Array[String] = ["Infantería", "Blindados", "Aire"]
const QUE_DIRIGE: Array[String] = ["a la infantería", "a los blindados", "el apoyo aéreo"]
## De qué edificio se dirige cada rama, para decir qué falta.
const SEDES: Array[String] = ["un Cuartel", "un Taller", "el Puesto de Mando"]

const COLOR_URGE := Color(0.79, 0.25, 0.18)
const COLOR_VA := Color(0.45, 0.6, 0.42)
const COLOR_NO := Color(0.42, 0.41, 0.38)

## Uno por Peticion.Tipo.
const ICONOS: Array[Texture2D] = [
	preload("res://arte/iconos/radio_refuerzo.svg"), preload("res://arte/iconos/radio_blindado.svg"),
	preload("res://arte/iconos/radio_fuego.svg"), preload("res://arte/iconos/radio_medico.svg"),
	preload("res://arte/iconos/radio_aereo.svg"), preload("res://arte/iconos/radio_averia.svg"),
	preload("res://arte/iconos/radio_defender.svg"),
]

## Lo que contesta el comandante: qué manda o por qué no puede. Ver EstadoMayor.
const MOTIVOS: Dictionary[StringName, String] = {
	&"voy": "Van para allá", &"vehiculos": "Van los blindados", &"medico": "Va un médico", &"antiaereo": "Va el antiaéreo",
	&"bombardear": "Va fuego, péguense al suelo", &"avion": "Va el avión, no se muevan", &"helicoptero": "Va el helicóptero",
	&"paracaidistas": "Van paracaidistas", &"taller": "Que regrese al taller", &"retirada": "Sálganse de ahí",
	&"reclutar": "Estoy juntando gente",
	&"perdido": "No voy a mandar a nadie a morir ahí", &"lejos": "Lo que tengo no llega a tiempo", &"sin_reserva": "No me queda nadie",
	&"sin_cohetes": "No tengo con qué parar un blindado", &"medico_lejos": "El médico no llega a tiempo", &"sin_medico": "No tengo médicos",
	&"sin_taller": "No hay taller a donde mandarlo", &"sin_antiaereo": "No tengo antiaéreos",
	&"cohetes": "Ahí hay cohetes, no meto un blindado", &"sin_blanco": "Desde el aire no se ve a qué pegarle",
	&"sin_taller_aire": "Sin taller no hay aviones", &"en_espera": "Todavía no regresa ninguno", &"sin_dinero": "No alcanza para mandar uno",
	&"no_autorizado": "No lo autorizaste", &"tarde": "Nadie llegó",
}
## Lo que pregunta cuando necesita permiso.
const PREGUNTAS: Dictionary[StringName, String] = {
	&"mandar": "¿Les mando a la reserva?", &"medico": "¿Mando a un médico de la reserva?", &"antiaereo": "¿Mando el antiaéreo?",
	&"mover": "No hay reserva. ¿Saco a otros de su puesto?",
	&"retirada": "No la libran. ¿Que se replieguen?", &"reclutar": "No tengo a quién mandar. ¿Recluto?",
	&"bombardear": "¿Les tiro con los morteros?", &"taller": "¿Lo regreso al taller?",
	&"avion": "¿Mando el avión? Cuesta %d", &"helicoptero": "¿Mando el helicóptero? Cuesta %d",
	&"paracaidistas": "¿Suelto paracaidistas? Cuesta %d",
}
const VUELOS: Dictionary[StringName, int] = {&"avion": Aviacion.AVION, &"helicoptero": Aviacion.HELICOPTERO,
	&"paracaidistas": Aviacion.PARACAIDISTAS}

## Los lugares del mapa que tienen nombre: ver Zonas.de_mapa(). Los pone la partida al empezar.
static var lugares: Dictionary[String, Vector2] = {}
## El ejército propio: de ahí salen los nombres de sus pelotones.
static var faccion: DatosFaccion


## Cómo se llama ese pelotón, o "" si nunca salió.
static func peloton(sim: Simulacion, escuadra: int) -> String:
	return faccion.indicativo(sim.pelotones.turnos[escuadra]) if faccion and sim.pelotones.turnos.has(escuadra) else ""


## "norte", "sureste"... En el mapa, el norte queda hacia -Y.
static func rumbo(hacia: Vector2) -> String:
	return RUMBOS[posmod(roundi(hacia.angle() / (TAU / 8.0)), 8)]


static func donde(lugar: Vector2) -> String:
	var cerca := ""
	for nombre in lugares:
		if cerca.is_empty() or lugares[nombre].distance_squared_to(lugar) < lugares[cerca].distance_squared_to(lugar):
			cerca = nombre
	if cerca.is_empty() or lugares[cerca].distance_to(lugar) <= EN_EL_LUGAR:
		return cerca
	return "%s, al %s" % [cerca, rumbo(lugar - lugares[cerca])]


static func quien(sim: Simulacion, cual: Peticion) -> String:
	if cual.tipo == Peticion.Tipo.DEFENDER:
		var edificio := sim.edificio(cual.quien) if cual.quien < 0 else null
		return edificio.datos.nombre if edificio else "Bandera"
	var suyo := peloton(sim, cual.escuadra)
	if suyo:
		return suyo
	var llama := sim.unidad(cual.quien)
	if llama == null:
		llama = sim.herido(cual.quien)
	return llama.datos.nombre if llama else "Sin respuesta"


## Lo que le pasa, en sus palabras.
static func que(sim: Simulacion, cual: Peticion) -> String:
	match cual.tipo:
		Peticion.Tipo.REFUERZO:
			var cuantos := enfrente(sim, cual)
			return "Nos superan. Son unos %d." % cuantos if cuantos > 1 else "Quedamos muy pocos."
		Peticion.Tipo.BLINDADO:
			return "Blindado encima y no hay con qué pararlo."
		Peticion.Tipo.FUEGO:
			return "Nos tienen clavados. No podemos ni asomarnos."
		Peticion.Tipo.MEDICO:
			var caido := sim.herido(cual.quien)
			return "Un herido se desangra. Le quedan %d s." % maxi(ceili((caido.muere_en - sim.tick) / float(Simulacion.TICKS_POR_SEGUNDO)), 0) \
				if caido else "Un herido se desangra."
		Peticion.Tipo.AEREO:
			return "Helicóptero encima. Nos está matando."
		Peticion.Tipo.AVERIA:
			return "Echa humo. Otro golpe y se quema con todos."
		Peticion.Tipo.DEFENDER:
			return "Le están tirando y ahí no hay nadie." if cual.quien else "La están tomando y ahí no hay nadie."
	return ""


## Los enemigos que se ven ahí. Con muchos se cuenta por encima.
static func enfrente(sim: Simulacion, cual: Peticion) -> int:
	var cuantos := sim.unidades.filter(func(u: Unidad) -> bool:
		return u.bando != cual.bando and sim.es_visible(u) and u.posicion.distance_to(cual.lugar) <= Mando.RADIO_ENEMIGO).size()
	return cuantos if cuantos < 6 else roundi(cuantos / 5.0) * 5


## Qué le contestaron: {texto, color}.
static func respuesta(sim: Simulacion, cual: Peticion) -> Dictionary:
	match cual.estado:
		Peticion.Estado.PROPUESTA:
			var pregunta: String = PREGUNTAS.get(cual.motivo, "¿Les mando a la reserva?")
			return {texto = pregunta % Aviacion.CATALOGO[VUELOS[cual.motivo]].costo if VUELOS.has(cual.motivo) else pregunta, color = Estilo.AMARILLO}
		Peticion.Estado.EN_CAMINO:
			return {texto = MOTIVOS.get(cual.motivo, "Van para allá") + _cuanto_tardan(sim, cual), color = COLOR_VA}
		Peticion.Estado.CUMPLIDA:
			return {texto = "Salieron de ahí." if cual.motivo == &"retirada" else "Lo salvaron." if cual.tipo == Peticion.Tipo.MEDICO
				else "Ya está reparado." if cual.tipo == Peticion.Tipo.AVERIA else "Aguantaron.", color = COLOR_VA}
		Peticion.Estado.NEGADA:
			return {texto = MOTIVOS.get(cual.motivo, "No me queda nadie") + ".", color = COLOR_NO}
		Peticion.Estado.OLVIDADA:
			return {texto = "Ya no contestan." if sim.unidad(cual.quien) == null and cual.quien > 0 else "Ya pasó.", color = COLOR_NO}
	if cual.motivo == &"reclutar":
		return {texto = MOTIVOS[&"reclutar"] + ".", color = Estilo.AMARILLO}
	for rama in 3:
		if sim.mando.oficial(cual.bando, rama) and cual.tipo in EstadoMayor.ATIENDE[rama]:
			return {texto = "Enterado. Deme un momento.", color = COLOR_URGE}
	return {texto = "Nadie contesta: falta %s." % quien_falta(cual), color = COLOR_URGE}


## Qué comandante haría falta para que alguien atendiera esto.
static func quien_falta(cual: Peticion) -> String:
	for rama in 3:
		if cual.tipo in EstadoMayor.ATIENDE[rama]:
			return ["un comandante de infantería", "un comandante de blindados", "un comandante del aire"][rama]
	return "un comandante"


## ", llegan en 20 s.". Solo el punto si no va nadie por tierra.
static func _cuanto_tardan(sim: Simulacion, cual: Peticion) -> String:
	if cual.motivo in [&"bombardear", &"avion", &"helicoptero", &"paracaidistas", &"taller", &"retirada"]:
		return "."
	var tarda := INF
	for unidad in sim.mando.enviados(sim, cual):
		tarda = minf(tarda, unidad.posicion.distance_to(cual.lugar) * EstadoMayor.RODEO / unidad.datos.velocidad)
	if tarda == INF:
		return "."
	return ", llega%s en %d s." % ["" if cual.motivo in [&"medico", &"antiaereo"] else "n", ceili(tarda / 5.0) * 5] if tarda > 5.0 \
		else ", ya está ahí." if cual.motivo in [&"medico", &"antiaereo"] else ", ya están ahí."


## El apellido, para donde no cabe todo: "Saldaña", "Luna".
static func apellido(datos: DatosOficial) -> String:
	return datos.nombre.get_slice(" ", datos.nombre.get_slice_count(" ") - 1)
