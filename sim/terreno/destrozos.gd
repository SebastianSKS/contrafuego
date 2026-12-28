class_name Destrozos
extends RefCounted
## Muros, costales y árboles del mapa que se rompen, y puentes que caen.
##
## Los muros desaparecen. El árbol cae, deja de tapar la vista y su tronco da
## cobertura baja; un vehículo que le pasa por encima lo deshace. Romper algo solo
## abre paso, nunca lo cierra. La excepción son los puentes, y solo para vehículos.

const Celda := MapaSim.Celda
const VIDA: Dictionary[Celda, float] = {Celda.MURO_BAJO: 120.0, Celda.MURO_ALTO: 200.0, Celda.ARBOL: 90.0}
## Celdas que ocupa el tronco caído, contando la del árbol.
const LARGO_TRONCO := 3
## Dónde puede caer un tronco.
const SUELOS: Array[Celda] = [Celda.SUELO, Celda.CAMINO, Celda.PATIO, Celda.ASFALTO]
## Metros alrededor de un golpe donde se rompen cosas.
const RADIO_DE_GOLPE := 0.8
## Parte de su radio con la que un vehículo rompe: rozar una esquina no la tira.
const CASCO := 0.74

## Lo que se ha roto, en orden: {celda, era, hacia, tick, celdas, suelos, aplastado}.
## Las tres últimas son del tronco. Solo se agregan: la vista las cuenta.
var rotas: Array[Dictionary] = []
## Daño acumulado por lo que sigue en pie.
var golpes: Dictionary[Vector2i, float] = {}
## Sube con cada cambio, para que la vista sepa cuándo mirar.
var cambios := 0

var _tronco_de: Dictionary[Vector2i, Dictionary] = {}
var _por_romper: Dictionary[Vector2i, Vector2] = {}


## Después de moverse y de disparar.
func avanzar(sim: Simulacion) -> void:
	for unidad in sim.unidades:
		if unidad.datos.es_vehiculo and unidad.posicion != unidad.posicion_anterior:
			_pasar_encima(sim, unidad)
	for celda in _por_romper:
		_romper(sim, celda, _por_romper[celda])
	_por_romper.clear()


## Un proyectil estalló ahí. "desde" es de dónde vino.
func golpear(sim: Simulacion, lugar: Vector2, dano: float, radio: float, desde: Vector2) -> void:
	if dano <= 0.0:
		return
	var alcance := maxf(radio, RADIO_DE_GOLPE)
	var esquina := Vector2i((lugar - Vector2(alcance, alcance)).floor())
	var fin := Vector2i((lugar + Vector2(alcance, alcance)).floor())
	for y in range(esquina.y, fin.y + 1):
		for x in range(esquina.x, fin.x + 1):
			var celda := Vector2i(x, y)
			if not sim.mapa.contiene(celda) or not sim.mapa.rompible(celda) or _distancia(lugar, celda) > alcance:
				continue
			golpes[celda] = golpes.get(celda, 0.0) + dano
			if golpes[celda] >= VIDA[sim.mapa.tipo(celda)]:
				_por_romper[celda] = desde


## El puente se vino abajo: hunde a los vehículos que estaban encima y hiere,
## sin matar, a los soldados.
func tirar_puente(sim: Simulacion, puente: Puente) -> void:
	puente.caido = true
	cambios += 1
	for celda in puente.celdas:
		sim.ingenieria.quitar_en(sim, Rect2i(celda, Vector2i.ONE))
		sim.mapa.cambiar(celda, Celda.VADO)
	sim.rutas.pesar(puente.zona)
	sim.rutas_vehiculo.cerrar_celdas(puente.celdas)
	sim.rutas_tanque.cerrar_celdas(puente.celdas)
	sim.ia_soldado.olvidar_sitios()
	sim.iniciativa.olvidar_sitios()
	for unidad in sim.unidades:
		if puente.alcanzada_en(unidad.posicion):
			if unidad.datos.es_vehiculo:
				unidad.vida = 0.0
			else:
				unidad.vida = maxf(unidad.vida - Puente.DANO_AL_CAER, minf(unidad.vida, 1.0))
		elif unidad.datos.es_vehiculo:
			var suyas := sim.rutas_de(unidad.datos)
			if not suyas.cabe(unidad.posicion):
				# Quedó con la orilla del casco en el vacío: retrocede a lo firme.
				var firme := suyas.celda_cercana(unidad.posicion, suyas.zona(Vector2i(unidad.posicion.floor())), {})
				unidad.posicion = Vector2(firme) + Vector2(0.5, 0.5)
				if not unidad.se_mueve():
					unidad.puesto = unidad.posicion
	sim.apartar_destinos()


func levantar_puente(sim: Simulacion, puente: Puente) -> void:
	puente.caido = false
	cambios += 1
	for celda in puente.celdas:
		sim.mapa.cambiar(celda, Celda.PUENTE)
	sim.rutas.pesar(puente.zona)
	sim.rutas_vehiculo.abrir_bloque(puente.zona)
	sim.rutas_tanque.abrir_bloque(puente.zona)


