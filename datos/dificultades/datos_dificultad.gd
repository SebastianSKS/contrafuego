class_name DatosDificultad
extends Resource
## Qué tan bien dirige el comandante de la computadora. Cambia cómo decide, no las
## reglas: con cualquiera cobra, paga y ve lo mismo que el jugador.
## Lo que trae de fábrica es la dificultad normal.

@export var nombre := "Normal"
## Qué cambia, en una frase. Se lee al elegirla.
@export_multiline var descripcion: String
## Cada cuánto revisa la batalla y da órdenes.
@export var segundos_entre_decisiones := 2
## Tiempo para que el jugador se acomode antes del primer asalto.
@export var segundos_primer_asalto := 420
## Lo que descansa entre un asalto y otro.
@export var segundos_de_descanso := 150
## Lo que tarda cuando menos en salir desde que empieza a juntar a su gente: es lo que tiene
## el jugador desde que se entera hasta que le caen encima.
@export var segundos_de_aviso := 50
## Lo que tarda en ir por una bandera que el jugador acaba de tomar.
@export var segundos_de_respiro := 110
## Soldados que quiere tener antes de atacar: más en cada asalto, hasta un tope.
@export var tropas_primer_asalto := 8
@export var tropas_para_asaltar := 24
## Con tantas tropas deja de reclutar.
@export var tropas_maximas := 50
## Parejas que manda a la vez a capturar puntos.
@export var equipos_de_captura := 2
## Con tantos puntos ya no manda a tomar otro. Es lo que más pesa: de ahí sale su dinero.
@export var puntos_que_busca := 99
## Con menos soldados no se mete por puntos en la mitad del jugador.
@export var tropas_para_puntos_lejanos := 12
## Lo que deja pasar entre una granada, o un humo, y otra. Con 0 no usa.
@export var segundos_entre_granadas := 30
## Si sus ametralladoras barren a quienes se cubren mientras los demás se acercan.
@export var suprime := true
## Si saca del combate a los pelotones deshechos y a los blindados muy dañados antes de perderlos.
@export var salva := true
## Si pide aviones y helicópteros.
@export var pide_aire := true
## De cien soldados, cuántos deja metidos en casas.
@export var por_ciento_en_casas := 20
## Y cuántos cuidan la base mientras los demás asaltan.
@export var por_ciento_de_guardia := 30

@export_group("Por zonas")
## Tropas de cada defensa, oleada y contraataque: 1 es lo que dice datos/zonas/ajustes.tres.
@export var tropas_de_zonas := 1.0
@export_multiline var descripcion_de_zonas: String
