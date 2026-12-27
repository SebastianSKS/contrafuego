class_name Acarreo
extends RefCounted
## Los camiones: van a un punto propio, cargan, y descargan en el Puesto de Mando.
##
## Trabajan solos mientras nadie les ordene otra cosa. Un punto admite un camión.
## El punto sigue pagando igual: lo que trae el camión es aparte.
## Los que manda la retaguardia cargan en la orilla del mapa y descargan en su base: Convoyes.

## Desde estos metros al Puesto, cada metro de más paga por uno y medio: el viaje largo cuesta
## más tiempo y lo pueden emboscar.
const LEJOS := 60.0
const EXTRA_LEJOS := 0.5
const TICKS_AL_CARGAR := 8 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_AL_DESCARGAR := 4 * Simulacion.TICKS_POR_SEGUNDO
## Metros desde el centro del punto y desde el muro del Puesto donde ya trabaja.
const RADIO_CARGA := 4.0
const RADIO_DESCARGA := 5.0
## Sin punto al que ir, espera a menos de esto del Puesto.
const RADIO_ESPERA := 12.0
## Parte de la carga que se queda quien destruye el camión.
const BOTIN := 0.5


func avanzar(sim: Simulacion) -> void:
	for camion in sim.unidades:
		# Con una orden encima no hace nada por su cuenta.
		if es_camion(camion.datos) and camion.acarrea and camion.tarea == null:
			_trabajar(sim, camion)


static func es_camion(datos: DatosUnidad) -> bool:
	return datos.carga_por_metro > 0.0


## Lo que trae de ese punto: más cuanto más lejos quede.
static func carga_de(sim: Simulacion, camion: DatosUnidad, bando: int, punto: int) -> int:
	return por_metros(sim.economia.puntos[punto].lugar.distance_to(sim.nucleo(bando).centro()), camion)


static func por_metros(metros: float, camion: DatosUnidad) -> int:
	return roundi((metros + maxf(metros - LEJOS, 0.0) * EXTRA_LEJOS) * camion.carga_por_metro)


## Le mandaron ir ahí. Si es un punto propio, esa será su ruta; si es junto al
## Puesto, sigue trabajando y elige él. En cualquier otro lado se queda parado.
static func ordenar(sim: Simulacion, camion: Unidad, destino: Vector2) -> void:
	camion.faena = 0
	camion.punto = -1
	if camion.base:
		# Cumple y vuelve a lo suyo: que un clic en grupo no deje a la base sin nada.
		camion.acarrea = true
		return
	var casa := sim.nucleo(camion.bando)
	camion.acarrea = casa != null and _en_casa(casa, destino)
	for i in sim.economia.puntos.size():
		var punto := sim.economia.puntos[i]
		if punto.bando != camion.bando or not punto.contiene(destino):
			continue
		camion.acarrea = true
		camion.punto = i
		for otro in sim.unidades:
			if otro != camion and otro.bando == camion.bando and otro.punto == i:
				# El recién llegado toma su lugar y el otro se busca un punto.
				otro.punto = -1
				otro.faena = 0


static func detener(camion: Unidad) -> void:
	camion.acarrea = false
	camion.punto = -1
	camion.faena = 0


## Donde descarga: su base o, si no es de ninguna, el Puesto de Mando. O null.
static func casa_de(sim: Simulacion, camion: Unidad) -> Edificio:
	return sim.edificio(camion.base) if camion.base else sim.nucleo(camion.bando)


