class_name Guardado
extends RefCounted
## Escribe y lee el archivo de una partida guardada.
##
## El archivo lleva una firma, la versión del formato, una huella del contenido
## y el contenido: primero una ficha corta, para listarlo sin leerlo entero, y luego la partida. Al cambiar el formato se sube VERSION y se agrega a MIGRACIONES
## la función que convierte la versión anterior; los archivos viejos se siguen abriendo.

const FIRMA := "CONTRAFUEGO"
const VERSION := 4
## Versión de la que parte: función que recibe los datos y los devuelve en la siguiente.
static var MIGRACIONES: Dictionary[int, Callable] = {
	1: _con_bandos_distintos, 2: _con_bando_elegido, 3: _con_mas_vehiculos}
const _ANTES_DEL_CONTENIDO := 11 + 4 + 32

## La del guardado rápido. Las pruebas cambian las dos para no tocar las del jugador.
static var ruta := "user://partida_rapida.guardado"
## Las que se guardan desde el menú.
static var carpeta := "user://partidas"


static func existe(cual := ruta) -> bool:
	return FileAccess.file_exists(cual)


## Todas, de la más nueva a la más vieja: {ruta, rapida, fecha, ficha}. La ficha viene
## vacía si es de una versión que no la traía o si el archivo no se entiende.
static func lista() -> Array[Dictionary]:
	var todas: Array[Dictionary] = []
	var rutas: Array[String] = []
	if existe():
		rutas.append(ruta)
	for archivo in DirAccess.get_files_at(carpeta) if DirAccess.dir_exists_absolute(carpeta) else PackedStringArray():
		if archivo.ends_with(".guardado"):
			rutas.append(carpeta.path_join(archivo))
	for una in rutas:
		todas.append({ruta = una, rapida = una == ruta, fecha = FileAccess.get_modified_time(una), ficha = _leer_ficha(una)})
	todas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.ruta > b.ruta if a.fecha == b.fecha else a.fecha > b.fecha)
	return todas


## Un archivo que todavía no existe, para una partida más.
static func ruta_nueva() -> String:
	var numero := 1
	while existe(carpeta.path_join("partida_%03d.guardado" % numero)):
		numero += 1
	return carpeta.path_join("partida_%03d.guardado" % numero)


static func borrar(cual: String) -> Error:
	return DirAccess.remove_absolute(cual)


## Escribe aparte y al final reemplaza: si algo falla, la partida anterior sigue ahí.
static func escribir(datos: Dictionary, en := ruta, ficha := {}) -> Error:
	DirAccess.make_dir_recursive_absolute(en.get_base_dir())
	var provisional := en + ".tmp"
	var archivo := FileAccess.open(provisional, FileAccess.WRITE)
	if archivo == null:
		return FileAccess.get_open_error()
	var de_la_ficha := var_to_bytes(ficha)
	var contenido := PackedByteArray()
	contenido.resize(4)
	contenido.encode_u32(0, de_la_ficha.size())
	contenido.append_array(de_la_ficha)
	contenido.append_array(var_to_bytes(datos))
	archivo.store_buffer(FIRMA.to_ascii_buffer())
	archivo.store_32(VERSION)
	archivo.store_buffer(_huella(contenido))
	archivo.store_buffer(contenido)
	var fallo := archivo.get_error()
	archivo.close()
	return fallo if fallo else DirAccess.rename_absolute(provisional, en)


## Devuelve {datos} o, si no se puede usar, {problema} con la explicación.
static func leer(cual := ruta) -> Dictionary:
	if not existe(cual):
		return {problema = "No hay ninguna partida guardada."}
	var archivo := FileAccess.open(cual, FileAccess.READ)
	if archivo == null:
		return {problema = "No se pudo abrir la partida guardada."}
	if archivo.get_length() < _ANTES_DEL_CONTENIDO \
			or archivo.get_buffer(FIRMA.length()) != FIRMA.to_ascii_buffer():
		return {problema = "El archivo no es una partida de este juego."}
	var version := archivo.get_32()
	var huella := archivo.get_buffer(32)
	var contenido := archivo.get_buffer(archivo.get_length() - archivo.get_position())
	if _huella(contenido) != huella:
		return {problema = "La partida guardada está dañada."}
	if version > VERSION:
		return {problema = "La partida es de una versión más nueva del juego."}
	if version >= 3:
		contenido = contenido.slice(4 + contenido.decode_u32(0))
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


## Hasta la versión 2 el jugador siempre dirigía a la Guardia y solo había una dificultad.
static func _con_bando_elegido(datos: Dictionary) -> Dictionary:
	datos.facciones = ["res://datos/facciones/guardia_litoral.tres", "res://datos/facciones/mando_interior.tres"]
	datos.comandante.dificultad = "res://datos/dificultades/normal.tres"
	return datos


## Hasta la versión 3 un taller ofrecía siete vehículos y después sus parejas. Con los cuatro
## nuevos, lo que se pedía por su lugar en la lista queda más adelante.
static func _con_mas_vehiculos(datos: Dictionary) -> Dictionary:
	const ANTES := 7
	const NUEVOS := 4
	var partida: Dictionary = datos.simulacion
	var talleres := {}
	for edificio: Dictionary in partida.get("edificios", []):
		if not String(edificio.datos).get_file().begins_with("taller"):
			continue
		talleres[edificio.id] = true
		for i in edificio.cola.size():
			edificio.cola[i] += NUEVOS if edificio.cola[i] >= ANTES else 0
		if edificio.get("repite", -1) >= ANTES:
			edificio.repite += NUEVOS
	for orden: Dictionary in partida.get("ordenes", []):
		if orden.tipo in [Orden.Tipo.RECLUTAR, Orden.Tipo.REPETIR] and talleres.has(orden.objetivo) and orden.destino.x >= ANTES:
			orden.destino.x += NUEVOS
	return datos


## Sin comprobar la huella: solo es para enseñarla. Al abrir la partida sí se comprueba.
static func _leer_ficha(cual: String) -> Dictionary:
	var archivo := FileAccess.open(cual, FileAccess.READ)
	if archivo == null or archivo.get_length() < _ANTES_DEL_CONTENIDO + 4 \
			or archivo.get_buffer(FIRMA.length()) != FIRMA.to_ascii_buffer() or archivo.get_32() < 3:
		return {}
	archivo.seek(_ANTES_DEL_CONTENIDO)
	var largo := archivo.get_32()
	if largo < 4 or largo > archivo.get_length() - archivo.get_position():
		return {}
	var ficha: Variant = bytes_to_var(archivo.get_buffer(largo))
	return ficha if ficha is Dictionary else {}


static func _huella(contenido: PackedByteArray) -> PackedByteArray:
	var calculo := HashingContext.new()
	calculo.start(HashingContext.HASH_SHA256)
	calculo.update(contenido)
	return calculo.finish()
