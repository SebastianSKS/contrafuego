extends SceneTree
## Hace el Valle de Varn y su versión nevada con el trazador de mapas:
##   godot --headless --path . -s herramientas/mapas/valle.gd
## Quedan guardados en datos/mapas/: cambiar el trazador no los cambia hasta volver a correrlo.

const NUMERO := 2
const ZONAS: PackedStringArray = ["Tu base", "Varn de Abajo", "La Vega", "San Judas", "El Molino", "Base enemiga"]


func _initialize() -> void:
	var datos := GeneradorMapas.crear(NUMERO)
	# Hecho y revisado: ya no es uno al azar.
	datos.numero = 0
	datos.clima = preload("res://datos/climas/llovizna.tres")
	datos.nombre = "Valle de Varn"
	datos.descripcion = "Seis pueblos, huertas y potreros a los dos lados de un río con cinco puentes."
	var centros := Zonas.de_mapa(datos)
	var zonas: Dictionary[String, Vector2] = {}
	for i in centros.size():
		zonas[ZONAS[i]] = centros.values()[i]
	datos.zonas = zonas
	_guardar(datos, "valle_de_varn")
	datos.nombre = "Valle nevado"
	datos.descripcion = "El valle en enero. El río se congeló: a pie se cruza por donde sea, despacio y sin cubierta. Los vehículos siguen necesitando los puentes."
	datos.nieve = true
	datos.clima = null
	datos.arboles = ["arbol_pino", "arbol_pino", "arbol_pino", "arbol_pino", "arbol_seco", "arbol_seco", "arbol_quemado", "arbol_partido"]
	_guardar(datos, "valle_nevado")
	quit()


func _guardar(datos: DatosMapa, archivo: String) -> void:
	var ruta := "res://datos/mapas/%s.tres" % archivo
	var error := ResourceSaver.save(datos, ruta)
	print(ruta, " ", error_string(error), " ", datos.zonas)
