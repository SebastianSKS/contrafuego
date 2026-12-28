class_name Conduccion
## Cómo se maneja un vehículo (DISENO.md, "Vehículos con peso"): arranca y frena poco a poco,
## baja la velocidad antes de una curva y, si el lugar queda cerca y atrás, mete reversa en
## vez de dar la vuelta. No decide a dónde va ni toca sus órdenes: eso es de Movimiento.

## Metros que retrocede sin dar la vuelta, y cuántos si pelea con alguien que tiene
## enfrente: dar la vuelta sería enseñarle la espalda.
const REVERSA := 10.0
const REVERSA_PELEANDO := 25.0
## Qué tan atrás debe quedar el lugar: el coseno del ángulo con su frente.
const ATRAS := -0.4
const DE_FRENTE := 0.5
## Un rodeo más largo que esto, contra la línea recta, no se hace en reversa.
const RODEO := 1.5
## Arranca ya con esto, en metros por segundo: la orden se nota en el mismo tick.
const ARRANQUE := 0.6
## Lo más despacio que pasa por una esquina.
const EN_ESQUINA := 1.2
## A lo que da la vuelta uno de ruedas, que no puede girar sobre su lugar.
const AL_VOLTEAR := 2.0
## A menos de esto de un punto va derecho a él: dando curva podría rodearlo sin tocarlo.
const CERCA_DEL_PUNTO := 0.8
## A lo que se acomoda si le faltan unos centímetros y no los tiene enfrente.
const AL_ACOMODARSE := 0.5


## Si para ir por esa ruta le conviene retroceder. "peligro" es dónde está con quien pelea, o INF.
static func conviene_reversa(unidad: Unidad, peligro: Vector2) -> bool:
	if not unidad.se_mueve():
		return false
	var destino := unidad.ruta[-1]
	if unidad.mirando.dot(unidad.posicion.direction_to(destino)) > ATRAS:
		return false
	var largo := unidad.posicion.distance_to(unidad.ruta[0])
	for i in range(1, unidad.ruta.size()):
		largo += unidad.ruta[i - 1].distance_to(unidad.ruta[i])
	if largo > unidad.posicion.distance_to(destino) * RODEO:
		return false
	var de_cara := peligro != Vector2.INF and unidad.mirando.dot(unidad.posicion.direction_to(peligro)) > DE_FRENTE
	return largo <= (REVERSA_PELEANDO if de_cara else REVERSA)


## Lo más rápido que puede ir sin pasarse de las curvas que siguen ni de su destino.
static func tope(unidad: Unidad, rapidez: float) -> float:
	var freno := unidad.datos.frenado
	# Más lejos que esto alcanza a frenar por completo: no hace falta mirar.
	var alcanza := rapidez * rapidez / (2.0 * freno)
	var lejos := unidad.posicion.distance_to(unidad.ruta[0])
	var anterior := unidad.posicion
	var maxima := rapidez
	for i in unidad.ruta.size():
		if lejos > alcanza:
			break
		var punto := unidad.ruta[i]
		var al_pasar := 0.0
		if i + 1 < unidad.ruta.size():
			var sigue := unidad.ruta[i + 1]
			var recto := maxf(anterior.direction_to(punto).dot(punto.direction_to(sigue)), 0.0)
			al_pasar = maxf(rapidez * recto * recto, EN_ESQUINA)
		maxima = minf(maxima, sqrt(al_pasar * al_pasar + 2.0 * freno * lejos))
		if i + 1 < unidad.ruta.size():
			lejos += punto.distance_to(unidad.ruta[i + 1])
		anterior = punto
	return maxima


## Acerca su rapidez a esa, lo que alcance en un tick. Con signo menos, hacia atrás. Para
## cambiar de sentido primero se detiene.
static func acelerar(unidad: Unidad, hacia: float) -> void:
	var frena := absf(hacia) < absf(unidad.rapidez) or hacia * unidad.rapidez < 0.0
	if not frena and absf(unidad.rapidez) < ARRANQUE:
		unidad.rapidez = signf(hacia) * minf(ARRANQUE, absf(hacia))
	unidad.rapidez = move_toward(unidad.rapidez, 0.0 if hacia * unidad.rapidez < 0.0 else hacia,
		(unidad.datos.frenado if frena else unidad.datos.aceleracion) * Simulacion.DURACION_TICK)
