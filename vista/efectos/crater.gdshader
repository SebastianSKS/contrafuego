shader_type spatial;
render_mode depth_draw_never, cull_back, shadows_disabled;
// Un hoyo de bomba pintado en el suelo, con relieve: la luz le da como si estuviera hondo. Con el
// piso mojado, el fondo se llena de agua. La hoja, de cuatro dibujos, sale de
// herramientas/blender/texturas.py.

uniform sampler2D hoja : filter_linear_mipmap_anisotropic, repeat_disable;
global uniform float mojado;

varying flat vec2 cual;

void vertex() {
	float suerte = floor(fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453) * 3.999);
	cual = vec2(mod(suerte, 2.0), floor(suerte * 0.5));
}

void fragment() {
	vec4 p = texture(hoja, (clamp(UV, 0.004, 0.996) + cual) * 0.5);
	float lejos = length(UV - 0.5) * 2.0;
	float agua = smoothstep(0.27, 0.2, lejos + (p.b - 0.2) * 0.3) * smoothstep(0.25, 0.5, mojado);
	vec3 tierra = mix(vec3(0.026, 0.023, 0.02), vec3(0.135, 0.112, 0.088), smoothstep(0.0, 0.75, p.b));
	ALBEDO = mix(tierra * mix(1.0, 0.7, mojado), vec3(0.075, 0.08, 0.082), agua);
	NORMAL_MAP = vec3(mix(p.rg, vec2(0.5), agua), 1.0);
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = mix(0.95, 0.12, agua);
	SPECULAR = mix(0.2, 0.6, agua);
	ALPHA = p.a;
}
