class_name Ritmo
## Qué tan rápido corre la partida. No cambia nada de ella: solo pasa más despacio o más
## aprisa, y los segundos que se leen en pantalla son los suyos.

const PASOS: Array[float] = [0.5, 0.75, 1.0, 1.5]
const NOMBRES: Array[String] = ["Lento", "Normal", "Rápido", "Muy rápido"]
const _DE_FABRICA := 0.75

static var valor := _DE_FABRICA
## Si la partida se pone en pausa sola cuando el enemigo empieza a juntarse para atacar.
static var con_pausa := false


static func leer() -> void:
	valor = PASOS[_lugar_de(Ajustes.leer("partida", "ritmo", _DE_FABRICA))]
	con_pausa = Ajustes.leer("partida", "pausa_al_atacar", false)


static func nombre() -> String:
	return NOMBRES[lugar()]


static func lugar() -> int:
	return _lugar_de(valor)


static func poner(cual: int) -> void:
	valor = PASOS[clampi(cual, 0, PASOS.size() - 1)]
	Ajustes.poner("partida", "ritmo", valor)


## El más parecido: el archivo de ajustes se puede editar a mano.
static func _lugar_de(cuanto: float) -> int:
	var mejor := 0
	for i in PASOS.size():
		if absf(PASOS[i] - cuanto) < absf(PASOS[mejor] - cuanto):
			mejor = i
	return mejor
