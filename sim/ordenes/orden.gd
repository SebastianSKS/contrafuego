class_name Orden
extends RefCounted
## Única forma de cambiar la simulación, para el jugador y para la computadora.
## Se puede convertir a texto: sirve para repetir partidas y, más adelante, para red.

enum Tipo {
	## Ir al punto. Dispara en marcha si su arma lo permite, pero no se detiene.
	MOVER,
	ALTO,
	## Ir al punto y detenerse a combatir a quien aparezca en el camino.
	AVANZAR,
	## Perseguir a una unidad enemiga hasta eliminarla o perderla de vista,
	## o ir por un edificio o una casa hasta que caiga. A una casa solo van
	## quienes pueden dañarla.
	ATACAR,
	## Alto, y además no moverse ni para cubrirse.
	MANTENER,
	## Levantar un edificio. "objetivo" es su lugar en Simulacion.construibles
	## y "destino" su primera celda.
	CONSTRUIR,
	## Pagar un soldado y ponerlo en la cola del edificio "objetivo".
	## "destino.x" es su lugar en DatosEdificio.recluta.
	RECLUTAR,
	## Quitar al último de la cola y devolver lo que costó.
	CANCELAR_RECLUTA,
	## A dónde irán los soldados que salgan del edificio "objetivo".
	REUNIR,
	## Ir por el herido "objetivo" y levantarlo. Solo la cumplen los médicos.
	ATENDER,
	## Mandar un dron a "destino" o, si "objetivo" no es 0, contra ese enemigo. Va
	## uno solo, el más próximo, y su operador sigue con lo que hacía.
	DRON,
	## Levantar una defensa con el centro en "destino". "objetivo" es el doble de su
	## lugar en DatosUnidad.defensas, más 1 si va a lo largo de Y. Solo ingenieros.
	FORTIFICAR,
	## Quitar la defensa "objetivo", propia o del rival. Solo ingenieros.
	RETIRAR,
	## Tirar una salva al punto "destino", aunque nadie vea qué hay ahí. Solo la
	## cumplen morteros, obuses y cohetes; si no alcanzan, se acercan.
	BOMBARDEAR,
	## Meterse a la casa "objetivo" y tirar desde sus ventanas. Si hay rivales dentro,
	## primero los combaten desde la puerta. Quien no cabe se queda junto a ella.
	ENTRAR,
	## Reparar el puente "objetivo", caído o dañado. Solo ingenieros.
	REPARAR,
	## Subir al vehículo propio "objetivo". Quien no cabe se queda junto a él.
	SUBIR,
	## Los vehículos se detienen y bajan a todos los que llevan.
	BAJAR,
	## Un soldado lleva al herido "objetivo" con el médico o al hospital más cercano.
	ARRASTRAR,
	## Registrar casa por casa la zona con centro en "destino" y "objetivo" metros de
	## radio, una y otra vez, hasta recibir otra orden.
	PATRULLAR,
	## Uno de ellos lanza en "destino" una granada ("objetivo" 0) o una de humo (1).
	LANZAR,
	## Con "objetivo" 1 dejan de disparar; con 0 vuelven a hacerlo. No interrumpe nada.
	## Avanzar, atacar, patrullar, bombardear y suprimir también lo levantan.
	ALTO_EL_FUEGO,
	## Quedar viendo hacia "destino", que es una dirección, al llegar o desde ahora.
	ORIENTAR,
	## Llenar de costales la casa "objetivo", vacía o con gente. Solo ingenieros.
	FORTIFICAR_CASA,
	## Los que están en una casa suben a su azotea ("objetivo" 1) o bajan (0).
	AZOTEA,
	## Pedir un apoyo aéreo en "destino". "objetivo" es mil veces su lugar en
	## Aviacion.CATALOGO más los grados, de 0 a 359, del rumbo con el que llega.
	AEREO,
	## Abrir la zona "objetivo" y empezar a atacarla. Solo en el modo por zonas.
	DESBLOQUEAR,
	## Que empiecen ya el contador y las oleadas. Solo en el modo por zonas.
	EMPEZAR_OLEADAS,
	## Cada quien cava un pozo de tirador donde está y se queda en él. Solo a pie.
	ATRINCHERARSE,
	## Desde ahora son una sola escuadra, aparte de las que tenían. Uno solo queda suelto.
	HACER_ESCUADRA,
	## Comprarle al edificio "objetivo" la mejora de su lista que diga "destino.x". Si es la
	## que ya prepara, la cancela y devuelve lo que costó.
	MEJORAR,
	## Quitar el edificio propio "objetivo" y recuperar parte de lo que costó.
	DESMONTAR,
	## Formarse a lo largo de una línea con el centro en "destino", todos viendo al mismo lado.
	## "objetivo" trae su largo, su rumbo y si van peleando: ver formar().
	FORMAR,
	## Que el edificio "objetivo" pida "destino.x" otra vez cada que se quede sin nada que
	## preparar. Con -1 deja de hacerlo.
	REPETIR,
	## Barrer a tiros el área alrededor de "destino", se vea o no a alguien, para que nadie ahí
	## pueda asomarse. Solo la cumplen ametralladoras; si no la alcanzan, se acercan.
	SUPRIMIR,
	## Volver corriendo, sin tirar, al hospital, taller o base que más les convenga.
	REPLEGAR,
	## Poner al frente de la rama que se dirige desde el edificio "objetivo" al candidato
	## "destino.x": ver Mando.
	DESIGNAR,
	## Quitar al comandante de la rama "objetivo".
	RELEVAR,
	## Desde ahora el de la rama "objetivo" decide por su cuenta hasta "destino.x": ver Oficial.Permiso.
	PERMISO,
	## Contestar a lo que propone un comandante para la petición "objetivo": sí (1) o no (0) en "destino.x".
	CONTESTAR,
	## Ponerlos a las órdenes de los comandantes ("objetivo" 1) o quitárselos (0).
	RESERVA,
	## Avisar a los comandantes de dónde viene una ofensiva. Con INF, que ya pasó.
	ALERTA,
}

