shader_type particles;
// Un terrón, una piedra o un trozo de lámina que salta girando, bota y se queda. Se suelta desde
// Particulas.pedazo().

const float GRAVEDAD = 13.0;

float suerte(uint semilla) {
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	return float((semilla >> 16u) ^ semilla) / 4294967295.0;
}

void start() {
	vec3 azar = vec3(suerte(NUMBER + RANDOM_SEED), suerte(NUMBER * 7u + RANDOM_SEED + 11u), suerte(NUMBER * 13u + RANDOM_SEED + 5u));
	// Cuánto dura, su tamaño, qué tan alargado es y los segundos que lleva: menos de 0, le faltan.
	USERDATA1 = vec4(TRANSFORM[0].xyz, -TRANSFORM[2].y);
	// Alrededor de qué gira y qué tan aprisa.
	USERDATA2 = vec4(normalize(azar - 0.5 + vec3(0.001)), mix(6.0, 22.0, azar.y));
	USERDATA3 = vec4(azar.z * 6.283, mix(0.45, 1.0, azar.x), 0.0, 0.0);
	USERDATA4 = vec4(VELOCITY, 0.0);
}

void process() {
	bool esperaba = USERDATA1.w < 0.0;
	USERDATA1.w += DELTA;
	bool espera = USERDATA1.w < 0.0;
	if (esperaba) {
		VELOCITY = espera ? vec3(0.0) : USERDATA4.xyz;
	}
	float edad = clamp(USERDATA1.w / USERDATA1.x, 0.0, 1.0);
	if (edad >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY.y -= espera ? 0.0 : GRAVEDAD * DELTA;
	float piso = USERDATA1.y * 0.3;
	if (TRANSFORM[3].y <= piso && VELOCITY.y < 0.0) {
		TRANSFORM[3].y = piso;
		VELOCITY = VELOCITY.y < -1.6 ? VELOCITY * vec3(0.5, -0.3, 0.5) : vec3(0.0);
		USERDATA2.w *= VELOCITY.y > 0.0 ? 0.5 : 0.0;
	}
	USERDATA3.x += USERDATA2.w * DELTA;
	float s = sin(USERDATA3.x), c = cos(USERDATA3.x), d = 1.0 - c;
	vec3 e = USERDATA2.xyz;
	float talla = espera ? 0.0 : USERDATA1.y * (1.0 - smoothstep(0.85, 1.0, edad));
	TRANSFORM[0].xyz = vec3(c + e.x * e.x * d, e.y * e.x * d + e.z * s, e.z * e.x * d - e.y * s) * talla * USERDATA1.z;
	TRANSFORM[1].xyz = vec3(e.x * e.y * d - e.z * s, c + e.y * e.y * d, e.z * e.y * d + e.x * s) * talla * USERDATA3.y;
	TRANSFORM[2].xyz = vec3(e.x * e.z * d + e.y * s, e.y * e.z * d - e.x * s, c + e.z * e.z * d) * talla;
}
