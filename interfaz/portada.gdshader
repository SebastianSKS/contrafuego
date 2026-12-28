shader_type canvas_item;
// La portada del menú: la foto se acerca muy despacio, lo de adelante se mueve más que lo del
// fondo, el humo de atrás pasa y lo que arde parpadea. A la izquierda se apaga para leer encima.

// Negro es cerca y blanco, lejos: la hace herramientas/iconos/portada.gd.
uniform sampler2D lejos : filter_linear;
// Con un panel abierto, la foto se queda atrás.
uniform float apagada : hint_range(0.0, 1.0) = 0.0;

float azar(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float ruido(vec2 p) {
	vec2 celda = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(celda), azar(celda + vec2(1.0, 0.0)), f.x), mix(azar(celda + vec2(0.0, 1.0)), azar(celda + vec2(1.0, 1.0)), f.x), f.y);
}

float nubes(vec2 p) {
	float suma = 0.0;
	float peso = 0.5;
	for (int i = 0; i < 5; i++) {
		suma += ruido(p) * peso;
		p = p * 2.03 + 17.7;
		peso *= 0.5;
	}
	return suma;
}

void fragment() {
	vec2 centro = UV - 0.5;
	float hondo = texture(lejos, centro * 0.94 + 0.5).r;
	vec2 paseo = vec2(sin(TIME * 0.09), cos(TIME * 0.067) * 0.4) * 0.011;
	float acerca = 0.94 + 0.02 * cos(TIME * 0.05) - 0.022 * (1.0 - hondo) * (0.5 - 0.5 * cos(TIME * 0.05));
	vec2 p = centro * acerca + 0.5 + paseo * (1.0 - hondo);
	vec3 color = texture(TEXTURE, p).rgb;
	float d = texture(lejos, p).r;
	// Dos capas de humo a distinto paso; solo se ven lejos.
	float humo = nubes(p * vec2(3.0, 4.6) + vec2(-0.055, 0.018) * TIME) * 0.6 + nubes(p * vec2(6.4, 9.0) + vec2(-0.12, 0.05) * TIME + 9.0) * 0.4;
	color = mix(color, vec3(0.30, 0.292, 0.28), smoothstep(0.36, 0.68, humo) * smoothstep(0.015, 0.6, d) * 0.72);
	// Lo naranja es lumbre.
	float lumbre = smoothstep(0.10, 0.34, color.r - color.b) * smoothstep(0.45, 0.8, color.r);
	color *= 1.0 + lumbre * (ruido(vec2(TIME * 7.0, p.x * 40.0)) - 0.45) * 0.7;
	color *= mix(0.22, 1.0, smoothstep(0.0, 0.62, SCREEN_UV.x + (SCREEN_UV.y - 0.5) * 0.14));
	color *= mix(1.0, 0.34, apagada);
	vec2 borde = (SCREEN_UV - 0.5) * vec2(1.0, 0.9);
	color *= 1.0 - smoothstep(0.14, 0.5, dot(borde, borde)) * 0.55;
	COLOR = vec4(color, 1.0);
}
