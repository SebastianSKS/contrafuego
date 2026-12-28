shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Lo que deja una herida en el suelo: crece desde el centro, brilla fresco y al secarse se pone café.
// La hoja la hace herramientas/blender/efectos.py.

uniform sampler2D hoja : filter_linear_mipmap, repeat_disable;
// Segundos de juego. Lo lleva Manchas, para que en pausa no siga creciendo.
uniform float reloj = 0.0;
global uniform float mojado;

// Cuál dibujo, cuándo empezó, cuánto tarda en llenarse y hasta dónde llega.
varying flat vec4 cual;

void vertex() {
	cual = INSTANCE_CUSTOM;
	UV = (UV + vec2(mod(cual.x, 4.0), floor(cual.x / 4.0))) / 4.0;
}

void fragment() {
	vec3 t = texture(hoja, UV).rgb;
	float edad = max(reloj - cual.y, 0.0);
	float avance = cual.w * (cual.z > 0.0 ? 1.0 - exp(-3.2 * edad / cual.z) : 1.0);
	float seca = smoothstep(25.0, 170.0, edad);
	float tapa = smoothstep(avance + 0.02, avance - 0.05, t.r);
	ALBEDO = mix(vec3(0.115, 0.0052, 0.0045), vec3(0.040, 0.0125, 0.0085), seca) * mix(1.35, 0.5, t.g);
	ROUGHNESS = mix(0.13, 0.75, seca * (1.0 - 0.5 * mojado));
	SPECULAR = 0.5;
	ALPHA = tapa * mix(0.95, 0.8, seca) * mix(0.72, 1.0, smoothstep(0.0, 0.5, t.g));
}