## Ver construir().
const POR_GIRO := 100

var tipo: Tipo
var bando: int
var unidades: PackedInt32Array
var destino: Vector2
var objetivo: int
## Si es verdadero, se cumple después de lo que la unidad ya tenía pendiente.
var encadenar: bool
## La da un comandante y no el jugador: solo la cumple quien está a su cargo. Ver Mando.
var mando := false


static func mover(de_bando: int, ids: PackedInt32Array, a: Vector2, encadenada := false) -> Orden:
	return _crear(Tipo.MOVER, de_bando, ids, a, 0, encadenada)


static func aereo(de_bando: int, cual: int, a: Vector2, rumbo := 0.0) -> Orden:
	return _crear(Tipo.AEREO, de_bando, [], a, cual * 1000 + posmod(roundi(rad_to_deg(rumbo)), 360), false)


static func desbloquear(de_bando: int, zona: int) -> Orden:
	return _crear(Tipo.DESBLOQUEAR, de_bando, [], Vector2.ZERO, zona, false)


static func empezar_oleadas(de_bando: int) -> Orden:
	return _crear(Tipo.EMPEZAR_OLEADAS, de_bando, [], Vector2.ZERO, 0, false)


static func avanzar(de_bando: int, ids: PackedInt32Array, a: Vector2, encadenada := false) -> Orden:
	return _crear(Tipo.AVANZAR, de_bando, ids, a, 0, encadenada)


## La línea va de un punto al otro: ver Linea. "peleando" es como avanzar.
static func formar(de_bando: int, ids: PackedInt32Array, desde: Vector2, hasta: Vector2, peleando := false,
		encadenada := false) -> Orden:
	var trazo := hasta - desde
	var decimas := posmod(roundi(rad_to_deg(trazo.angle()) * 10.0), 3600)
	return _crear(Tipo.FORMAR, de_bando, ids, (desde + hasta) / 2.0,
		(roundi(trazo.length() * 10.0) * 3600 + decimas) * 2 + int(peleando), encadenada)


## De una orden de formarse, los dos extremos de su línea.
func trazo() -> PackedVector2Array:
	var medio := Vector2.from_angle(deg_to_rad(objetivo / 2 % 3600 / 10.0)) * (objetivo / 7200 / 20.0)
	return [destino - medio, destino + medio]


