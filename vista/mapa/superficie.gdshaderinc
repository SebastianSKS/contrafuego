// Casas, muros, árboles y edificios: color por vértice más el desgaste de la guerra.
// La textura se pone según el lugar en el mundo, así no se repite igual en cada pieza.
// COLOR.a = 0 marca una pared encalada, que se descascara.
// UV.x arriba de 2 marca un anuncio: va con la hoja de arte/anuncios/.

uniform sampler2D desgaste : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D anuncios : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tinte : source_color = vec4(1.0);
// De 0 a 1: hollín y boquetes de un edificio golpeado.
uniform float dano = 0.0;
// Cuánto le queda de su color a la pintura: el sol, la lluvia y el humo se la comieron.
uniform float viveza = 0.42;
// 1 en los mapas nevados. Lo pone Invierno.
global uniform float nieve;
// De 0 a 1: qué tan mojado está todo. Lo pone Ambiente.
global uniform float mojado;
#ifdef ABIERTA
// Metros del suelo hasta los que va la obra: arriba de ahí no se dibuja nada.
uniform float corte = 1000.0;
// Con más daño que este, las manchas ya no crecen: se abren hoyos.
const float MANCHADO = 0.36;
// Metros entre un hoyo posible y otro.
const float ENTRE_HOYOS = 1.9;
#endif
const vec3 POLVO = vec3(0.25, 0.225, 0.185);
const vec3 LODO = vec3(0.085, 0.07, 0.054);

varying vec3 lugar;
varying vec3 cara;
// Cuánto mira hacia arriba de verdad, aunque la pieza esté estirada como los techos.
varying float tendido;

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

// Una pared sin aplanar: hiladas de tabique con su mezcla.
vec3 tabique(vec2 plano) {
	vec2 hilada = vec2(plano.x / 0.28 + 0.5 * step(0.5, fract(plano.y / 0.28)), plano.y / 0.14);
	vec2 junta = abs(fract(hilada) - 0.5);
	float mezcla = max(smoothstep(0.42, 0.48, junta.x), smoothstep(0.36, 0.46, junta.y));
	float cual = fract(sin(dot(floor(hilada), vec2(12.99, 78.23))) * 437.5);
	return mix(vec3(0.195, 0.10, 0.072) * (0.7 + 0.6 * cual), vec3(0.23, 0.215, 0.19), mezcla);
}

#ifdef ABIERTA
// Metros a la orilla del hoyo más cercano; negativo, dentro. Crecen con el daño, unos antes que otros.
float hoyo(vec2 plano, float ruido) {
	vec2 cuadro = floor(plano / ENTRE_HOYOS);
	float cerca = 9.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 este = cuadro + vec2(float(x), float(y));
			vec3 azar = fract(sin(vec3(dot(este, vec2(127.1, 311.7)), dot(este, vec2(269.5, 183.3)), dot(este, vec2(419.2, 371.9)))) * 43758.5);
			float radio = (dano - 0.24 - azar.z * 0.62) * 1.5;
			if (radio > 0.0) {
				cerca = min(cerca, distance(plano, (este + 0.2 + azar.xy * 0.6) * ENTRE_HOYOS) - min(radio, 0.8));
			}
		}
	}
	return cerca + (ruido - 0.5) * 0.7;
}
#endif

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
#ifdef ABIERTA
	// La orilla sube por escalones, de tabique en tabique.
	float orilla_obra = corte + floor(fract(sin(floor(plano.x / 0.42) * 12.99) * 437.5) * 4.0) * 0.14;
	if (lugar.y > orilla_obra) {
		discard;
	}
#endif
	vec3 d = texture(desgaste, plano / 6.0).rgb;
	float grano = texture(desgaste, plano / 1.7 + 0.37).r;
	vec3 color = a_lineal(COLOR.rgb);
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	if (UV.x > 1.5) {
		color = textureGrad(anuncios, UV - vec2(2.0, 0.0), dx, dy).rgb;
	}
	float gris = dot(color, vec3(0.30, 0.56, 0.14));
	color = mix(gris * vec3(1.0, 0.975, 0.925), color, viveza) * 0.88;
	float bajo = pared * smoothstep(1.7, 0.0, lugar.y + (d.g - 0.5) * 1.6);

	if (COLOR.a < 0.5 && pared > 0.5) {
		// Primero se cae la pintura y luego el aplanado, hasta ver el ladrillo.
		float falta = texture(desgaste, plano / 6.0, 2.5).g + bajo * 0.1 + (d.g - 0.5) * 0.06;
		vec3 aplanado = vec3(0.30, 0.285, 0.26) * (0.8 + 0.35 * grano);
		color = mix(color, aplanado, smoothstep(0.76, 0.775, falta));
		// La orilla de lo que se cayó proyecta una sombra delgada.
		color *= 1.0 - 0.45 * smoothstep(0.025, 0.0, abs(falta - 0.895));
		color = mix(color, tabique(plano) * (0.75 + 0.4 * grano), smoothstep(0.89, 0.90, falta));
	}
