shader_type particles;
// Una chispa: una raya brillante a lo largo de por donde va, que cae y se enfría. Se suelta
// desde Particulas.chispa().

void start() {
	// Cuánto dura, qué tan gruesa es, cuántos metros mide por cada m/s y los segundos que lleva:
	// menos de 0, le faltan.
	USERDATA1 = vec4(TRANSFORM[0].xyz, -TRANSFORM[2].y);
	USERDATA3 = vec4(VELOCITY, 0.0);
	// Cuánto la jala el suelo.
	USERDATA2 = vec4(COLOR.rgb, TRANSFORM[1].x);
}

void process() {
	bool esperaba = USERDATA1.w < 0.0;
	USERDATA1.w += DELTA;
	bool espera = USERDATA1.w < 0.0;
	if (esperaba) {
		VELOCITY = espera ? vec3(0.0) : USERDATA3.xyz;
	}
	float edad = clamp(USERDATA1.w / USERDATA1.x, 0.0, 1.0);
	if (edad >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY.y -= espera ? 0.0 : USERDATA2.w * DELTA;
	VELOCITY *= max(1.0 - 1.4 * DELTA, 0.0);
	if (TRANSFORM[3].y < 0.04 && VELOCITY.y < 0.0) {
		VELOCITY *= vec3(0.55, -0.35, 0.55);
	}
	float rapidez = length(VELOCITY);
	vec3 va = rapidez > 0.01 ? VELOCITY / rapidez : vec3(0.0, 1.0, 0.0);
	vec3 lado = normalize(cross(va, abs(va.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	float grueso = espera ? 0.0 : USERDATA1.y * (1.0 - edad * 0.7);
	TRANSFORM[0].xyz = lado * grueso;
	TRANSFORM[1].xyz = cross(va, lado) * grueso;
	TRANSFORM[2].xyz = va * max(rapidez * USERDATA1.z, grueso);
	COLOR = vec4(mix(USERDATA2.rgb, USERDATA2.rgb * vec3(0.55, 0.16, 0.05), edad), 1.0 - edad * edad);
}