static func atacar(de_bando: int, ids: PackedInt32Array, a_quien: int, encadenada := false) -> Orden:
	return _crear(Tipo.ATACAR, de_bando, ids, Vector2.ZERO, a_quien, encadenada)


static func atender(de_bando: int, ids: PackedInt32Array, a_quien: int, encadenada := false) -> Orden:
	return _crear(Tipo.ATENDER, de_bando, ids, Vector2.ZERO, a_quien, encadenada)


static func dron(de_bando: int, ids: PackedInt32Array, a: Vector2, contra := 0) -> Orden:
	return _crear(Tipo.DRON, de_bando, ids, a, contra, false)


static func fortificar(de_bando: int, ids: PackedInt32Array, cual: int, vertical: bool, centro: Vector2,
		encadenada := false) -> Orden:
	return _crear(Tipo.FORTIFICAR, de_bando, ids, centro, cual * 2 + int(vertical), encadenada)


static func retirar(de_bando: int, ids: PackedInt32Array, defensa: int, encadenada := false) -> Orden:
	return _crear(Tipo.RETIRAR, de_bando, ids, Vector2.ZERO, defensa, encadenada)


static func bombardear(de_bando: int, ids: PackedInt32Array, a: Vector2, encadenada := false) -> Orden:
	return _crear(Tipo.BOMBARDEAR, de_bando, ids, a, 0, encadenada)


static func suprimir(de_bando: int, ids: PackedInt32Array, a: Vector2, encadenada := false) -> Orden:
	return _crear(Tipo.SUPRIMIR, de_bando, ids, a, 0, encadenada)


static func entrar(de_bando: int, ids: PackedInt32Array, casa: int, encadenada := false) -> Orden:
	return _crear(Tipo.ENTRAR, de_bando, ids, Vector2.ZERO, casa, encadenada)


static func reparar(de_bando: int, ids: PackedInt32Array, puente: int, encadenada := false) -> Orden:
	return _crear(Tipo.REPARAR, de_bando, ids, Vector2.ZERO, puente, encadenada)


static func arrastrar(de_bando: int, ids: PackedInt32Array, herido: int, encadenada := false) -> Orden:
	return _crear(Tipo.ARRASTRAR, de_bando, ids, Vector2.ZERO, herido, encadenada)


static func patrullar(de_bando: int, ids: PackedInt32Array, centro: Vector2, radio: float, encadenada := false) -> Orden:
	return _crear(Tipo.PATRULLAR, de_bando, ids, centro, roundi(radio), encadenada)


static func subir(de_bando: int, ids: PackedInt32Array, vehiculo: int, encadenada := false) -> Orden:
	return _crear(Tipo.SUBIR, de_bando, ids, Vector2.ZERO, vehiculo, encadenada)


static func bajar(de_bando: int, ids: PackedInt32Array, encadenada := false) -> Orden:
	return _crear(Tipo.BAJAR, de_bando, ids, Vector2.ZERO, 0, encadenada)


static func lanzar(de_bando: int, ids: PackedInt32Array, cual: int, a: Vector2, encadenada := false) -> Orden:
	return _crear(Tipo.LANZAR, de_bando, ids, a, cual, encadenada)


static func alto_el_fuego(de_bando: int, ids: PackedInt32Array, si: bool) -> Orden:
	return _crear(Tipo.ALTO_EL_FUEGO, de_bando, ids, Vector2.ZERO, int(si), false)


static func orientar(de_bando: int, ids: PackedInt32Array, hacia: Vector2) -> Orden:
	return _crear(Tipo.ORIENTAR, de_bando, ids, hacia.normalized(), 0, false)


static func fortificar_casa(de_bando: int, ids: PackedInt32Array, casa: int, encadenada := false) -> Orden:
	return _crear(Tipo.FORTIFICAR_CASA, de_bando, ids, Vector2.ZERO, casa, encadenada)


static func azotea(de_bando: int, ids: PackedInt32Array, arriba: bool) -> Orden:
	return _crear(Tipo.AZOTEA, de_bando, ids, Vector2.ZERO, int(arriba), false)


static func atrincherarse(de_bando: int, ids: PackedInt32Array, encadenada := false) -> Orden:
	return _crear(Tipo.ATRINCHERARSE, de_bando, ids, Vector2.ZERO, 0, encadenada)


