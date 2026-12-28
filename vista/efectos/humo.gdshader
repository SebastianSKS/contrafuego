shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Una bocanada que siempre mira a la cámara. COLOR es su tono, en sRGB. La hoja sale de
// herramientas/blender/efectos.py: R luz, G grueso, B ruido, A espeso.
// INSTANCE_CUSTOM: x cuál de los dieciséis dibujos (16 o más es una llama), y giro, z qué tan
// caliente está y w qué parte de su vida lleva.

uniform sampler2D hoja : filter_linear_mipmap, repeat_disable;

varying flat vec4 datos;
varying flat float llama;
varying vec2 cuadro;

void vertex() {
	datos = INSTANCE_CUSTOM;
	llama = step(15.5, datos.x);
	datos.x -= 16.0 * llama;
	float tamano = length(MODEL_MATRIX[0].xyz);
	float s = sin(datos.y), c = cos(datos.y);
	// Una llama crece desde su base y es más alta que ancha.
	vec2 esquina = mix(mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy, vec2(VERTEX.x * 0.75, VERTEX.y * 1.25 + 1.0), llama) * tamano;
	vec3 centro = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[2].xyz * tamano * mix(1.0, 0.4, llama);
	vec3 punto = centro + INV_VIEW_MATRIX[0].xyz * esquina.x + INV_VIEW_MATRIX[1].xyz * esquina.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = punto;
	cuadro = UV;
}

vec2 en_la_hoja(vec2 donde, float cual) {
	return (donde + vec2(mod(cual, 4.0), floor(cual / 4.0))) * 0.25;
}

// Del rojo apagado al blanco. Arriba de 1 brilla.
vec3 brasa(float t) {
	vec3 tono = mix(vec3(0.07, 0.008, 0.002), vec3(0.80, 0.11, 0.012), smoothstep(0.0, 0.35, t));
	tono = mix(tono, vec3(1.9, 0.62, 0.08), smoothstep(0.3, 0.65, t));
	return mix(tono, vec3(2.5, 1.5, 0.48), smoothstep(0.62, 1.15, t));
}

void fragment() {
	float edad = datos.w;
	if (llama > 0.5) {
		float alto = 1.0 - cuadro.y;
		// El ruido sube por la llama y la deshilacha en la punta.
		float lame = textureLod(hoja, en_la_hoja(fract(vec2(cuadro.x * 0.55 + datos.y, cuadro.y * 0.5 + edad * 0.9 + datos.y)) * 0.98 + 0.01, datos.x), 0.0).b;
		float fino = textureLod(hoja, en_la_hoja(fract(vec2(cuadro.x * 0.9 - datos.y, cuadro.y * 0.8 + edad * 1.7)) * 0.98 + 0.01, mod(datos.x + 5.0, 16.0)), 0.0).b;
		float orilla = abs(cuadro.x - 0.5 + (lame - 0.5) * 0.42 * alto) / mix(0.40, 0.07, alto);
		float arde = (1.0 - orilla) * smoothstep(0.0, 0.14, alto) + (fino - 0.5) * 0.7 - alto * 0.35;
		arde -= smoothstep(0.55, 1.0, edad) * 1.1;
		ALBEDO = brasa(clamp(arde * 1.25 + 0.12, 0.0, 1.0)) * COLOR.rgb;
		ALPHA = smoothstep(0.02, 0.3, arde) * COLOR.a;
	} else {
		vec4 p = texture(hoja, en_la_hoja(cuadro, datos.x));
		// Se deshace por donde es más delgada, no toda a la vez.
		float corte = edad * edad * 1.1;
		float resto = smoothstep(corte - 0.32, corte + 0.32, p.b * 0.5 + min(p.g * 1.5, 1.0) * 0.5);
		vec3 humo = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * (0.42 + 0.92 * p.r);
		// Arde más donde es más gruesa, con vetas más frías.
		float calor = datos.z * 1.5 - (1.0 - min(p.g / 0.6, 1.0)) * 0.9 + ((p.r - 0.55) * 0.7 + (p.b - 0.5) * 0.5) * min(datos.z * 3.0, 1.0);
		ALBEDO = mix(humo, brasa(calor), smoothstep(0.0, 0.22, calor));
		ALPHA = p.a * COLOR.a * resto;
	}
}
