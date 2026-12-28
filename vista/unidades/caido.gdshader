shader_type spatial;
// El cuerpo de quien murió: la ropa se empapa desde abajo y alrededor de la herida. A quien lo
// alcanzó el fuego, además, lo deja negro.

uniform sampler2D camuflaje : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float con_sangre = 1.0;
global uniform float mojado;
// Cuánto se ha empapado y qué tan quemado quedó, de 0 a 1.
instance uniform float empapado = 0.0;
instance uniform float quemado = 0.0;

varying vec3 punto;

void vertex() {
	punto = VERTEX;
}

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec3 color = a_lineal(COLOR.rgb) * texture(camuflaje, UV).rgb;
	float gris = dot(color, vec3(0.30, 0.56, 0.14));
	color = mix(vec3(gris), color, 0.72) * 0.7;
	float mota = texture(ruido, punto.xz * 0.9 + punto.y * 0.7).g;
	// Hasta dónde le subió: más donde el ruido lo deja.
	float sube = empapado * con_sangre * (0.10 + 0.30 * mota);
	float mancha = smoothstep(sube, sube - 0.07, punto.y) * smoothstep(0.02, 0.12, empapado);
	float herida = smoothstep(0.66, 0.74, mota + 0.10 * empapado) * empapado * con_sangre;
	// A parches: ni la ropa ni el arma quedan de un solo color.
	mancha = max(mancha * smoothstep(0.30, 0.62, texture(ruido, punto.zx * 1.7 + 0.37).g), herida * 0.9);
	color = mix(color, vec3(0.062, 0.006, 0.005), mancha * 0.88);
	float ceniza = texture(ruido, punto.zx * 2.3).b;
	color = mix(color, vec3(0.017, 0.015, 0.014) * (0.6 + ceniza * 1.6), quemado * 0.94);
	ALBEDO = color;
	ROUGHNESS = mix(mix(0.92, 0.35, mancha * 0.8), 0.97, quemado);
	SPECULAR = 0.35;
}
