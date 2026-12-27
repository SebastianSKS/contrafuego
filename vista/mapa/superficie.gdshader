shader_type spatial;
render_mode cull_disabled;
// Casas, muros, árboles y edificios: color por vértice más el desgaste de la guerra.
// La textura se pone según el lugar en el mundo, así no se repite igual en cada pieza.
// COLOR.a = 0 marca una pared encalada, que se descascara.
// UV.x arriba de 2 marca un anuncio: va con la hoja de arte/anuncios/.

uniform sampler2D desgaste : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D anuncios : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tinte : source_color = vec4(1.0);
// De 0 a 1: hollín y boquetes de un edificio golpeado.
uniform float dano = 0.0;
// 1 en los mapas nevados. Lo pone Invierno.
global uniform float nieve;
const vec3 POLVO = vec3(0.36, 0.29, 0.20);
const vec3 LODO = vec3(0.13, 0.10, 0.07);

varying vec3 lugar;
varying vec3 cara;
// Cuánto mira hacia arriba de verdad, aunque la pieza esté estirada como los techos.
varying float tendido;

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	lugar = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cara = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	mat3 m = mat3(MODEL_MATRIX);
	tendido = normalize(m * (NORMAL / vec3(dot(m[0], m[0]), dot(m[1], m[1]), dot(m[2], m[2])))).y;
}

void fragment() {
	vec3 n = abs(cara);
	vec2 plano = n.y > 0.65 ? lugar.xz : (n.x > n.z ? vec2(lugar.z, -lugar.y) : vec2(lugar.x, -lugar.y));
	float pared = 1.0 - smoothstep(0.45, 0.75, n.y);
	vec3 d = texture(desgaste, plano / 6.0).rgb;
	float grano = texture(desgaste, plano / 1.7 + 0.37).r;
	vec3 color = a_lineal(COLOR.rgb);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	if (UV.x > 1.5) {
		color = textureGrad(anuncios, UV - vec2(2.0, 0.0), dx, dy).rgb;
	}
	float bajo = pared * smoothstep(1.7, 0.0, lugar.y + (d.g - 0.5) * 1.6);

	if (COLOR.a < 0.5 && pared > 0.5) {
		// Primero se cae la pintura y luego el aplanado, hasta ver el ladrillo.
		float falta = texture(desgaste, plano / 6.0, 2.5).g + bajo * 0.1 + (d.g - 0.5) * 0.06;
		vec3 aplanado = vec3(0.40, 0.36, 0.30) * (0.8 + 0.35 * grano);
		vec2 hilada = vec2(plano.x / 0.28 + 0.5 * step(0.5, fract(plano.y / 0.28)), plano.y / 0.14);
		vec2 junta = abs(fract(hilada) - 0.5);
		float mezcla = max(smoothstep(0.42, 0.48, junta.x), smoothstep(0.36, 0.46, junta.y));
		float cual = fract(sin(dot(floor(hilada), vec2(12.99, 78.23))) * 437.5);
		vec3 ladrillo = mix(vec3(0.27, 0.115, 0.07) * (0.7 + 0.6 * cual), vec3(0.30, 0.27, 0.23), mezcla);
		color = mix(color, aplanado, smoothstep(0.80, 0.815, falta));
		// La orilla de lo que se cayó proyecta una sombra delgada.
		color *= 1.0 - 0.45 * smoothstep(0.025, 0.0, abs(falta - 0.925));
		color = mix(color, ladrillo * (0.75 + 0.4 * grano), smoothstep(0.92, 0.93, falta));
	}
	color *= mix(0.72, 1.2, grano) * mix(1.12, 0.84, d.g);
	color *= 1.0 - pared * 0.5 * d.b;
	// Charcos secos y tizne en las azoteas.
	float arriba = smoothstep(0.7, 1.0, cara.y);
	color *= 1.0 - arriba * 0.5 * smoothstep(0.55, 0.95, texture(desgaste, plano / 13.0 + 0.2).g);
	color = mix(color, LODO * (0.7 + 0.8 * grano), 0.6 * bajo);
	color = mix(color, POLVO, 0.25 * arriba * smoothstep(0.3, 0.9, d.g));
	if (dano > 0.0) {
		float mancha = texture(desgaste, plano / 9.0 + 0.61).g * 0.6 + grano * 0.4;
		float limite = 1.0 - dano * 0.58;
		// Hollín alrededor, luego el tabique al aire y en medio, el hoyo.
		color = mix(color, color * 0.3 + 0.004, smoothstep(limite - 0.22, limite, mancha));
		float orilla = smoothstep(limite + 0.03, limite + 0.06, mancha);
		color = mix(color, vec3(0.24, 0.12, 0.08) * (0.5 + 0.8 * grano), orilla * 0.8);
		color = mix(color, vec3(0.008), smoothstep(limite + 0.09, limite + 0.11, mancha));
	}
	if (nieve > 0.5) {
		// Se asienta en lo que mira hacia arriba y se queda algo al pie de las paredes.
		float cubre = smoothstep(0.35, 0.75, tendido + (d.g - 0.5) * 0.35) * smoothstep(1.02, 0.86, d.g * 0.7 + grano * 0.3 + dano * 0.4);
		cubre = max(cubre, pared * smoothstep(0.35, 0.0, lugar.y + (d.g - 0.5) * 0.5) * 0.8);
		color = mix(color, mix(vec3(0.52, 0.57, 0.66), vec3(0.74, 0.77, 0.82), grano), cubre * 0.94);
	}
	ALBEDO = color * tinte.rgb;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
