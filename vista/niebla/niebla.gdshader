shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Cubre la pantalla y oscurece lo que el jugador no ve. Usa la profundidad para
// saber qué lugar del mapa hay en cada píxel, así afecta igual a suelo y casas.

uniform sampler2D profundidad : hint_depth_texture, filter_nearest, repeat_disable;
// R = se ve ahora, G = se vio alguna vez.
uniform sampler2D antes : filter_linear, repeat_disable;
uniform sampler2D ahora : filter_linear, repeat_disable;
uniform float mezcla = 1.0;
uniform vec2 tamano;
uniform float oscuro_explorado = 0.42;
uniform float oscuro_desconocido = 0.7;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float z = texture(profundidad, SCREEN_UV).r;
	vec4 lugar = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	lugar = INV_VIEW_MATRIX * vec4(lugar.xyz / lugar.w, 1.0);
	vec2 uv = lugar.xz / tamano;
	vec2 vista = mix(texture(antes, uv).rg, texture(ahora, uv).rg, mezcla);
	float visto = smoothstep(0.15, 0.75, vista.r);
	float explorado = smoothstep(0.15, 0.75, vista.g);
	float dentro = step(0.0, min(uv.x, uv.y)) * step(max(uv.x, uv.y), 1.0);
	ALBEDO = vec3(0.02, 0.035, 0.05);
	ALPHA = mix(oscuro_desconocido, mix(oscuro_desconocido, oscuro_explorado, explorado) * (1.0 - visto), dentro);
}