## Pone en un mapa recién leído lo que esta partida ya había roto.
func restaurar(mapa: MapaSim) -> void:
	for rota in rotas:
		for i in rota.celdas.size():
			var celda: Vector2i = rota.celdas[i]
			# Donde había algo roto quizá se levantó después un edificio.
			if mapa.tipo(celda) != Celda.EDIFICIO:
				mapa.cambiar(celda, rota.suelos[i] if rota.aplastado else Celda.TRONCO)
		if not rota.aplastado:
			_anotar_tronco(rota)


func estado() -> Array:
	return [rotas, golpes]


func _pasar_encima(sim: Simulacion, unidad: Unidad) -> void:
	if not unidad.datos.aplasta and _tronco_de.is_empty():
		return
	var radio := unidad.datos.radio * CASCO
	var esquina := Vector2i((unidad.posicion - Vector2(radio, radio)).floor())
	var fin := Vector2i((unidad.posicion + Vector2(radio, radio)).floor())
	for y in range(esquina.y, fin.y + 1):
		for x in range(esquina.x, fin.x + 1):
			var celda := Vector2i(x, y)
			if not sim.mapa.contiene(celda) or _distancia(unidad.posicion, celda) >= radio:
				continue
			if _tronco_de.has(celda):
				_deshacer_tronco(sim, _tronco_de[celda])
			elif unidad.datos.aplasta and sim.mapa.rompible(celda):
				_por_romper[celda] = unidad.posicion - unidad.marcha() * 5.0


func _romper(sim: Simulacion, celda: Vector2i, desde: Vector2) -> void:
	var era := sim.mapa.tipo(celda)
	var rota := {celda = celda, era = era, hacia = Vector2i.ZERO, tick = sim.tick,
		celdas = [celda], suelos = [Celda.SUELO], aplastado = era != Celda.ARBOL}
	golpes.erase(celda)
	if era == Celda.ARBOL:
		rota.hacia = _hacia_donde_cae(sim, celda, desde)
		for i in range(1, LARGO_TRONCO):
			var siguiente: Vector2i = celda + rota.hacia * i
			if not _cabe_tronco(sim, siguiente):
				break
			rota.celdas.append(siguiente)
			rota.suelos.append(sim.mapa.tipo(siguiente))
		for parte: Vector2i in rota.celdas:
			sim.mapa.cambiar(parte, Celda.TRONCO)
		_anotar_tronco(rota)
	else:
		sim.mapa.cambiar(celda, Celda.SUELO)
	rotas.append(rota)
	cambios += 1
	var zona := Rect2i(celda, Vector2i.ONE)
	sim.rutas.abrir_bloque(zona)
	sim.rutas_vehiculo.abrir_bloque(zona.grow(1))
	sim.rutas_tanque.abrir_bloque(zona.grow(1))
	sim.rutas_tanque.pesar(zona.grow(1).intersection(Rect2i(0, 0, sim.mapa.ancho, sim.mapa.alto)))
	sim.ia_soldado.olvidar_sitios()
	sim.iniciativa.olvidar_sitios()
	sim.anotar({tipo = Simulacion.Evento.ROTURA, celda = celda, era = era,
		lugar = Vector2(celda) + Vector2(0.5, 0.5)})


## El lado contrario a lo que lo tiró. Si ahí no cabe el tronco, el que tenga lugar.
func _hacia_donde_cae(sim: Simulacion, celda: Vector2i, desde: Vector2) -> Vector2i:
	var empuje := (Vector2(celda) + Vector2(0.5, 0.5) - desde).normalized()
	var mejor := MapaSim.LADOS[0]
	var valor := -INF
	for lado in MapaSim.LADOS:
		var cuanto := empuje.dot(lado)
		if _cabe_tronco(sim, celda + lado):
			cuanto += 1.0
			if _cabe_tronco(sim, celda + lado * 2):
				cuanto += 0.5
		if cuanto > valor:
			valor = cuanto
			mejor = lado
	return mejor


func _cabe_tronco(sim: Simulacion, celda: Vector2i) -> bool:
	return sim.mapa.contiene(celda) and sim.mapa.tipo(celda) in SUELOS and sim.ingenieria.en_celda(celda) == null


func _anotar_tronco(rota: Dictionary) -> void:
	for celda: Vector2i in rota.celdas:
		_tronco_de[celda] = rota


func _deshacer_tronco(sim: Simulacion, rota: Dictionary) -> void:
	rota.aplastado = true
	cambios += 1
	for i in rota.celdas.size():
		_tronco_de.erase(rota.celdas[i])
		sim.mapa.cambiar(rota.celdas[i], rota.suelos[i])
	sim.ia_soldado.olvidar_sitios()
	sim.iniciativa.olvidar_sitios()


static func _distancia(lugar: Vector2, celda: Vector2i) -> float:
	return lugar.distance_to(lugar.clamp(Vector2(celda), Vector2(celda) + Vector2.ONE))
