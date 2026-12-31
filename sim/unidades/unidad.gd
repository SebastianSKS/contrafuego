class_name Unidad
extends RefCounted
## Estado de una unidad. No decide nada: eso lo hacen Simulacion, Movimiento y Combate.

## Velocidad que pierde con supresión completa. Frena, pero nunca detiene.
const FRENO_POR_SUPRESION := 0.4
## Desde aquí se agacha y se avisa en pantalla.
const SUPRIMIDA := 0.5
## Lo que le queda de velocidad a quien arrastra a un herido.
const CON_UN_HERIDO := 0.5

## Lo que gana quien está en una azotea.
const ALCANCE_EN_ALTO := 1.2
const VISION_EN_ALTO := 1.25

var id: int
var bando: int
var datos: DatosUnidad
## Con quiénes salió: el id del primero de su escuadra, o 0 si salió solo.
var escuadra := 0
var vida: float

## --- Movimiento ---
var posicion: Vector2
## Posición en el tick anterior, para que el dibujo se mueva suave entre ticks.
var posicion_anterior: Vector2
## Hacia dónde camina.
var mirando := Vector2(0, -1)
## Puntos que faltan por recorrer. El primero es el siguiente.
var ruta: PackedVector2Array
## La ruta todavía va celda por celda y espera turno para enderezarse.
var ruta_por_enderezar := false
## Lugar que cuida cuando está quieta. Si un aliado la empuja al pasar, regresa.
var puesto: Vector2
## Se detuvo con un alto, quizá pegada a otras: puede correr su puesto para acomodarse.
var puesto_flexible := false
## Segundos seguidos sin avanzar lo suficiente. Lo lleva Movimiento.
var atasco := 0
## Metros que le faltaban en la última revisión de atasco.
var faltaba := INF
## Se detuvo a disparar sin abandonar su ruta.
var plantada := false
## Vehículo: metros por segundo que lleva hacia donde apunta su casco. Menos de 0, hacia atrás.
var rapidez := 0.0
## Vehículo: va a donde le ordenaron sin dar la vuelta.
var en_reversa := false
## Metros por segundo a los que va para no separarse de los suyos, o 0 si va a su propio
## paso. Lo lleva Compas.
var compas := 0.0

## --- Brincar un muro bajo (lo lleva Movimiento) ---
## Ticks que le faltan para quedar de pie del otro lado y los que dura todo el brinco.
var brinca := 0
var brinco_dura := 0
## De dónde sale y dónde cae.
var brinco_desde := Vector2.ZERO
var brinco_hasta := Vector2.ZERO

## --- Órdenes ---
## Lo que hace ahora, o null si no tiene órdenes.
var tarea: Tarea
var pendientes: Array[Tarea] = []

## Punto que le toca cuidar. Por su cuenta nunca se aleja más de IASoldado.RADIO.
var ancla: Vector2
## Orden de no moverse, ni siquiera para cubrirse.
var mantener := false
## Acaba de cumplir una orden y aún no ha buscado dónde cubrirse.
var recien_llegada := false
## Por qué eligió su sitio. Solo para mostrarlo en pantalla.
var motivo := ""

## --- Combate ---
## A quién apunta. 0 si a nadie.
var objetivo := 0
var disparos_restantes := 0
## Tick a partir del cual puede volver a disparar.
var listo_en := 0
## De 0 a 1: cuánto la tiene clavada el fuego enemigo.
var supresion := 0.0
## Último tick en que le pasó un disparo cerca.
var bajo_fuego_en := -1000
## Hasta este tick están barriendo el lugar donde está (Orden.SUPRIMIR).
var barrida_hasta := 0
## Hasta este tick se avisa que le tiran por un lado que su cobertura no tapa.
var flanqueada_hasta := -1
## Hasta este tick el bando rival sabe dónde está.
var visto_hasta := -1
## Parte del daño que recibe, por lo que tenía de mejora el edificio de donde salió.
var refuerzo := 1.0
## Último tick en que disparó.
var disparo_en := -1000
## Una ametralladora: dónde estaba su último blanco al tirarle, y hasta qué tick le sigue
## tirando a ese lugar aunque ya no lo vea.
var insiste_en := Vector2.ZERO
var insiste_hasta := 0

## Orden de no disparar.
var sin_fuego := false
## Hacia dónde le ordenaron quedar. Vector2.ZERO si a ningún lado.
var frente := Vector2.ZERO
## Tick desde el que puede lanzar otra granada y otra de humo.
var lanza_en: PackedInt32Array = [0, 0]

## La mató un explosivo: no queda herido a quien salvar.
var sin_remedio := false

## La casa en la que está metida, o 0. La lleva Guarnicion.
var dentro := 0
## Está en el techo de esa casa y no en una ventana.
var en_azotea := false

## El vehículo en el que va, o 0. Mientras tanto no está en Simulacion.unidades.
var transporte := 0

## --- Heridos y médicos (los lleva Sanidad) ---
## Estando herido, tick en que muere si nadie lo atiende.
var muere_en := -1
## Ticks que un médico ya le dedicó. Uno con rango avanza más de uno por tick.
var atencion := 0.0
## Médico: el herido por el que va o al que atiende. 0 si ninguno.
var atiende := 0

## --- A cuestas (lo lleva Rescate) ---
## El herido por el que va o al que arrastra. 0 si ninguno.
var arrastra := 0
## Ya lo tiene agarrado: no puede disparar.
var sujeta := false
## A dónde lo lleva por su cuenta.
var abrigo := Vector2.INF

