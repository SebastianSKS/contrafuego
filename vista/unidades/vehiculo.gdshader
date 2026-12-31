shader_type spatial;
// Lámina de guerra: pintura vieja que se pela en los filos, óxido que escurre y lodo pegado
// abajo. El color llega en cada vértice, ya con la luz de los rincones (ver Figuras); COLOR.a
// baja en los filos limados, que es donde primero se gasta.
render_mode cull_back;
// Deja un 1 en la plantilla donde se ve: ver tapado.gdshader.
stencil_mode write, compare_always, 1;

uniform sampler2D camuflaje : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D superficie : filter_linear_mipmap;
// R pintura que salta, G mugre, B lo que escurre, A salpicaduras: ver texturas.py.
uniform sampler2D lamina : filter_linear_mipmap, repeat_enable;
uniform vec4 tinte : source_color = vec4(1.0);
// 1 en los mapas nevados. Lo pone Invierno.
global uniform float nieve;
// De 0 a 1: qué tan mojado está todo. Lo pone Ambiente.
global uniform float mojado;

const vec3 LODO = vec3(0.070, 0.050, 0.032);
const vec3 LODO_HELADO = vec3(0.15, 0.14, 0.13);
const vec3 OXIDO = vec3(0.105, 0.040, 0.016);
const vec3 POLVO = vec3(0.17, 0.145, 0.11);

varying vec3 lugar;
varying vec3 cara;
varying float alto;

void vertex() {
	lugar = VERTEX;
	cara = NORMAL;
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
}

// El mismo dibujo por los tres lados, sin que se estire en ninguno.
vec4 mancha(float por_metro) {
	// Donde se juntan dos caras opuestas, la dirección puede salir en cero.
	vec3 peso = pow(abs(normalize(cara + vec3(0.0, 0.001, 0.0))) + 0.001, vec3(4.0));
	peso /= peso.x + peso.y + peso.z;
	return texture(lamina, lugar.zy * por_metro) * peso.x + texture(lamina, lugar.zx * por_metro) * peso.y
		+ texture(lamina, lugar.xy * por_metro) * peso.z;
}

void fragment() {
	vec4 grande = mancha(0.24);
	vec4 chica = mancha(0.71);
	vec4 materia = texture(superficie, UV);
	// En la orilla de una cara, el suavizado puede dar un color apenas menor que cero.
	vec3 color = max(COLOR.rgb, vec3(0.0)) * texture(camuflaje, UV).rgb * tinte.rgb;
	float claro = dot(color, vec3(0.3, 0.6, 0.1));
	float filo = clamp((1.0 - COLOR.a) * 1.7, 0.0, 1.0);
	vec3 arriba = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float parado = 1.0 - smoothstep(0.35, 0.75, abs(arriba.y));
	// Sol, polvo y mugre: ningún panel queda del mismo tono.
	color *= mix(0.62, 1.30, grande.g * 0.6 + chica.g * 0.4);
	color = mix(color, POLVO, smoothstep(0.35, 1.0, arriba.y) * mix(0.08, 0.38, grande.g) * (1.0 - mojado));
	// Lo que escurre: óxido y mugre en rayas.
	vec2 plano = abs(cara.x) > abs(cara.z) ? lugar.zy : lugar.xy;
	float raya = texture(lamina, vec2(plano.x * 0.62, plano.y * 0.31)).b;
	color = mix(color, OXIDO * (0.45 + claro * 4.0), parado * 0.55 * smoothstep(0.15, 0.6, raya) * step(materia.b, 0.5) * materia.r);
	// En los filos la pintura se aclara; donde de plano saltó, se ve el fierro oxidado. La madera,
	// la lona y el hule (materia.r en cero) nada más se raspan.
	color = mix(color, color * 1.7 + 0.010, filo * smoothstep(0.35, 0.65, chica.r) * mix(0.5, 1.0, materia.r));
	float saltado = smoothstep(0.80, 0.86, chica.r * 0.7 + grande.r * 0.3 + filo * 0.20) * materia.r;
	color = mix(color, mix(OXIDO, vec3(0.045, 0.042, 0.040), step(0.5, chica.g)) * (0.6 + claro * 3.0), saltado * 0.85);
	// Lodo que salpica desde el suelo: masa abajo y gotas más arriba.
	float nivel = alto + (grande.g - 0.5) * 0.9 + (chica.r - 0.5) * 0.35;
	float lodo = max(smoothstep(0.80, 0.30, nivel), chica.a * smoothstep(1.7, 0.6, nivel));
	color = mix(color, mix(LODO, LODO_HELADO, nieve) * mix(0.65, 1.3, chica.g), lodo * 0.88);
	// Escarcha en lo que mira al cielo.
	color = mix(color, vec3(0.62, 0.65, 0.69), nieve * smoothstep(0.7, 0.95, arriba.y) * smoothstep(0.42, 0.62, grande.g * 0.6 + chica.r * 0.4) * 0.55);
	float agua = mojado * (1.0 - lodo * 0.6);
	ALBEDO = color * mix(1.0, 0.68, agua);
	ROUGHNESS = mix(mix(clamp(materia.g, 0.0, 1.0), 0.95, max(lodo, saltado * 0.6)), 0.34, agua * 0.6);
	METALLIC = materia.b * (1.0 - max(lodo, saltado));
	SPECULAR = 0.4;
}
