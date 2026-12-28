shader_type spatial;
// Un vehículo que ardió: hollín, óxido donde se peló la pintura y ceniza en lo que mira hacia
// arriba. Recién quemado, las rendijas todavía están al rojo.

uniform sampler2D desgaste : filter_linear_mipmap, repeat_enable;
// 1 al estallar y 0 ya frío.
instance uniform float al_rojo : hint_range(0.0, 1.0) = 0.0;

varying vec3 lugar;
varying vec3 cara;

const vec3 HOLLIN = vec3(0.022, 0.020, 0.019);
const vec3 OXIDO = vec3(0.17, 0.062, 0.022);
const vec3 OXIDO_CLARO = vec3(0.29, 0.125, 0.05);
const vec3 CENIZA = vec3(0.25, 0.235, 0.22);

void vertex() {
	lugar = VERTEX;
	cara = NORMAL;
}

// El mismo dibujo por los tres lados, sin que se estire en ninguno.
vec3 mancha(float por_metro) {
	// Donde se juntan dos caras opuestas, la dirección puede salir en cero.
	vec3 peso = pow(abs(normalize(cara + vec3(0.0, 0.001, 0.0))) + 0.001, vec3(4.0));
	peso /= peso.x + peso.y + peso.z;
	return texture(desgaste, lugar.zy * por_metro).rgb * peso.x + texture(desgaste, lugar.xz * por_metro).rgb * peso.y
		+ texture(desgaste, lugar.xy * por_metro).rgb * peso.z;
}

void fragment() {
	vec3 grande = mancha(0.31);
	vec3 chica = mancha(1.3);
	// De la pintura solo queda lo claro y lo oscuro, casi negros.
	// En la orilla de una cara, el suavizado puede dar un color apenas menor que cero.
	float tono = dot(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), vec3(0.3, 0.6, 0.1));
	vec3 color = HOLLIN + vec3(0.10, 0.092, 0.08) * tono;
	float pelado = smoothstep(0.46, 0.60, grande.r * 0.75 + chica.g * 0.25);
	color = mix(color, mix(OXIDO, OXIDO_CLARO, smoothstep(0.4, 0.75, chica.r)) * (0.35 + 1.1 * sqrt(tono)), pelado * 0.9);
	vec3 arriba = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float ceniza = smoothstep(0.55, 0.95, arriba.y) * smoothstep(0.38, 0.62, grande.g * 0.6 + chica.r * 0.4);
	ALBEDO = mix(color, CENIZA * (0.5 + 0.8 * sqrt(tono)), ceniza * 0.6);
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	SPECULAR = 0.25;
	EMISSION = vec3(0.9, 0.13, 0.01) * smoothstep(0.5, 0.95, grande.b) * al_rojo;
}