## --- Rendirse (lo lleva Cautivos) ---
## Estando rendido, último tick en que un enemigo lo tuvo cerca. -1 si no se ha rendido.
var rendida_en := -1
## El bando que lo hizo prisionero, o -1.
var captor := -1
## El rendido por el que va, sin que nadie se lo ordene. 0 si ninguno.
var va_por := 0

## --- Iniciativa (la lleva Iniciativa) ---
## Lo que decidió hacer por su cuenta lejos de su puesto. 0 si nada.
var iniciativa := 0
## Al apoyar o flanquear, el enemigo por el que fue.
var contra := 0
## Tick en que vuelve si todo sigue en calma, y desde el que puede decidir otra cosa.
var calma_en := 0
var piensa_en := 0

## --- Voces (las lleva Voces) ---
## Hacia dónde le avisaron que hay enemigos, y hasta qué tick le importa.
var alerta := Vector2.ZERO
var alerta_hasta := -1
## A quién le pidieron tirarle para cubrir a un compañero, y hasta qué tick.
var pedido := 0
var pedido_hasta := -1
## Tick desde el que puede volver a gritar que lo cubran.
var pide_en := 0

## --- Comandantes (los lleva Mando) ---
## El jugador no le ha mandado nada, o se lo dejó a ellos: pueden disponer de ella.
var de_reserva := false
## La petición a la que la mandaron, EstadoMayor.APOSTADO o 0 si nada.
var encargo := 0
## Dónde estaba antes de que la mandaran.
var vuelve_a := Vector2.INF

## --- Patrulla (la lleva Patrullas) ---
## La patrulla de la que forma parte y su equipo en ella. 0 si ninguna.
var patrulla := 0
var equipo := 0

## --- Ingeniero (lo lleva Ingenieria) ---
## La defensa en la que trabaja o a la que va por su cuenta. 0 si ninguna.
var labora := 0
## Hasta este tick está reparando un vehículo.
var repara_hasta := -1
## Taller móvil: ticks que lleva desarmando lo que tiene junto. Ver Restos.
var desguaza := 0

## --- Operador de dron (lo lleva Drones) ---
## Id del que tiene en vuelo, o 0.
var dron := 0
## Tick desde el que puede lanzar otro.
var dron_listo_en := 0

## --- Camión (lo lleva Acarreo) ---
## La base a la que le trae de la retaguardia, o 0 si acarrea de los puntos. Ver Convoyes.
var base := 0
## Trabaja solo. Se apaga si le ordenan detenerse o ir a otro lado.
var acarrea := true
## Lugar en Economia.puntos de donde trae su carga, o -1.
var punto := -1
## Suministros que lleva encima.
var carga := 0
## Ticks que lleva cargando o descargando.
var faena := 0

## --- Escalafón (lo lleva Escalafon). Los vehículos no tienen ---
var nombre := ""
var experiencia := 0.0
## Lugar en Escalafon.RANGOS.
var rango := 0
## Enemigos que derribó con su último tiro.
var derribados := 0
var ascendio_en := -1000


## Metros por segundo a los que puede ir ahora.
func velocidad() -> float:
	if Repliegue.va(self) and not datos.es_vehiculo:
		return datos.velocidad * Repliegue.PRISA * (1.0 - FRENO_POR_SUPRESION * Repliegue.LE_PESA * supresion)
	return (minf(compas, paso_maximo()) if compas > 0.0 else datos.velocidad) \
		* (1.0 - FRENO_POR_SUPRESION * supresion) * (CON_UN_HERIDO if sujeta else 1.0)


## Lo más rápido que puede ir para alcanzar a los suyos.
func paso_maximo() -> float:
	return datos.velocidad * (1.0 if datos.es_vehiculo else Compas.APRIETA)


## Metros de camino que le faltan.
func por_recorrer() -> float:
	var suma := 0.0
	var anterior := posicion
	for punto in ruta:
		suma += anterior.distance_to(punto)
		anterior = punto
	return suma


## Si está encima de un muro bajo, a medio brinco.
func brincando() -> bool:
	return brinca > 0 and dentro == 0 and transporte == 0 and muere_en < 0 and rendida_en < 0


## Desde dónde seguirá andando: a medio brinco, desde donde cae.
func donde_pisa() -> Vector2:
	return brinco_hasta if brincando() else posicion


func esta_suprimida() -> bool:
	return supresion >= SUPRIMIDA


## Hacia dónde se mueve. Un vehículo en reversa va al revés de como mira.
func marcha() -> Vector2:
	return -mirando if rapidez < 0.0 else mirando


func se_mueve() -> bool:
	return not ruta.is_empty()


func camina() -> bool:
	return not ruta.is_empty() and not plantada


## Dónde terminará cuando cumpla todo lo que tiene ordenado.
func destino_final() -> Vector2:
	for i in range(pendientes.size() - 1, -1, -1):
		if pendientes[i].tipo not in [Orden.Tipo.ATACAR, Orden.Tipo.BOMBARDEAR, Orden.Tipo.SUPRIMIR,
				Orden.Tipo.SUBIR, Orden.Tipo.BAJAR, Orden.Tipo.LANZAR]:
			return pendientes[i].destino
	return ruta[-1] if se_mueve() else puesto


func alcance() -> float:
	return datos.arma.alcance * (ALCANCE_EN_ALTO if en_azotea else 1.0)


func vision() -> float:
	return datos.vision * (VISION_EN_ALTO if en_azotea else 1.0)
