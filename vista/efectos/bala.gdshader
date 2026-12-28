shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_back;
// Una bala en el aire: la punta va más viva y la cola se apaga. COLOR es su tono, en lineal.

varying float hacia_la_punta;

void vertex() {
	hacia_la_punta = 0.5 - VERTEX.z;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(0.75, 1.25, hacia_la_punta);
	ALPHA = COLOR.a * smoothstep(0.0, 0.85, hacia_la_punta);
}
