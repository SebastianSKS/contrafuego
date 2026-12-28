shader_type spatial;
render_mode cull_disabled;
// Una bandera. La tela sale de x = 0 y se extiende hacia -X; mientras más lejos del asta, más
// se mece. "tinte" pinta la que es de un solo color.

uniform vec4 tinte : source_color = vec4(1.0);
// Metros que se mece la punta, y qué tan largo es el pliegue.
uniform float vuelo = 0.17;

varying float pliegue;

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	float lejos = abs(VERTEX.x);
	// Cada bandera, a su paso.
	float turno = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z * 2.3;
	float ola = lejos * 5.2 - TIME * 6.5 + turno + VERTEX.y * 1.1;
	float rafaga = 0.7 + 0.3 * sin(TIME * 0.9 + turno);
	float suelta = smoothstep(0.0, 0.9, lejos) * vuelo * rafaga;
	VERTEX.z += sin(ola) * suelta;
	VERTEX.y -= lejos * lejos * 0.16 * (1.35 - rafaga) - cos(ola * 0.5) * suelta * 0.25;
	pliegue = cos(ola) * suelta;
	NORMAL = normalize(vec3(-pliegue * 5.2, 0.0, 1.0));
}

void fragment() {
	ALBEDO = a_lineal(COLOR.rgb) * tinte.rgb * (0.86 + 1.6 * pliegue);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = ALBEDO * 0.35;
}
