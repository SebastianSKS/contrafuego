shader_type canvas_item;
// La imagen de una cámara barata: renglones apenas visibles, orillas oscuras y algo de nieve.

void fragment() {
	float orilla = smoothstep(0.45, 0.95, length((UV - 0.5) * vec2(1.25, 1.1)));
	float renglon = 0.05 * step(0.5, fract(FRAGCOORD.y / 4.0));
	float grano = fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.99, 78.23)) + floor(TIME * 24.0) * 3.7) * 43758.5);
	COLOR = vec4(vec3(0.02, 0.06, 0.04) + step(0.985, grano) * 0.5, orilla * 0.62 + renglon + grano * 0.035);
}
