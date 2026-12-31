class_name EstadoTropa
## En una o dos palabras, qué le pasa a una unidad. Primero lo que pide atención.

const COLOR_PELIGRO := Color(0.88, 0.38, 0.29)
const COLOR_FUEGO := Color(0.88, 0.66, 0.31)
const COLOR_BIEN := Color(0.62, 0.74, 0.8)
const COLOR_NORMAL := Color(0.72, 0.71, 0.67)
const TICKS_BAJO_FUEGO := 2 * Simulacion.TICKS_POR_SEGUNDO
const TICKS_DISPARANDO := Simulacion.TICKS_POR_SEGUNDO


## Devuelve {texto, color}.
static func de(simulacion: Simulacion, unidad: Unidad) -> Dictionary:
	if Repliegue.va(unidad):
		return _es("Se repliega", COLOR_FUEGO)
	if unidad.esta_suprimida():
		return _es("Suprimido", COLOR_PELIGRO)
	if unidad.flanqueada_hasta >= simulacion.tick:
		return _es("Flanqueado", COLOR_PELIGRO)
	if le_tiran(simulacion, unidad):
		return _es("Bajo fuego", COLOR_FUEGO)
	if Combate.barre(unidad):
		return _es("Suprimiendo", COLOR_FUEGO)
	if simulacion.tick - unidad.disparo_en < TICKS_DISPARANDO:
		return _es("Disparando", COLOR_FUEGO)
	if unidad.sin_fuego:
		return _es("No dispara", COLOR_BIEN)
	if unidad.sujeta:
		return _es("Con herido", COLOR_BIEN)
	if unidad.atiende:
		return _es("Por herido", COLOR_BIEN)
	if unidad.desguaza:
		return _es("Desarma", COLOR_BIEN)
	if unidad.repara_hasta >= simulacion.tick or Economia.repara_a_alguien(simulacion, unidad):
		return _es("Repara", COLOR_BIEN)
	if unidad.vida < unidad.datos.vida and not unidad.camina() and Economia.atendido(simulacion, unidad):
		return _es("Lo reparan" if unidad.datos.es_vehiculo else "Se cura", COLOR_BIEN)
	if unidad.dron:
		return _es("Con dron", COLOR_BIEN)
	if unidad.encargo:
		return _es("A curarse" if unidad.encargo == EstadoMayor.CURANDOSE else "De apoyo" if unidad.encargo > 0 else "Va a su puesto"
			if unidad.camina() else "Apostado", COLOR_BIEN)
	var recarga := MotivoFuego.recarga(simulacion, unidad)
	if recarga and not unidad.camina():
		return _es(recarga, COLOR_BIEN)
	if unidad.camina():
		return _es("En marcha", COLOR_NORMAL)
	if unidad.dentro:
		return _es("En azotea" if unidad.en_azotea else "En casa", COLOR_BIEN)
	if unidad.labora:
		return _es("Trabaja", COLOR_BIEN)
	if unidad.datos.captura:
		var punto := simulacion.economia.punto_en(unidad.posicion)
		if punto and punto.disputado:
			return _es("Disputa", COLOR_FUEGO)
		if punto and (punto.bando != unidad.bando or absf(punto.dominio) < 1.0):
			return _es("Captura", COLOR_BIEN)
	if not unidad.datos.es_vehiculo and simulacion.mapa.mejor_cobertura(
			Vector2i(unidad.posicion.floor())) != MapaSim.Cobertura.NINGUNA:
		return _es("A cubierto", COLOR_BIEN)
	return _es("Mantiene" if unidad.mantener else "En espera", COLOR_NORMAL)


static func le_tiran(simulacion: Simulacion, unidad: Unidad) -> bool:
	return simulacion.tick - unidad.bajo_fuego_en < TICKS_BAJO_FUEGO


static func color_de_vida(llena: float) -> Color:
	if llena > 0.6:
		return Color(0.52, 0.67, 0.42)
	return Color(0.84, 0.63, 0.26) if llena > 0.3 else Color(0.8, 0.23, 0.16)


static func _es(texto: String, color: Color) -> Dictionary:
	return {texto = texto, color = color}
