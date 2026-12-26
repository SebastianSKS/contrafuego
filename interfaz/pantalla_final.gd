extends PanelContainer
## Resultado de la partida, con lo necesario para jugar otra o salir.

const COLOR_VICTORIA := Color(0.5, 0.95, 0.65)
const COLOR_DERROTA := Color(1.0, 0.45, 0.35)
const COLOR_EMPATE := Color(1.0, 0.85, 0.45)

@onready var _titulo: Label = $Columna/Titulo
@onready var _motivo: Label = $Columna/Motivo
@onready var _datos: Label = $Columna/Datos


func _ready() -> void:
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.05, 0.07, 0.08, 0.94)
	fondo.set_corner_radius_all(6)
	fondo.set_content_margin_all(32)
	add_theme_stylebox_override(&"panel", fondo)
	$Columna/Botones/Otra.pressed.connect(func() -> void: get_tree().reload_current_scene())
	$Columna/Botones/Ciudad.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://inicio.tscn"))
	$Columna/Botones/Salir.pressed.connect(func() -> void: get_tree().quit())


func mostrar(simulacion: Simulacion) -> void:
	var final := simulacion.desenlace
	var gano: bool = final.ganador == ControlOrdenes.BANDO
	if final.ganador == Simulacion.EMPATE:
		_titulo.text = "EMPATE"
		_titulo.modulate = COLOR_EMPATE
		_motivo.text = "Cayeron los dos Puestos de Mando."
	elif gano:
		_titulo.text = "VICTORIA"
		_titulo.modulate = COLOR_VICTORIA
		_motivo.text = "Destruiste el Puesto de Mando enemigo."
	else:
		_titulo.text = "DERROTA"
		_titulo.modulate = COLOR_DERROTA
		_motivo.text = "El enemigo destruyó tu Puesto de Mando."
	var segundos: int = final.tick / Simulacion.TICKS_POR_SEGUNDO
	_datos.text = "Duración: %d:%02d\nEnemigos eliminados: %d\nTropas perdidas: %d\nHeridos salvados: %d\nPrisioneros tomados: %d   Capturados por el enemigo: %d" % [
		segundos / 60, segundos % 60,
		simulacion.bajas[ControlOrdenes.RIVAL], simulacion.bajas[ControlOrdenes.BANDO],
		simulacion.salvados[ControlOrdenes.BANDO],
		simulacion.presos[ControlOrdenes.BANDO], simulacion.presos[ControlOrdenes.RIVAL]]
	var mejor := Escalafon.mas_destacado(simulacion, ControlOrdenes.BANDO)
	if mejor:
		_datos.text += "\nMás destacado: %s (derribados: %d)" % [Escalafon.tratamiento(mejor), mejor.derribados]
	show()
	$Columna/Botones/Otra.grab_focus()
