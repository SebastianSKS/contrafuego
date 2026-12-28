class_name PlanoMapa
## El plano de una ciudad visto desde arriba: un píxel por metro. Lo usan la
## pantalla de inicio y el minimapa.

const COLORES: Dictionary[MapaSim.Celda, Color] = {
	MapaSim.Celda.SUELO: Color("4a4639"),
	MapaSim.Celda.CAMINO: Color("6b5b47"),
	MapaSim.Celda.PUENTE: Color("8a7757"),
	MapaSim.Celda.AGUA: Color("2b3a40"),
	MapaSim.Celda.MURO_BAJO: Color("8d8674"),
	MapaSim.Celda.MURO_ALTO: Color("7a5444"),
	MapaSim.Celda.EDIFICIO: Color("a9a294"),
	MapaSim.Celda.ARBOL: Color("333729"),
	MapaSim.Celda.PATIO: Color("646158"),
	MapaSim.Celda.ASFALTO: Color("38383a"),
	MapaSim.Celda.ESTORBO: Color("7f6a3c"),
	MapaSim.Celda.ESCOMBRO: Color("55493f"),
	MapaSim.Celda.VADO: Color("46524e"),
	MapaSim.Celda.TRONCO: Color("4a4536"),
	MapaSim.Celda.HIELO: Color("84989f"),
}
## Lo que cambia de color con la nieve.
const NEVADOS: Dictionary[MapaSim.Celda, Color] = {
	MapaSim.Celda.SUELO: Color("aeb1b2"),
	MapaSim.Celda.CAMINO: Color("80786e"),
	MapaSim.Celda.AGUA: Color("7f959d"),
	MapaSim.Celda.ARBOL: Color("4b554e"),
	MapaSim.Celda.EDIFICIO: Color("75695a"),
}


static func imagen_de(ciudad: DatosMapa) -> Image:
	var alto := ciudad.filas.size()
	var colores := COLORES.duplicate()
	if ciudad.nieve:
		colores.merge(NEVADOS, true)
	var imagen := Image.create_empty(ciudad.filas[0].length(), alto, false, Image.FORMAT_RGB8)
	for y in alto:
		var fila := ciudad.filas[y]
		for x in fila.length():
			imagen.set_pixel(x, y, colores[MapaSim.SIMBOLOS[fila[x]]])
	return imagen
