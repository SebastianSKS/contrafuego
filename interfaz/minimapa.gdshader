shader_type canvas_item;
// El plano, más oscuro donde el jugador no ve y todavía más donde nunca estuvo.

// R = se ve ahora, G = se vio alguna vez.
uniform sampler2D niebla : filter_linear, repeat_disable;

void fragment() {
	vec2 vista = texture(niebla, UV).rg;
	float explorado = smoothstep(0.15, 0.75, vista.g);
	float visto = smoothstep(0.15, 0.75, vista.r);
	COLOR = vec4(texture(TEXTURE, UV).rgb * mix(0.5, mix(0.72, 1.12, visto), explorado), 1.0);
}
