class_name Edificio
extends Construccion
## Estado de un edificio de un bando.

const COLA_MAXIMA := 5

var bando: int
var datos: DatosEdificio
## Parte construida, de 0 a 1.
var avance := 1.0
## El rival ya lo vio alguna vez. Desde entonces sabe dónde está.
var descubierto := false
## Lo que falta reclutar, ya pagado: ver DatosEdificio.miembros_de(). Va primero el 0.
var cola: PackedInt32Array = []
## Parte lista del primero de la cola, de 0 a 1.
var avance_recluta := 0.0
## En un hospital: a qué pelotón le prepara un soldado, cuál de los suyos es y lo que costó.
var repone := 0
var repone_cual := 0
var repone_pagado := 0
## A dónde van los que salen de aquí. INF: se quedan junto a la puerta.
var reunion := Vector2.INF
## Vida que suma la gente de un fortín. -1: aún no llega. 0: está vacío.
var gente := -1.0
## Lugar de un fortín en la cadena: 1, junto a la base avanzada; 2, junto a ese; 0, aislado.
var eslabon := 0
## A quién le tira esa gente, y desde qué tick puede volver a hacerlo.
var objetivo := 0
var listo_en := 0
var disparos_restantes := 0
## Ticks que lleva alguien tomándolo, y de qué bando es.
var toma := 0
var lo_toma := -1


## Todos los que están por salir de aquí.
func por_salir() -> Array[DatosUnidad]:
	var salen: Array[DatosUnidad] = []
	for cual in cola:
		salen.append_array(datos.miembros_de(cual))
	return salen


func terminado() -> bool:
	return avance >= 1.0
