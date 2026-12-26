class_name Escalafon
## Nombre, experiencia y rango de cada soldado (DISENO.md, "Nombre, rango y ascensos").

const NOMBRES := preload("res://datos/nombres.tres")
const RANGOS: PackedStringArray = ["Soldado", "Cabo", "Sargento segundo", "Sargento primero"]
## Experiencia desde la que se tiene cada rango.
const UMBRALES: PackedFloat32Array = [0.0, 15.0, 40.0, 80.0]

## Por quitarle toda la vida. Entre varios, a cada quien su parte.
const POR_SOLDADO := 10.0
const POR_VEHICULO := 30.0
const POR_EDIFICIO := 20.0
const POR_DRON := 8.0
const POR_CAPTURAR := 8.0
const POR_SALVAR := 10.0
const POR_DEFENSA := 2.0

## Lo que mejora con cada ascenso.
const PUNTERIA := 0.03
const PAUSA := 0.02
const TEMPLE := 0.1
const RAPIDEZ := 0.15


static func punteria(unidad: Unidad) -> float:
	return 1.0 + PUNTERIA * unidad.rango


static func pausa(unidad: Unidad) -> float:
	return 1.0 - PAUSA * unidad.rango


## Qué tan rápido se repone de la supresión.
static func temple(unidad: Unidad) -> float:
	return 1.0 + TEMPLE * unidad.rango


static func rapidez_al_atender(medico: Unidad) -> float:
	return 1.0 + RAPIDEZ * medico.rango


## "Cabo Lucía Robles". Los vehículos, solo su tipo.
static func tratamiento(unidad: Unidad) -> String:
	return unidad.datos.nombre if unidad.datos.es_vehiculo else "%s %s" % [RANGOS[unidad.rango], unidad.nombre]


## Le da un nombre que nadie más lleve. Sale de la semilla y del id, sin gastar
## el azar del combate: la misma partida da siempre los mismos nombres.
static func bautizar(sim: Simulacion, unidad: Unidad) -> void:
	if unidad.datos.es_vehiculo:
		return
	var usados: Dictionary[String, bool] = {}
	for otra: Unidad in sim.unidades + sim.heridos + sim.a_bordo + sim.rendidos:
		usados[otra.nombre] = true
	var total := NOMBRES.nombres.size() * NOMBRES.apellidos.size()
	var cual := hash([sim.combate.semilla(), unidad.id]) % total
	for i in total:
		unidad.nombre = "%s %s" % [NOMBRES.nombres[cual % NOMBRES.nombres.size()],
			NOMBRES.apellidos[cual / NOMBRES.nombres.size()]]
		if not usados.has(unidad.nombre):
			return
		cual = (cual + 1) % total


static func premiar(sim: Simulacion, unidad: Unidad, puntos: float) -> void:
	if unidad.datos.es_vehiculo:
		return
	unidad.experiencia += puntos
	var antes := unidad.rango
	while unidad.rango < UMBRALES.size() - 1 and unidad.experiencia >= UMBRALES[unidad.rango + 1]:
		unidad.rango += 1
	if unidad.rango > antes:
		unidad.ascendio_en = sim.tick
		sim.anotar({tipo = Simulacion.Evento.ASCENSO, id = unidad.id, bando = unidad.bando,
			quien = tratamiento(unidad)})


## Se llama antes de restar el daño: lo que sobra de un golpe no cuenta.
static func premiar_dano(sim: Simulacion, autor: Unidad, blanco: Unidad, dano: float) -> void:
	if blanco.vida <= 0.0:
		return
	if dano >= blanco.vida:
		autor.derribados += 1
		sim.informe.derribo(autor)
	premiar(sim, autor, minf(dano, blanco.vida) / blanco.datos.vida
		* (POR_VEHICULO if blanco.datos.es_vehiculo else POR_SOLDADO))


## Con null, por ejemplo una casa, no hace nada.
static func premiar_asedio(sim: Simulacion, autor: Unidad, edificio: Edificio, dano: float) -> void:
	if edificio and edificio.bando != autor.bando:
		premiar(sim, autor, minf(dano, edificio.vida) / edificio.datos.vida * POR_EDIFICIO)


## El soldado en pie con más experiencia, o null si nadie tiene.
static func mas_destacado(sim: Simulacion, bando: int) -> Unidad:
	var mejor: Unidad = null
	for unidad in sim.unidades:
		if unidad.bando == bando and unidad.experiencia > (mejor.experiencia if mejor else 0.0):
			mejor = unidad
	return mejor
