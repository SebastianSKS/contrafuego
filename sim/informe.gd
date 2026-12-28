class_name Informe
extends RefCounted
## Lo que pasó en la partida, para contarlo al final (DISENO.md, "Informe final").
##
## Solo anota: nada de la partida depende de esto. El dinero lo lleva Economia.cuentas.
## Las cuentas cuadran siempre: los que llegaron, menos los perdidos, son los que quedan.

const TICKS_ENTRE_MUESTRAS := 10 * Simulacion.TICKS_POR_SEGUNDO
const DESTACADOS := 3
## Muestras que abarca la peor racha: un minuto.
const RACHA := 6
## Nombres de caídos que se guardan de cada bando.
const LISTA_MAXIMA := 400
enum { LLEGARON, PERDIDOS, DERRIBOS }

## Desde qué tick cuenta. Solo es mayor que 0 si la partida guardada no traía informe.
var desde := 0
## Por bando y tipo de unidad: [llegaron, perdidos, enemigos que derribaron].
var tropas: Array[Dictionary] = [{}, {}]
## Unidades de cada bando que quedaron fuera de combate, aunque un médico las levantara.
## No cuenta a quien iba dentro de un transporte destruido.
var derribadas: PackedInt32Array = [0, 0]
var levantados: PackedInt32Array = [0, 0]
var derrumbados: PackedInt32Array = [0, 0]
var capturas: PackedInt32Array = [0, 0]
## [tick, en el campo del bando 0, del 1, perdidos del 0, del 1].
var muestras: Array[Array] = []
## Primera baja de cada bando y edificios perdidos: {tick, bando, edificio}.
var momentos: Array[Dictionary] = []
## Los mejores de cada bando que ya no están: {quien, experiencia, derribados, fin}.
var ausentes: Array[Array] = [[], []]
## Los que no volvieron, por bando y en orden: {quien, oficio, tick, como}. "como" es "sangre",
## "estallido", "a bordo" o "preso".
var caidos: Array[Array] = [[], []]


func llego(unidad: Unidad) -> void:
	_de(unidad)[LLEGARON] += 1


## Murió, o lo entregaron preso en la base enemiga.
func perdio(sim: Simulacion, unidad: Unidad, preso := false) -> void:
	if total(unidad.bando, PERDIDOS) == 0:
		momentos.append({tick = sim.tick, bando = unidad.bando, edificio = ""})
	_de(unidad)[PERDIDOS] += 1
	if not unidad.datos.es_vehiculo and caidos[unidad.bando].size() < LISTA_MAXIMA:
		caidos[unidad.bando].append({quien = Escalafon.tratamiento(unidad), oficio = unidad.datos.nombre, tick = sim.tick,
			como = "preso" if preso else "a bordo" if unidad.transporte else "sangre" if unidad.muere_en >= 0 else "estallido"})
	if unidad.experiencia > 0.0:
		ausentes[unidad.bando].append(_ficha(unidad, "preso" if preso else "murió"))
		_recortar(ausentes[unidad.bando])


func derribo(autor: Unidad) -> void:
	_de(autor)[DERRIBOS] += 1


func total(bando: int, que: int) -> int:
	var suma := 0
	for cuenta: Array in tropas[bando].values():
		suma += cuenta[que]
	return suma


## Los que siguen en la partida: en pie, heridos, a bordo o rendidos sin entregar.
func en_el_campo(bando: int) -> int:
	return total(bando, LLEGARON) - total(bando, PERDIDOS)


## Los que derribó quien ya había caído, por ejemplo con una mina o un proyectil en vuelo.
func derribos_sin_autor(bando: int) -> int:
	return derribadas[1 - bando] - total(bando, DERRIBOS)


## Se llama al terminar cada tick.
func avanzar(sim: Simulacion) -> void:
	for evento in sim.eventos:
		match evento.tipo:
			Simulacion.Evento.CAPTURA:
				if evento.bando != PuntoSuministro.NADIE:
					capturas[evento.bando] += 1
			Simulacion.Evento.OBRA_TERMINADA:
				levantados[sim.edificios[-evento.id - 1].bando] += 1
			Simulacion.Evento.DERRUMBE when not evento.has("desmontado"):
				var caido := sim.edificios[-evento.id - 1]
				derrumbados[caido.bando] += 1
				momentos.append({tick = sim.tick, bando = caido.bando, edificio = caido.datos.nombre})
	if sim.tick % TICKS_ENTRE_MUESTRAS == 0 or sim.desenlace.get("tick", -1) == sim.tick:
		muestras.append([sim.tick, en_el_campo(0), en_el_campo(1), total(0, PERDIDOS), total(1, PERDIDOS)])


## Los de más experiencia, sigan o no en la partida: {quien, experiencia, derribados, fin}.
func destacados(sim: Simulacion, bando: int) -> Array:
	var todos := ausentes[bando].duplicate()
	for unidad: Unidad in sim.unidades + sim.heridos + sim.a_bordo + sim.rendidos:
		if unidad.bando == bando and unidad.experiencia > 0.0:
			todos.append(_ficha(unidad, ""))
	_recortar(todos)
	return todos


## El minuto en que ese bando perdió más: {desde, hasta, perdidos}, en ticks. Vacío si no perdió.
func peor_racha(bando: int) -> Dictionary:
	var peor := {}
	for i in muestras.size():
		var antes: Array = muestras[maxi(i - RACHA, 0)]
		var perdidos: int = muestras[i][3 + bando] - antes[3 + bando]
		if perdidos > peor.get("perdidos", 0):
			peor = {desde = antes[0], hasta = muestras[i][0], perdidos = perdidos}
	return peor


## La partida guardada es de antes del informe: se cuenta desde aquí.
func empezar_a_media(sim: Simulacion) -> void:
	desde = sim.tick
	for unidad: Unidad in sim.unidades + sim.heridos + sim.a_bordo + sim.rendidos:
		llego(unidad)


func estado() -> Array:
	# En orden fijo: el de un diccionario puede cambiar al guardarlo.
	var cuentas: Array = []
	for bando in 2:
		var tipos := tropas[bando].keys()
		tipos.sort()
		for tipo: String in tipos:
			cuentas.append([bando, tipo, tropas[bando][tipo]])
	return [cuentas, derribadas, levantados, derrumbados, capturas, muestras.size(), momentos.size(), caidos[0].size(), caidos[1].size()]


func _de(unidad: Unidad) -> Array:
	return tropas[unidad.bando].get_or_add(unidad.datos.nombre, [0, 0, 0])


static func _ficha(unidad: Unidad, fin: String) -> Dictionary:
	return {quien = Escalafon.tratamiento(unidad), experiencia = unidad.experiencia,
		derribados = unidad.derribados, fin = fin}


static func _recortar(fichas: Array) -> void:
	fichas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.quien < b.quien if a.experiencia == b.experiencia else a.experiencia > b.experiencia)
	if fichas.size() > DESTACADOS:
		fichas.resize(DESTACADOS)