static func hacer_escuadra(de_bando: int, ids: PackedInt32Array) -> Orden:
	return _crear(Tipo.HACER_ESCUADRA, de_bando, ids, Vector2.ZERO, 0, false)


static func alto(de_bando: int, ids: PackedInt32Array) -> Orden:
	return _crear(Tipo.ALTO, de_bando, ids, Vector2.ZERO, 0, false)


static func mantener(de_bando: int, ids: PackedInt32Array) -> Orden:
	return _crear(Tipo.MANTENER, de_bando, ids, Vector2.ZERO, 0, false)


static func replegar(de_bando: int, ids: PackedInt32Array) -> Orden:
	return _crear(Tipo.REPLEGAR, de_bando, ids, Vector2.ZERO, 0, false)


static func designar(de_bando: int, edificio: int, candidato: int) -> Orden:
	return _crear(Tipo.DESIGNAR, de_bando, [], Vector2(candidato, 0), edificio, false)


static func relevar(de_bando: int, rama: int) -> Orden:
	return _crear(Tipo.RELEVAR, de_bando, [], Vector2.ZERO, rama, false)


static func permiso(de_bando: int, rama: int, hasta: int) -> Orden:
	return _crear(Tipo.PERMISO, de_bando, [], Vector2(hasta, 0), rama, false)


static func contestar(de_bando: int, peticion: int, si: bool) -> Orden:
	return _crear(Tipo.CONTESTAR, de_bando, [], Vector2(int(si), 0), peticion, false)


static func reserva(de_bando: int, ids: PackedInt32Array, si: bool) -> Orden:
	return _crear(Tipo.RESERVA, de_bando, ids, Vector2.ZERO, int(si), false)


static func alerta(de_bando: int, viene_de: Vector2) -> Orden:
	return _crear(Tipo.ALERTA, de_bando, [], viene_de, 0, false)


static func mejorar(de_bando: int, edificio: int, cual: int) -> Orden:
	return _crear(Tipo.MEJORAR, de_bando, [], Vector2(cual, 0), edificio, false)


static func desmontar(de_bando: int, edificio: int) -> Orden:
	return _crear(Tipo.DESMONTAR, de_bando, [], Vector2.ZERO, edificio, false)


## "giro" son cuartos de vuelta. "objetivo" lleva los dos: cien veces el giro más el lugar.
static func construir(de_bando: int, cual: int, esquina: Vector2i, giro := 0) -> Orden:
	return _crear(Tipo.CONSTRUIR, de_bando, [], Vector2(esquina), posmod(giro, 4) * POR_GIRO + cual, false)


static func reclutar(de_bando: int, edificio: int, cual: int) -> Orden:
	return _crear(Tipo.RECLUTAR, de_bando, [], Vector2(cual, 0), edificio, false)


static func repetir(de_bando: int, edificio: int, cual: int) -> Orden:
	return _crear(Tipo.REPETIR, de_bando, [], Vector2(cual, 0), edificio, false)


static func cancelar_recluta(de_bando: int, edificio: int) -> Orden:
	return _crear(Tipo.CANCELAR_RECLUTA, de_bando, [], Vector2.ZERO, edificio, false)


static func reunir(de_bando: int, edificio: int, en: Vector2) -> Orden:
	return _crear(Tipo.REUNIR, de_bando, [], en, edificio, false)


func a_diccionario() -> Dictionary:
	return {tipo = tipo, bando = bando, unidades = unidades, destino = destino,
		objetivo = objetivo, encadenar = encadenar, mando = mando}


static func desde_diccionario(datos: Dictionary) -> Orden:
	var orden := _crear(datos.tipo, datos.bando, datos.unidades, datos.destino,
		datos.objetivo, datos.encadenar)
	orden.mando = datos.get("mando", false)
	return orden


static func _crear(que: Tipo, de_bando: int, ids: PackedInt32Array, donde: Vector2,
		a_quien: int, encadenada: bool) -> Orden:
	var orden := new()
	orden.tipo = que
	orden.bando = de_bando
	orden.unidades = ids
	orden.destino = donde
	orden.objetivo = a_quien
	orden.encadenar = encadenada
	return orden
