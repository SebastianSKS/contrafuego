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
// De quién es el terreno: medio gris, de nadie. Con fuerza 0 no se pinta.
uniform sampler2D frente : filter_linear, repeat_disable;
uniform float fuerza_frente = 0.0;
uniform vec3 color_mio : source_color = vec3(0.2, 0.7, 0.7);
uniform vec3 color_suyo : source_color = vec3(0.9, 0.5, 0.2);

// Las zonas que no se han desbloqueado: 1 donde nadie entra. De una a otra, según se abren.
uniform sampler2D cerrado_antes : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D cerrado : filter_linear, repeat_disable, hint_default_black;
uniform float apertura = 1.0;
uniform vec3 color_cerrado : source_color = vec3(0.33, 0.325, 0.31);

// Jirones de bruma que corren pegados al suelo.
uniform sampler2D nubes : filter_linear_mipmap, repeat_enable;
uniform float bruma = 0.0;
uniform vec3 color_bruma : source_color = vec3(0.5);
uniform vec2 deriva = vec2(0.3, 0.1);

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
	float oscuro = mix(oscuro_desconocido, mix(oscuro_desconocido, oscuro_explorado, explorado) * (1.0 - visto), dentro);
	// Un velo del color de su dueño y, en la orilla, una línea.
	float de_quien = texture(frente, uv).r * 2.0 - 1.0;
	float cuanto = abs(de_quien);
	float linea = smoothstep(0.03, 0.09, cuanto) * (1.0 - smoothstep(0.12, 0.22, cuanto));
	float velo = (smoothstep(0.1, 0.6, cuanto) * 0.14 + linea * 0.55) * fuerza_frente * dentro;
	vec3 color = de_quien > 0.0 ? color_mio : color_suyo;
	// Las dos capas, el velo sobre lo oscuro, en una sola.
	ALPHA = 1.0 - (1.0 - oscuro) * (1.0 - velo);
	vec3 mezclado = vec3(0.022, 0.024, 0.025) * oscuro * (1.0 - velo) + color * velo;
	// Sobre lo cerrado, un banco de humo que se arrastra y apenas deja adivinar las casas, con orilla.
	float tapado = mix(texture(cerrado_antes, uv).r, texture(cerrado, uv).r, apertura) * dentro;
	float banco = smoothstep(0.35, 0.75, tapado);
	// Solo al ras del suelo: en las copas de los árboles salía a pedazos.
	float filo = smoothstep(0.38, 0.48, tapado) * (1.0 - smoothstep(0.52, 0.62, tapado)) * (1.0 - smoothstep(0.35, 0.8, lugar.y));
	float cubre = 0.0;
	if (banco > 0.0) {
		vec2 va = lugar.xz - deriva * TIME * 1.4;
		float espeso = textureLod(nubes, va / 97.0, 2.5).r * 0.6 + textureLod(nubes, (va.yx - deriva * TIME) / 38.0 + 0.3, 2.5).g * 0.4;
		cubre = banco * mix(0.8, 0.97, espeso);
		mezclado = mezclado * (1.0 - cubre) + color_cerrado * mix(0.34, 1.0, espeso) * cubre;
		ALPHA = 1.0 - (1.0 - ALPHA) * (1.0 - cubre);
	}
	mezclado = mix(mezclado, vec3(0.42, 0.3, 0.12), filo * 0.75);
	ALPHA = mix(ALPHA, 1.0, filo * 0.75);
	if (bruma > 0.0) {
		vec2 corre = deriva * TIME;
		float jiron = textureLod(nubes, (lugar.xz - corre * 0.8) / 83.0, 2.0).g * 0.62 + textureLod(nubes, (lugar.zx - corre * 1.7) / 31.0 + 0.4, 2.0).g * 0.38;
		// Baja en lo hondo de las calles; los techos asoman.
		float baja = exp(-max(lugar.y, 0.0) * 0.42);
		float niebla = bruma * baja * (0.18 + 0.82 * smoothstep(0.35, 0.8, jiron)) * dentro * (1.0 - cubre);
		mezclado = mezclado * (1.0 - niebla) + color_bruma * mix(0.45, 1.0, visto) * niebla;
		ALPHA = 1.0 - (1.0 - ALPHA) * (1.0 - niebla);
	}
	ALBEDO = mezclado / max(ALPHA, 0.001);
}
