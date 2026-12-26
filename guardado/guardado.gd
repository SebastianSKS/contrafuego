class_name Guardado
extends RefCounted
## Escribe y lee el archivo de una partida guardada.
##
## El archivo lleva una firma, la versión del formato, una huella del contenido
## y el contenido. Al cambiar el formato se sube VERSION y se agrega a MIGRACIONES
## la función que convierte la versión anterior; los archivos viejos se siguen abriendo.

const FIRMA := "CONTRAFUEGO"
const VERSION := 2
## Versión de la que parte: función que recibe los datos y los devuelve en la siguiente.
static var MIGRACIONES: Dictionary[int, Callable] = {1: _con_bandos_distintos}

## Las pruebas la cambian para no tocar la partida del jugador.
static var ruta := "user://partida_rapida.guardado"


static func existe() -> bool:
	return FileAccess.file_exists(ruta)


## Escribe aparte y al final reemplaza: si algo falla, la partida anterior sigue ahí.
static func escribir(datos: Dictionary) -> Error:
	var provisional := ruta + ".tmp"
	var archivo := FileAccess.open(provisional, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	var contenido := var_to_bytes(datos)
	archivo.store_buffer(FIRMA.to_ascii_buffer())
	archivo.store_32(VERSION)
	archivo.store_buffer(_huella(contenido))
	archivo.store_buffer(contenido)
	var fallo := archivo.get_error()
	archivo.close()
	return fallo if fallo else DirAccess.rename_absolute(provisional, ruta)


## Devuelve {datos} o, si no se puede usar, {problema} con la explicación.
static func leer() -> Dictionary:
	if not existe():
		return {problema = "No hay ninguna partida guardada."}
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		return {problema = "No se pudo abrir la partida guardada."}
	if archivo.get_length() < FIRMA.length() + 4 + 32 \
			or archivo.get_buffer(FIRMA.length()) != FIRMA.to_ascii_buffer():
		return {problema = "El archivo no es una partida de este juego."}
	var version := archivo.get_32()
	var huella := archivo.get_buffer(32)
	var contenido := archivo.get_buffer(archivo.get_length() - archivo.get_position())
	if _huella(contenido) != huella:
		return {problema = "La partida guardada está dañada."}
	if version > VERSION:
		return {problema = "La partida es de una versión más nueva del juego."}
	return migrar(bytes_to_var(contenido), version, VERSION, MIGRACIONES)


## Lleva los datos de una versión a otra, paso por paso.
static func migrar(datos: Dictionary, desde: int, hasta: int, pasos: Dictionary[int, Callable]) -> Dictionary:
	for version in range(desde, hasta):
		if not pasos.has(version):
			return {problema = "La partida es de una versión que ya no se puede abrir."}
		datos = pasos[version].call(datos)
	return {datos = datos}


## Hasta la versión 1 los dos bandos usaban los mismos datos. Los del rival pasan a
## ser los del Mando Interior.
static func _con_bandos_distintos(datos: Dictionary) -> Dictionary:
	var partida: Dictionary = datos.simulacion
	for grupo: String in ["edificios", "unidades", "heridos"]:
		for guardado: Dictionary in partida.get(grupo, []):
			var suyos := String(guardado.datos).trim_suffix(".tres") + "_interior.tres"
			if guardado.bando != 1 or not ResourceLoader.exists(suyos):
				continue
			guardado.datos = suyos
			# Los suyos aguantan menos: nadie queda con más vida de la que le toca.
			guardado.vida = minf(guardado.vida, load(suyos).vida)
	return datos


static func _huella(contenido: PackedByteArray) -> PackedByteArray:
	var calculo := HashingContext.new()
	calculo.start(HashingContext.HASH_SHA256)
	calculo.update(contenido)
	return calculo.finish()
