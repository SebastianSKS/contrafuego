class_name DatosArma
extends Resource

@export var nombre: String
## Metros.
@export var alcance := 30.0
@export var dano := 10.0
## Por cuánto se multiplica el daño contra soldados. En las balas va por debajo de 1 para que un
## tiroteo se decida por cubrirse, clavar y rodear, y no por quién disparó primero.
@export var contra_gente := 1.0
## Por cuánto se multiplica el daño contra edificios.
@export var contra_edificios := 0.5
## Por cuánto se multiplica el daño contra las casas del pueblo. Con 0 no les hace nada.
@export var contra_casas := 0.0
## Por cuánto se multiplica el daño contra lo blindado. Con más de 1 los prefiere como
## blanco; con menos, solo les tira si no hay otra cosa.
@export var contra_vehiculos := 0.1
## Probabilidad de acertar a quemarropa. Al alcance máximo queda en la mitad.
@export_range(0.0, 1.0) var precision := 0.45
## Si puede tirarle a un dron en vuelo.
@export var contra_drones := false
## Metros a los que alcanza lo que vuela. Con 0, los de siempre, y las balas le hacen poco a un
## avión o a un helicóptero. Con más, es antiaérea: le pega completo y lo prefiere.
@export var alcance_aereo := 0.0
@export var disparos_por_rafaga := 3
## Segundos entre los disparos de una ráfaga.
@export var intervalo := 0.15
## Segundos entre ráfagas.
@export var pausa := 1.2
@export var dispara_en_marcha := true
## Cuánto asusta cada disparo a quien le pasa cerca. Con 1 de una vez, queda suprimido.
@export_range(0.0, 1.0) var supresion := 0.03
## Metros a la redonda que barre con la orden de suprimir. Con 0 no sabe hacerlo.
@export var barrido := 0.0
## Metros por segundo del proyectil. Con 0 el impacto es inmediato.
@export var velocidad_proyectil := 0.0
## Metros a la redonda que daña el proyectil al estallar. Con 0, solo a quien le pega.
@export var radio_explosion := 0.0
## Mortero, obús o cohetes: tira por encima de casas y muros a lo que vea cualquiera de su
## bando. El proyectil cae donde estaba el blanco al disparar.
@export var indirecta := false
## Más cerca que esto no puede tirar.
@export var alcance_minimo := 0.0
## Metros que se desvía, como mucho, un tiro indirecto al alcance máximo.
@export var dispersion := 0.0
## Tiro indirecto: lo que tienen que costar los que alcance para que tire sin que se lo ordenen.
## Quien tarda un minuto en recargar no gasta la salva en uno solo. Con 0, a cualquiera.
@export var vale_la_pena := 0.0
## Segundos que tarda en quedar listo al dejar de moverse.
@export var preparacion := 0.0
## Cómo suena al disparar: un nombre de Sonido.CATALOGO. La simulación no lo usa.
@export var sonido: StringName
