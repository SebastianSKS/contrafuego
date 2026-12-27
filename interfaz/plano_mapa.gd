class_name PlanoMapa
## El plano de una ciudad visto desde arriba: un píxel por metro. Lo usan la
## pantalla de inicio y el minimapa.

const COLORES: Dictionary[MapaSim.Celda, Color] = {
	MapaSim.Celda.SUELO: Color("5d5a36"),
	MapaSim.Celda.CAMINO: Color("86694a"),
	MapaSim.Celda.PUENTE: Color("a98a55"),
	MapaSim.Celda.AGUA: Color("24464f"),
	MapaSim.Celda.MURO_BAJO: Color("b3a67c"),
	MapaSim.Celda.MURO_ALTO: Color("9c5a3c"),
	MapaSim.Celda.EDIFICIO: Color("c9bfa8"),
	MapaSim.Celda.ARBOL: Color("3c4a28"),
	MapaSim.Celda.PATIO: Color("77736a"),
	MapaSim.Celda.ASFALTO: Color("45454a"),
	MapaSim.Celda.ESTORBO: Color("b58a2e"),
	MapaSim.Celda.ESCOMBRO: Color("5b5047"),
	MapaSim.Celda.VADO: Color("4c5f55"),
	MapaSim.Celda.TRONCO: Color("55503a"),
	MapaSim.Celda.HIELO: Color("8fb0bf"),
}
## Lo que cambia de color con la nieve.
const NEVADOS: Dictionary[MapaSim.Celda, Color] = {
	MapaSim.Celda.SUELO: Color("c3c9cf"),
	MapaSim.Celda.CAMINO: Color("948a7e"),
	MapaSim.Celda.AGUA: Color("8fb0bf"),
	MapaSim.Celda.ARBOL: Color("4f6257"),
	MapaSim.Celda.EDIFICIO: Color("8c7c68"),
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
