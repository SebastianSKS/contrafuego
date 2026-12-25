shader_type spatial;
// Pinta el suelo a partir de una imagen con un píxel por celda.
// RGB = color del terreno, A = 0 donde hay agua.

uniform sampler2D terreno : source_color, filter_linear, repeat_disable;
uniform vec2 tamano;
uniform vec3 color_afuera : source_color;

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
	vec4 celda = texture(terreno, (lugar + desvio * 0.9) / tamano);
	float mancha = ruido(lugar * 0.22) * 0.6 + ruido(lugar * 1.7) * 0.4;
	vec3 color = celda.rgb * mix(0.86, 1.12, mancha);
	float agua = smoothstep(0.55, 0.45, celda.a);
	float orilla = smoothstep(0.85, 0.55, celda.a) * (1.0 - agua);
	color = mix(color, color * 0.72, orilla);
	float ola = ruido(lugar * 0.9 + vec2(TIME * 0.35, TIME * 0.2))
		* ruido(lugar * 1.6 - vec2(TIME * 0.25, 0.0));
	color = mix(color, vec3(0.05, 0.17, 0.21) + ola * vec3(0.05, 0.10, 0.11), agua);
	// Fuera del mapa el terreno se apaga, para que se vea dónde termina.
	vec2 fuera = max(max(-lugar, lugar - tamano), vec2(0.0));
	color = mix(color, color_afuera, step(0.001, fuera.x + fuera.y));
	ALBEDO = color;
	ROUGHNESS = mix(1.0, 0.35, agua);
	SPECULAR = 0.3;
}