func _trabajar(sim: Simulacion, camion: Unidad) -> void:
	var casa := casa_de(sim, camion)
	if camion.base and (casa == null or casa.bando != camion.bando or not Convoyes.recibe(casa)):
		# Se quedó sin base: trabaja como los demás.
		camion.base = 0
		casa = sim.nucleo(camion.bando)
	if casa == null:
		return
	if camion.carga > 0:
		if not _en_casa(casa, camion.posicion):
			_ir(sim, camion, casa.fachada(camion.posicion))
		elif _faenar(sim, camion, TICKS_AL_DESCARGAR):
			var entra := sim.economia.producir(sim, camion.bando, "camiones", camion.carga)
			sim.anotar({tipo = Simulacion.Evento.ENTREGA, id = camion.id, bando = camion.bando,
				lugar = camion.posicion, cantidad = entra})
			camion.carga = 0
		return
	if camion.base:
		if camion.posicion.distance_to(casa.entrada) > RADIO_CARGA:
			_ir(sim, camion, casa.entrada)
		elif _faenar(sim, camion, TICKS_AL_CARGAR):
			camion.carga = Convoyes.carga_de(casa, camion.datos)
		return
	if camion.punto == -1 or sim.economia.puntos[camion.punto].bando != camion.bando \
			or not llega(sim, camion, sim.economia.puntos[camion.punto].lugar):
		var nuevo := _elegir_punto(sim, camion, casa)
		if nuevo != camion.punto:
			sim.movimiento.detener(camion)
		camion.punto = nuevo
		camion.faena = 0
	if camion.punto == -1:
		if casa.fachada(camion.posicion).distance_to(camion.posicion) > RADIO_ESPERA:
			_ir(sim, camion, casa.fachada(camion.posicion))
		return
	var lugar := sim.economia.puntos[camion.punto].lugar
	if camion.posicion.distance_to(lugar) > RADIO_CARGA:
		_ir(sim, camion, lugar)
	elif _faenar(sim, camion, TICKS_AL_CARGAR):
		camion.carga = carga_de(sim, camion.datos, camion.bando, camion.punto)


## Se queda quieto trabajando. Devuelve si acaba de terminar.
func _faenar(sim: Simulacion, camion: Unidad, cuanto: int) -> bool:
	if camion.se_mueve():
		sim.movimiento.detener(camion)
	camion.faena += 1
	if camion.faena < cuanto:
		return false
	camion.faena = 0
	return true


## El propio más cercano al Puesto que no atienda otro camión, o -1.
func _elegir_punto(sim: Simulacion, camion: Unidad, casa: Edificio) -> int:
	var mejor := -1
	var cerca := INF
	for i in sim.economia.puntos.size():
		var punto := sim.economia.puntos[i]
		var lejos := punto.lugar.distance_to(casa.centro())
		if punto.bando == camion.bando and lejos < cerca and llega(sim, camion, punto.lugar) and not sim.unidades.any(
				func(u: Unidad) -> bool: return u != camion and u.bando == camion.bando and u.punto == i):
			mejor = i
			cerca = lejos
	return mejor


## Si hay por dónde: con un puente caído, quizá no.
static func llega(sim: Simulacion, camion: Unidad, lugar: Vector2) -> bool:
	var zona := sim.rutas_vehiculo.zona(Vector2i(camion.posicion.floor()))
	if zona == 0 or sim.rutas_vehiculo.zona(Vector2i(lugar.floor())) == zona:
		return true
	var celda := sim.rutas_vehiculo.celda_cercana(lugar, zona, {})
	return celda != BuscadorRutas.NINGUNA and (Vector2(celda) + Vector2(0.5, 0.5)).distance_to(lugar) <= RADIO_CARGA


func _ir(sim: Simulacion, camion: Unidad, punto: Vector2) -> void:
	camion.faena = 0
	# Si no encontró por dónde, lo intenta otra vez al segundo siguiente.
	if camion.se_mueve() or (sim.tick + camion.id) % Simulacion.TICKS_POR_SEGUNDO != 0:
		return
	var celda := sim.rutas_vehiculo.celda_cercana(punto,
		sim.rutas_vehiculo.zona(Vector2i(camion.posicion.floor())), {})
	if celda != BuscadorRutas.NINGUNA:
		sim.movimiento.ir_a(camion, Vector2(celda) + Vector2(0.5, 0.5))


static func _en_casa(casa: Edificio, lugar: Vector2) -> bool:
	return casa.fachada(lugar).distance_to(lugar) <= RADIO_DESCARGA
