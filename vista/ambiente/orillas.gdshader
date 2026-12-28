shader_type canvas_item;
// Va sobre la imagen y debajo de los paneles: oscurece las orillas y le pone grano de película.

uniform float orilla = 0.34;
uniform float grano = 0.06;

float azar(uvec2 p) {
	uvec2 q = p * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	return float(n >> 8u) / 16777215.0;
}

void fragment() {
	vec2 lejos = (UV - 0.5) * vec2(1.0, 0.92);
	float sombra = smoothstep(0.12, 0.52, dot(lejos, lejos)) * orilla;
	float suerte = azar(uvec2(FRAGCOORD.xy) + uvec2(uint(fract(TIME * 0.37) * 9000.0)) * uvec2(17u, 29u)) * 2.0 - 1.0;
	float mota = suerte * suerte * grano;
	float alfa = 1.0 - (1.0 - sombra) * (1.0 - mota);
	COLOR = vec4(vec3(step(0.0, suerte) * mota * 0.75 * (1.0 - sombra) / max(alfa, 0.0001)), alfa);
}
