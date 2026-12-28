shader_type spatial;
render_mode unshaded, depth_prepass_alpha, shadows_disabled;
// Un edificio que aún no existe: translúcido, con el color de si cabe o no.

uniform vec4 tinte : source_color = vec4(0.45, 1.0, 0.6, 0.5);

void fragment() {
	float claro = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	vec3 arriba = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float luz = 0.62 + 0.38 * dot(NORMAL, arriba);
	float orilla = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = tinte.rgb * (0.25 + 0.85 * claro) * luz + tinte.rgb * orilla * 0.35;
	ALPHA = tinte.a + orilla * 0.25;
}
