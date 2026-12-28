class_name Frases
## Lo que dicen los soldados propios. Cortas, para leerlas de un vistazo, y siempre por
## algo que está pasando: también avisan. Nadie hace chistes: tienen miedo, frío y sueño.

const TODAS: Dictionary[StringName, Array] = {
	&"herido": ["¡Médico! ¡Se está desangrando!", "¡Le dieron, le dieron!", "¡Aprieten ahí, no lo suelten!", "¡Que no se duerma!", "¡Hay que sacarlo de ahí!"],
	&"muerto": ["Ya no respira.", "Se nos fue.", "Tápenlo con algo.", "Quítenle la placa.", "Nadie llegó."],
	&"salvado": ["Pensé que ahí quedaba.", "No siento la mano.", "Regrésenme el fusil.", "¿Quién más cayó?"],
	&"captura": ["Punto tomado. Abajo todos.", "Es nuestro. Por ahora.", "Cuenten quién falta."],
	&"suprimido": ["¡No puedo levantar la cabeza!", "¡Nos tienen clavados!", "¡Nos van a matar aquí!", "¡Que alguien los calle!"],
	&"flanqueado": ["¡Por el costado!", "¡Nos tiran de lado!", "¡Este muro no cubre nada!"],
	&"repliegue": ["¡Atrás, todos atrás!", "¡Corran, no se paren!", "¡Nos vamos, déjenlo!", "¡No volteen!", "¡A la base, ya!"],
	&"granada": ["¡Granada!", "¡Va una, al suelo!"],
	&"humo": ["¡Humo fuera!", "¡Muévanse con el humo!"],
	&"casa": ["Casa limpia.", "Aquí ya no vive nadie.", "Despejado. Dejaron la mesa puesta.", "Hay muertos en la cocina."],
	&"baja_enemiga": ["Uno menos.", "Ya no se mueve.", "Cayó.", "Era un chamaco.", "Todavía grita."],
	&"blindado": ["¡Blindado! ¡Al suelo!", "¡Se oyen orugas!"],
	&"dron": ["¡Dron! ¡Nadie se mueva!", "¿Oyen el zumbido?", "¡Nos está viendo!"],
	&"aire": ["¡Aire! ¡A cubierto!", "¡Viene del cielo!"],
	&"cubranme": ["¡Cúbranme!", "¡Quítenmelo de encima!", "¡No puedo salir de aquí, cúbranme!"],
	&"te_cubro": ["¡Te cubro!", "¡Ya lo tengo, quédate abajo!", "¡Aguanta, le tiro yo!", "¡Agáchate, va!"],
	&"enterado": ["¡Lo veo!", "¡Enterado!", "¡Cubran ese lado!", "¡Pégate al muro!"],
	&"rendido": ["¡Se rinde, no tiren!", "¡Las manos, que se vean!"],
	&"ascenso": ["El anterior ya no está.", "Nadie más quería el puesto.", "A la orden."],
	&"calma": ["Huele a quemado.", "Tres días sin dormir.", "Ya no siento los pies.", "Apaga eso, nos ven.", "¿Cuántos quedamos?",
		"Mi jefa cree que manejo un camión.", "Cuando se calla es peor.", "Otra vez esos perros.", "Cuiden el agua.", "Ayer aquí éramos más."],
}
const CUANTOS: Array[String] = ["alguien", "uno", "dos", "tres", "cuatro", "cinco"]


## Lo que grita el que los descubrió: por dónde y cuántos.
static func contacto(hacia: Vector2, cuantos: int, blindado: bool) -> String:
	var por := Radio.rumbo(hacia)
	if blindado:
		return "¡Blindado al %s!" % por
	if cuantos < CUANTOS.size():
		return ["¡Contacto al %s, %s!", "¡Al %s, veo %s!"][cuantos % 2] % [por, CUANTOS[maxi(cuantos, 0)]]
	return "¡Al %s, son como %d!" % [por, roundi(cuantos / 5.0) * 5] if cuantos < 13 else "¡Al %s! ¡Vienen un montón!" % por
