class_name DatosZonas
extends Resource
## Los números del modo por zonas (DISENO.md, "Conquista por zonas"). Se cambian aquí o en
## ajustes.tres, sin tocar la lógica. En las listas por zona, el primer valor es el de la
## primera que se ataca; si faltan valores, se repite el último.

@export_group("Punto de control")
## Lo que hay que aguantar en el punto para tomar la zona.
## Limpia la zona y con alguien en el punto, lo que hay para acomodarse antes de que el
## contador y las oleadas empiecen. El jugador puede adelantarlo.
@export var segundos_para_acomodarse := 75
@export var segundos_de_dominio := 120
## Lo que puede quedarse solo el punto antes de que el contador vuelva a empezar.
@export var segundos_de_gracia := 5
## Soldados que cuidan cada zona, y vehículos entre ellos.
@export var defensores: PackedInt32Array = [6, 8, 9, 11, 13]
@export var vehiculos_de_defensa: PackedInt32Array = [0, 0, 1, 1, 2]
## Con tan pocos vivos, dejan de esconderse y van al punto.
@export var ultimos_defensores := 2

## De cien defensores y soldados de oleada, cuántos vienen en cada zona. Las primeras se
## pelean con uno o dos pelotones.
@export var medida: PackedInt32Array = [100]

@export_group("Oleadas")
## Segundos del contador en que llega cada una, y con cuántos soldados. El contador se
## detiene mientras quede alguien de la anterior: nunca se juntan dos, y lo que hay entre
## un valor y otro es el descanso. Agregar una es agregar un valor a cada lista.
@export var oleadas_en: PackedInt32Array = [15, 55, 95]
@export var oleadas: PackedInt32Array = [5, 8, 12]
## Soldados de más en cada oleada por cada zona ya tomada.
@export var mas_por_zona := 1
## Vehículos que trae la última oleada de cada zona.
@export var vehiculos_de_oleada: PackedInt32Array = [0, 1, 1, 2, 2]
## A los tantos segundos de llegar, los que sigan tirando de lejos cargan al punto: que no
## haya que ir a buscarlos.
@export var segundos_para_cargar := 20
## Lo que pelea una oleada antes de irse. Sin esto, uno escondido detendría la partida.
@export var segundos_de_oleada := 90
## Con cuántos segundos se avisa por dónde viene.
@export var segundos_de_aviso := 10
## Metros que caminan hasta el punto, si la zona da para tanto.
@export var metros_de_entrada := 55
## Enemigos a la vez en todo el mapa. Mantiene el juego fluido.
@export var enemigos_maximos := 45

@export_group("Preparación")
## Suministros por tomar la primera zona, y lo que crece con cada una.
@export var recompensa := 150
@export var recompensa_por_zona := 50
## Lo más que produces en cada preparación: base, puntos y camiones juntos.
@export var tope_de_produccion := 400

@export_group("Contraataques")
## Zonas que hay que haber tomado antes de que empiecen.
@export var contraataques_desde := 1
@export var segundos_primer_contraataque := 60
@export var segundos_entre_contraataques := 150
## Con cuánto se avisa a qué zona van.
@export var segundos_de_alerta := 45
@export var contraataque: PackedInt32Array = [5, 6, 7, 9, 10]
@export var vehiculos_de_contraataque: PackedInt32Array = [0, 0, 1, 1, 1]
## Lo que el enemigo debe aguantar solo en tu punto para quitarte la zona.
@export var segundos_para_perder := 20
## Y lo que aguantas tú para recuperarla. Ahí no hay oleadas ni recompensa.
@export var segundos_de_reconquista := 30


## El valor que toca en esa lista.
static func de(lista: PackedInt32Array, cual: int) -> int:
	return lista[clampi(cual, 0, lista.size() - 1)] if lista else 0
