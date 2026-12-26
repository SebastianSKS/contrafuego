shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Una bocanada que siempre mira a la cámara. COLOR es su tono.
// INSTANCE_CUSTOM: x cuál de los cuatro dibujos, y giro, z qué tanto arde.

uniform sampler2D hoja : source_color, filter_linear_mipmap, repeat_disable;

varying flat vec3 datos;

void vertex() {
	datos = INSTANCE_CUSTOM.xyz;
	float s = sin(datos.y), c = cos(datos.y);
	float tamano = length(MODEL_MATRIX[0].xyz);
	vec2 esquina = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy * tamano;
	vec3 centro = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[2].xyz * tamano * 1.0;
	vec3 punto = centro + INV_VIEW_MATRIX[0].xyz * esquina.x + INV_VIEW_MATRIX[1].xyz * esquina.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = punto;
	UV = UV * 0.5 + vec2(mod(datos.x, 2.0), floor(datos.x / 2.0)) * 0.5;
}

void fragment() {
	vec4 p = texture(hoja, UV);
	vec3 humo = COLOR.rgb * (0.35 + 1.5 * p.r);
	// El fuego brilla más donde es más espeso.
	vec3 fuego = mix(vec3(0.9, 0.16, 0.02), vec3(2.4, 1.6, 0.6), smoothstep(0.25, 0.85, p.r));
	ALBEDO = mix(humo, fuego, datos.z);
	ALPHA = p.a * COLOR.a;
}
