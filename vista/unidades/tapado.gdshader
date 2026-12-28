shader_type spatial;
// Lo que se ve de una unidad que está detrás de algo: su silueta, de un solo tono y a rayas.
// La plantilla (stencil) trae un 1 donde la unidad ya se ve; aquí se pinta solo lo demás, y
// una sola vez por punto aunque se encimen brazos, ruedas y torreta.
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_back;
stencil_mode read, write, compare_not_equal, 1;

uniform vec4 tinte : source_color = vec4(0.6, 0.8, 0.8, 0.5);
const float ANCHO_RAYA = 6.0;

void fragment() {
	ALBEDO = tinte.rgb;
	ALPHA = tinte.a * mix(0.5, 1.0, step(0.5, fract((FRAGCOORD.x + FRAGCOORD.y) / ANCHO_RAYA)));
}
