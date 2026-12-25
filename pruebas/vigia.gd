class_name Vigia
extends Logger
## Anota los errores del motor. Sin esto, una prueba que revienta a la mitad
## parecería aprobada, porque GDScript solo la abandona.

var errores: PackedStringArray = []


func _log_error(_funcion: String, archivo: String, linea: int, codigo: String, razon: String,
		_editor: bool, tipo: int, _rastros: Array[ScriptBacktrace]) -> void:
	if tipo != ERROR_TYPE_WARNING:
		errores.append("%s (%s:%d)" % [razon if razon else codigo, archivo, linea])