#ifdef ABIERTA
	// Lo recién levantado todavía no se aplana ni se pinta.
	color = mix(color, tabique(plano) * 1.35, pared * smoothstep(1.15, 0.95, orilla_obra - lugar.y + (d.g - 0.5) * 0.7));
	// Lo que quedará bajo techo es firme de concreto.
	if (corte < 100.0 && cara.y > 0.7 && lugar.y < 2.1) {
		color = vec3(0.27, 0.25, 0.22);
	}
#endif
	color *= mix(0.72, 1.2, grano) * mix(1.12, 0.84, d.g);
	color *= 1.0 - pared * 0.62 * d.b;
	// Humo viejo que subió por la fachada, en columnas.
	float humo = pared * smoothstep(0.60, 0.92, texture(desgaste, vec2(plano.x / 5.3, plano.y / 34.0) + 0.23).g);
	color = mix(color, color * 0.30, humo * 0.8);
	// Charcos secos y tizne en las azoteas.
	float arriba = smoothstep(0.7, 1.0, cara.y);
	color *= 1.0 - arriba * 0.5 * smoothstep(0.55, 0.95, texture(desgaste, plano / 13.0 + 0.2).g);
	color = mix(color, LODO * (0.7 + 0.8 * grano), 0.6 * bajo);
	color = mix(color, POLVO, 0.25 * arriba * smoothstep(0.3, 0.9, d.g));
	if (dano > 0.0) {
		float mancha = texture(desgaste, plano / 9.0 + 0.61).g * 0.6 + grano * 0.4;
#ifdef ABIERTA
		float limite = 1.0 - min(dano, MANCHADO) * 0.58;
#else
		float limite = 1.0 - dano * 0.58;
#endif
		// Hollín alrededor, luego el tabique al aire y en medio, el hoyo.
		color = mix(color, color * 0.3 + 0.004, smoothstep(limite - 0.22, limite, mancha));
		float orilla = smoothstep(limite + 0.03, limite + 0.06, mancha);
		color = mix(color, vec3(0.24, 0.12, 0.08) * (0.5 + 0.8 * grano), orilla * 0.8);
		color = mix(color, vec3(0.008), smoothstep(limite + 0.09, limite + 0.11, mancha));
#ifdef ABIERTA
		float orilla_hoyo = hoyo(plano, grano * 0.45 + d.g * 0.55);
		if (orilla_hoyo < 0.0) {
			discard;
		}
		color = mix(color, color * 0.22 + 0.003, 0.9 * smoothstep(1.1, 0.15, orilla_hoyo));
		color = mix(color, tabique(plano) * (0.45 + 0.7 * grano), smoothstep(0.2, 0.12, orilla_hoyo));
#endif
	}
	if (nieve > 0.5) {
		// Se asienta en lo que mira hacia arriba y se queda algo al pie de las paredes.
		float cubre = smoothstep(0.35, 0.75, tendido + (d.g - 0.5) * 0.35) * smoothstep(1.02, 0.86, d.g * 0.7 + grano * 0.3 + dano * 0.4);
		cubre = max(cubre, pared * smoothstep(0.35, 0.0, lugar.y + (d.g - 0.5) * 0.5) * 0.8);
		color = mix(color, mix(vec3(0.38, 0.41, 0.46), vec3(0.60, 0.62, 0.65), grano), cubre * 0.94);
	}
#ifdef ABIERTA
	// Por dentro, en penumbra.
	if (!FRONT_FACING) {
		color = mix(vec3(0.16, 0.14, 0.12), color, 0.25) * (0.55 + 0.6 * grano);
	}
#endif
	ALBEDO = color * tinte.rgb * (1.0 - 0.24 * mojado * mix(0.6, 1.0, arriba));
	ROUGHNESS = mix(0.95, 0.5, mojado * arriba);
	SPECULAR = mix(0.2, 0.45, mojado * arriba);
}
