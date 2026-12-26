class_name DatosArma
extends Resource

@export var nombre: String
## Metros.
@export var alcance := 30.0
@export var dano := 10.0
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
@export var disparos_por_rafaga := 3
## Segundos entre los disparos de una ráfaga.
@export var intervalo := 0.15
## Segundos entre ráfagas.
@export var pausa := 1.2
@export var dispara_en_marcha := true
## Cuánto asusta cada disparo a quien le pasa cerca. Con 1 de una vez, queda suprimido.
@export_range(0.0, 1.0) var supresion := 0.03
## Metros por segundo del proyectil. Con 0 el impacto es inmediato.
@export var velocidad_proyectil := 0.0
