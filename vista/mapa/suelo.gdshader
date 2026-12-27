shader_type spatial;
// Pinta el suelo a partir de una imagen con un píxel por celda:
// R tierra, G pasto, B cemento, R y B juntos las tablas del puente, G y B juntos asfalto, A = 0 agua.
// "detalle" trae en esos mismos canales el dibujo fino de cada terreno.

uniform sampler2D terreno : filter_linear, repeat_disable;
uniform sampler2D detalle : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D desgaste : filter_linear_mipmap, repeat_enable;
uniform vec2 tamano;
// 1 si el agua es de mar: azul, y con orillas rectas de muelle.
uniform float mar = 0.0;
// 1 si está nevado: entonces el agua es hielo y "huellas" dice dónde se pisó.
uniform float nevado = 0.0;
uniform sampler2D huellas : filter_linear, repeat_disable, hint_default_black;

varying vec2 lugar;

// Con enteros: la versión habitual con sin() pierde precisión y deja parches cuadrados.
float azar(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 100000) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	return float(n >> 8u) / 16777215.0;
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x),
		mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Mueve un poco cada muestra para que los bordes no se vean cuadrados.
	vec2 desvio = vec2(ruido(lugar * 1.3), ruido(lugar * 1.3 + 40.0)) - 0.5;
	desvio += (vec2(ruido(lugar * 5.0), ruido(lugar * 5.0 + 9.0)) - 0.5) * 0.45;
	vec4 celda = texture(terreno, (lugar + desvio * mix(0.9, 0.3, mar)) / tamano);
	vec3 fino = texture(detalle, lugar / 8.0).rgb;
	// Manchas de distinto tamaño: sin ellas se nota la repetición.
	float grande = texture(desgaste, lugar / 71.0).g;
	float media = texture(desgaste, lugar.yx / 19.0 + 0.3).g;
	float mancha = grande * 0.6 + media * 0.4;

	vec3 tierra = mix(vec3(0.30, 0.205, 0.12), vec3(0.47, 0.35, 0.22), media) * fino.r * 2.0;
	vec3 pasto = mix(vec3(0.17, 0.165, 0.07), vec3(0.37, 0.30, 0.14), mancha) * (0.35 + fino.g * 1.7);
	vec3 cemento = mix(vec3(0.25, 0.225, 0.19), vec3(0.36, 0.33, 0.28), media) * fino.b * 1.8;
	// Donde el pasto ralea asoma la tierra, y del camino sale polvo hacia los lados.
	float pelon = max(smoothstep(0.62, 0.8, mancha), smoothstep(0.05, 0.6, celda.r + (media - 0.5) * 0.5));
	vec3 color = mix(pasto, tierra * 0.92, pelon);
	color = mix(color, cemento, smoothstep(0.35, 0.65, celda.b + (fino.g - 0.4) * 0.3));
	float puente = smoothstep(0.7, 0.8, min(celda.r, celda.b));
	float tabla = lugar.x / 0.42;
	vec3 madera = vec3(0.23, 0.155, 0.09) * (0.65 + 0.7 * azar(vec2(floor(tabla), 3.0)))
		* (0.7 + 0.6 * texture(desgaste, lugar.yx * vec2(0.03, 0.5)).r) * smoothstep(0.0, 0.09, abs(fract(tabla) - 0.5) * -1.0 + 0.5);
	color = mix(color, madera, puente);

	// Asfalto gastado: gris oscuro, con parches y grietas claras.
	float calle = smoothstep(0.68, 0.8, min(celda.g, celda.b));
	vec3 asfalto = mix(vec3(0.105, 0.105, 0.105), vec3(0.185, 0.175, 0.16), media) * (0.55 + fino.b * 0.95);
	asfalto = mix(asfalto, tierra * 0.8, smoothstep(0.66, 0.85, grande * 0.5 + fino.g * 0.55));
	color = mix(color, asfalto, calle);

	// Agua turbia de río crecido, con la orilla mojada.
	float agua = smoothstep(0.55, 0.45, celda.a);
	float orilla = smoothstep(0.98, 0.55, celda.a) * (1.0 - agua);
	color = mix(color, tierra * vec3(0.42, 0.40, 0.38), orilla * 0.85 * (1.0 - mar));
	float hondo = smoothstep(0.5, 0.0, celda.a);
	float ola = ruido(lugar * 1.1 + vec2(TIME * 0.15, TIME * 0.5)) * ruido(lugar * 2.6 - vec2(TIME * 0.2, TIME * -0.35));
	color = mix(color, mix(mix(vec3(0.17, 0.135, 0.075), vec3(0.055, 0.065, 0.045), hondo),
		mix(vec3(0.05, 0.10, 0.105), vec3(0.022, 0.062, 0.078), smoothstep(0.3, 0.75, grande * 0.6 + media * 0.4)), mar) + ola * vec3(0.05, 0.05, 0.04), agua);

	if (nevado > 0.5) {
		vec3 nieve = mix(vec3(0.50, 0.55, 0.64), vec3(0.72, 0.75, 0.80), smoothstep(0.25, 0.75, mancha)) * (0.86 + fino.g * 0.28);
		// En caminos, calles y tablas queda a parches, y se rompe donde asoman las piedras.
		float firme = max(max(smoothstep(0.3, 0.7, celda.r), smoothstep(0.4, 0.7, celda.b) * 0.8), max(calle, puente));
		float cubre = mix(0.97, smoothstep(0.42, 0.72, media * 0.75 + fino.r * 0.3) * 0.75, firme);
		cubre *= 1.0 - smoothstep(0.72, 0.86, mancha + fino.g * 0.12) * 0.35;
		float pisada = texture(huellas, lugar / tamano).r;
		vec3 hollada = mix(nieve * 0.62, color, 0.45);
		color = mix(color, mix(nieve, hollada, pisada), cubre * (1.0 - agua));
		// Hielo: gris azulado, con grietas claras y nieve que el viento amontona.
		float grieta = smoothstep(0.035, 0.0, abs(texture(desgaste, lugar / 17.0).g - 0.5)) + smoothstep(0.02, 0.0, abs(texture(desgaste, lugar.yx / 7.0).g - 0.52)) * 0.5;
		vec3 hielo = mix(vec3(0.20, 0.29, 0.35), vec3(0.33, 0.43, 0.49), media) + grieta * 0.14;
		hielo = mix(hielo, nieve, smoothstep(0.5, 0.68, grande * 0.55 + media * 0.45) * 0.85);
		hielo = mix(hielo, hielo * 0.8, pisada * 0.6);
		color = mix(color, hielo, agua);
	}

	// Fuera del mapa el terreno se apaga poco a poco.
	vec2 fuera = max(max(-lugar, lugar - tamano), vec2(0.0));
	color *= mix(1.0, 0.28, smoothstep(0.0, 6.0, fuera.x + fuera.y));
	ALBEDO = color;
	ROUGHNESS = mix(1.0, 0.22, agua);
	SPECULAR = mix(0.15, 0.5, agua);
}
