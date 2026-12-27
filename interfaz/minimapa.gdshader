shader_type canvas_item;
// El plano, más oscuro donde el jugador no ve y todavía más donde nunca estuvo.

// R = se ve ahora, G = se vio alguna vez.
uniform sampler2D niebla : filter_linear, repeat_disable;
// Medio gris, de nadie.
uniform sampler2D frente : filter_linear, repeat_disable;
uniform vec3 color_mio : source_color;
uniform vec3 color_suyo : source_color;

void fragment() {
	vec2 vista = texture(niebla, UV).rg;
	float explorado = smoothstep(0.15, 0.75, vista.g);
	float visto = smoothstep(0.15, 0.75, vista.r);
	vec3 suelo = texture(TEXTURE, UV).rgb * mix(0.5, mix(0.72, 1.12, visto), explorado);
	float de_quien = texture(frente, UV).r * 2.0 - 1.0;
	COLOR = vec4(mix(suelo, de_quien > 0.0 ? color_mio : color_suyo, smoothstep(0.05, 0.4, abs(de_quien)) * 0.3), 1.0);
}
