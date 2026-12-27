class_name Ajustes
## Lo que el jugador prefiere y vale para todas las partidas: volumen, teclas, cámara,
## bando y dificultad. Cada cambio se escribe en el momento.

## Las pruebas la cambian para no tocar los del jugador.
static var ruta := "user://ajustes.cfg":
	set(nueva):
		ruta = nueva
		_archivo = null

static var _archivo: ConfigFile


## Lo guardado, si es del mismo tipo que "si_falta". Un archivo roto o ajeno no estorba.
static func leer(seccion: String, nombre: String, si_falta: Variant) -> Variant:
	var valor: Variant = _abierto().get_value(seccion, nombre, si_falta)
	return valor if typeof(valor) == typeof(si_falta) else si_falta


static func poner(seccion: String, nombre: String, valor: Variant) -> void:
	_abierto().set_value(seccion, nombre, valor)
	_archivo.save(ruta)


static func olvidar(seccion: String) -> void:
	if _abierto().has_section(seccion):
		_archivo.erase_section(seccion)
		_archivo.save(ruta)


static func _abierto() -> ConfigFile:
	if _archivo == null:
		_archivo = ConfigFile.new()
		_archivo.load(ruta)
	return _archivo
