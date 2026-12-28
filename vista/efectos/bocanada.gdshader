shader_type particles;
// Mueve una bocanada de humo, polvo o fuego. Se suelta desde Particulas, que mete sus datos en
// lo que sería su forma: ver Particulas.bocanada().

global uniform vec2 viento;

float suerte(uint semilla) {
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	semilla = ((semilla >> 16u) ^ semilla) * 0x45d9f3bu;
	return float((semilla >> 16u) ^ semilla) / 4294967295.0;
}

void start() {
	float una = suerte(NUMBER + RANDOM_SEED);
	float otra = suerte(NUMBER * 7u + RANDOM_SEED + 11u);
	// Cuánto dura, de qué radio sale, a cuál llega y los segundos que lleva: menos de 0, le faltan.
	USERDATA1 = vec4(TRANSFORM[0].xyz, TRANSFORM[2].x * TRANSFORM[0].x - TRANSFORM[2].y);
	// Cuánto se frena, a cuánto sube, qué tan espesa es y qué tan caliente sale.
	USERDATA2 = vec4(TRANSFORM[1].xy, COLOR.a, CUSTOM.x);
	USERDATA3 = vec4(VELOCITY, 0.0);
	// Un humo gira poco, para que la luz siempre le dé por arriba; una llama no gira: es su ruido.
	CUSTOM = vec4(floor(una * 15.99) + 16.0 * TRANSFORM[1].z, mix((otra - 0.5) * 1.1, otra * 10.0, TRANSFORM[1].z), CUSTOM.x, 0.0);
}

void process() {
	bool esperaba = USERDATA1.w < 0.0;
	USERDATA1.w += DELTA;
	bool espera = USERDATA1.w < 0.0;
	if (esperaba) {
		VELOCITY = espera ? vec3(0.0) : USERDATA3.xyz;
	}
	float edad = clamp(USERDATA1.w / USERDATA1.x, 0.0, 1.0);
	// Las que se sueltan con emit_particle no se apagan solas.
	if (edad >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY *= max(1.0 - USERDATA2.x * DELTA, 0.0);
	// Sube y se la lleva el viento.
	TRANSFORM[3].xyz += espera ? vec3(0.0) : vec3(viento.x, 1.0, viento.y) * USERDATA2.y * DELTA;
	float talla = espera ? 0.0 : mix(USERDATA1.y, USERDATA1.z, pow(edad, 0.4)) * 1.25;
	TRANSFORM[0].xyz = vec3(talla, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, talla, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, talla);
	COLOR.a = USERDATA2.z * (1.0 - smoothstep(0.5, 1.0, edad));
	// El fuego se le acaba mucho antes que el humo. Un destello es fuego hasta el final.
	CUSTOM.z = USERDATA2.w * (USERDATA2.w > 1.5 ? 1.0 - edad * 0.4 : max(1.0 - edad * 2.4, 0.0));
	CUSTOM.w = edad;
}
