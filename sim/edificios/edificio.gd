class_name Edificio
extends Construccion
## Estado de un edificio de un bando.

const COLA_MAXIMA := 5

var bando: int
var datos: DatosEdificio
## Cuartos de vuelta a la derecha con que se levantó, de 0 a 3. "zona" ya lo toma en cuenta.
var giro := 0
## Parte construida, de 0 a 1.
var avance := 1.0
## El rival ya lo vio alguna vez. Desde entonces sabe dónde está.
var descubierto := false
## Lo que falta reclutar, ya pagado: ver DatosEdificio.miembros_de(). Va primero el 0.
var cola: PackedInt32Array = []
## Parte lista del primero de la cola, de 0 a 1.
var avance_recluta := 0.0
## Lo que vuelve a pedir solo cada que la cola se vacía y alcanza para pagarlo, o -1.
var repite := -1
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
## Lo que se le compró: lugares en DatosEdificio.mejoras. Y la que se prepara, o -1.
var mejoras: PackedInt32Array = []
var mejora := -1
var avance_mejora := 0.0
var mortero_listo_en := 0
## --- Sus camiones de la retaguardia (los lleva Convoyes) ---
## Por dónde entran, cuántos tenía y desde qué tick puede llegar otro.
var entrada := Vector2.INF
var camiones := 0
var camion_en := 0


## Todos los que están por salir de aquí.
func por_salir() -> Array[DatosUnidad]:
	var salen: Array[DatosUnidad] = []
	for cual in cola:
		salen.append_array(datos.miembros_de(cual))
	return salen


func terminado() -> bool:
	return avance >= 1.0


## Si un ingeniero tiene algo que hacer en él: la obra o los daños.
func le_falta() -> bool:
	return vida > 0.0 and (not terminado() or vida < datos.vida)


## Lo que valen juntas sus mejoras para eso: sumadas o multiplicadas. Ver DatosMejora.
func suma(que: StringName) -> float:
	var total := 0.0
	for cual in mejoras:
		total += datos.mejoras[cual].get(que)
	return total


func producto(que: StringName) -> float:
	var total := 1.0
	for cual in mejoras:
		total *= datos.mejoras[cual].get(que)
	return total


## Con lo que dispara su gente, o null: lo que se le compró o lo que traía.
func arma() -> DatosArma:
	for cual in mejoras:
		if datos.mejoras[cual].arma:
			return datos.mejoras[cual].arma
	return datos.arma


func mortero() -> DatosArma:
	for cual in mejoras:
		if datos.mejoras[cual].mortero:
			return datos.mejoras[cual].mortero
	return null


## Si alguien dispara desde aquí ahora. En un fortín hace falta que quede gente.
func dispara() -> bool:
	return vida > 0.0 and terminado() and (gente > 0.0 if datos.dotacion > 0 else arma() != null)


func cura() -> bool:
	return datos.cura or mejoras.has(datos.mejoras.find_custom(func(m: DatosMejora) -> bool: return m.cura))


## Metros a los que ve y a los que corta la señal de los drones, sin contar a su gente.
func vision() -> float:
	var lejos := datos.vision
	for cual in mejoras:
		lejos = maxf(lejos, datos.mejoras[cual].vision)
	return lejos if datos.dotacion == 0 or gente > 0.0 else 0.0


func interferencia() -> float:
	return datos.interferencia * producto(&"interferencia")
