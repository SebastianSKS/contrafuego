shader_type particles;
// Una bocanada de polvo. Se suelta desde Rodadas con emit_particle: el lugar, la velocidad y el
// color vienen dados, y CUSTOM.x trae su tamaño. La dibuja humo.gdshader, que lee de CUSTOM
// cuál de los cuatro dibujos usar, cuánto está girado y qué tanto arde.

float suerte(uint semilla) {
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	return float((semilla >> 16u) ^ semilla) / 4294967295.0;
}

void start() {
	float una = suerte(NUMBER + RANDOM_SEED);
	float otra = suerte(NUMBER * 7u + RANDOM_SEED + 11u);
	// x tamaño, y qué tan espesa.
	USERDATA1 = vec4(CUSTOM.x * mix(0.75, 1.25, otra), COLOR.a, 0.0, 0.0);
	CUSTOM = vec4(floor(una * 3.999), otra * 6.283, 0.0, 0.0);
	TRANSFORM[0].xyz = vec3(0.01, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, 0.01, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, 0.01);
}

void process() {
	CUSTOM.w = min(CUSTOM.w + DELTA / LIFETIME, 1.0);
	float edad = CUSTOM.w;
	// Las que se sueltan con emit_particle no se apagan solas.
	if (edad >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY *= max(1.0 - 1.9 * DELTA, 0.0);
	// El viento, el mismo que se lleva el humo.
	VELOCITY += vec3(0.35, 0.16, 0.1) * DELTA;
	float talla = USERDATA1.x * mix(0.3, 1.0, sqrt(edad));
	TRANSFORM[0].xyz = vec3(talla, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, talla, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, talla);
	COLOR.a = USERDATA1.y * smoothstep(0.0, 0.1, edad) * (1.0 - edad) * (1.0 - edad * 0.5);
}
