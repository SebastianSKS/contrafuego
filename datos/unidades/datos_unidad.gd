class_name DatosUnidad
extends Resource
## Lo que distingue a un tipo de unidad. Agregar uno nuevo es crear un .tres.

@export var nombre: String
@export var nombre_plural: String
## Para qué sirve, en una o dos frases. Lo que va entre llaves sale de sus propios datos: ver que_hace().
@export_multiline var descripcion := ""
## Metros por segundo.
@export var velocidad := 4.0
## Espacio que ocupa, en metros desde su centro.
@export var radio := 0.35
## Metros de alto. Solo se usa para dibujar y para saber dónde se hizo clic.
@export var altura := 1.75
@export var vida := 100.0
## Va por pasos de 3 metros, aparta a los soldados, no se cubre y solo los
## cohetes lo aturden.
@export var es_vehiculo := false
## Las balas casi no le hacen: solo lo que diga DatosArma.contra_vehiculos. Un
## vehículo sin blindaje recibe el daño completo.
@export var blindado := false
## Rompe los muros, costales y árboles que tenga delante y pasa por ahí.
@export var aplasta := false
## Radianes por segundo a los que gira el casco. Solo para vehículos.
@export var giro := 1.8
## Metros por segundo que gana cada segundo al arrancar y que pierde al frenar. Solo para vehículos.
@export var aceleracion := 4.0
@export var frenado := 7.0
## Parte de su velocidad a la que va en reversa. Solo para vehículos.
@export var reversa := 0.5
## Gira sobre su lugar. Los de ruedas dan la vuelta andando.
@export var oruga := false
## Por cuánto se multiplica el daño que recibe por detrás. Solo para vehículos.
@export var dano_por_detras := 2.0
## Y por cuánto el que le entra de frente. Con menos de 1, conviene rodearlo.
@export var dano_de_frente := 1.0
## Metros a los que descubre enemigos, si nada los tapa.
@export var vision := 42.0
@export var arma: DatosArma
@export var costo := 50
## Segundos que tarda en reclutarse.
@export var duracion := 8.0
## Si puede tomar puntos de suministro. Los demás solo estorban al rival.
@export var captura := false
## Médico: levanta heridos y cura a los soldados cercanos.
@export var sana := false
## Quieto y sin disparar, solo lo descubren a esta distancia. Con 0 no se esconde.
@export var sigilo := 0.0
## Suministros que trae por cada metro entre el punto y el Puesto. Con más de 0 es
## un camión: ver Acarreo.
@export var carga_por_metro := 0.0
## Lo que paga de más cada metro después de Acarreo.LEJOS: con 0.5, paga por uno y medio.
@export var extra_lejos := 0.5
## Metros a la redonda en que corta la señal de los drones enemigos: ver Vuelo.
@export var interferencia := 0.0
## Soldados que puede llevar a bordo.
@export var plazas := 0
## Van encima, a la vista: si le tiran, saltan solos. La computadora no lo usa de transporte.
@export var encima := false
## Taller móvil: metros a la redonda en que repara, parado, los vehículos de su bando.
@export var repara_a := 0.0
## Ingeniero: las defensas que sabe levantar. Vacío en los demás.
@export var defensas: Array[DatosDefensa] = []
## El dron que maneja, o nada.
@export var dron: DatosDron
## Lo que sabe lanzar, o nada.
@export var granada: DatosGranada
@export var humo: DatosGranada
## La cortina que un vehículo suelta solo cuando lo dañan, o nada: ver Cortinas.
@export var cortina: DatosGranada
## Cómo suena su motor: un nombre de Sonido.CATALOGO. Vacío en quien va a pie. La
## simulación no lo usa.
@export var motor: StringName
## Escena que la representa. Su raíz hereda de ModeloUnidad. La simulación no la usa.
@export var modelo: PackedScene
## Blanco, para teñirlo. Sale en las tarjetas y en los grupos. La simulación no lo usa.
@export var icono: Texture2D


## Su descripción con los números de verdad.
func que_hace() -> String:
	return descripcion.format({alcance = roundi(arma.alcance), minimo = roundi(arma.alcance_minimo), aereo = roundi(arma.alcance_aereo),
		tiros = arma.disparos_por_rafaga, pausa = roundi(arma.pausa), plazas = plazas, repara = roundi(repara_a)})
