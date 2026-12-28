shader_type spatial;
render_mode cull_disabled;
// La superficie de siempre, que además se corta a cierta altura (una obra) y se abre donde
// el daño la perfora. Descartar puntos sale caro: solo la llevan los edificios que lo ocupan.
#define ABIERTA
#include "res://vista/mapa/superficie.gdshaderinc"
