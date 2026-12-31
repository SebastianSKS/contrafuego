# Créditos y licencias

## Assets usados

Cada asset ajeno se anota aquí **antes** de entrar al proyecto.

| Asset | Autor | Enlace | Licencia | Dónde se usa | Fecha |
|---|---|---|---|---|---|
| Letra DejaVu Sans Mono (solo su forma, en los letreros 3D; el archivo de la letra no se incluye) | Proyecto DejaVu, Bitstream y Tavmjong Bah | [DejaVu](https://github.com/dejavu-fonts/dejavu-fonts), viene con Blender 4.5 | [Arev Fonts License](http://tavmjong.free.fr/FONTS/ArevCopyright.txt), permite venderla dentro de un producto mayor | Letreros de edificios y comercios | 2026-12-25 |
| The Free Firearm Sound Library (grabaciones de armas reales) | Ben Jaszczak y otros, subida por bart | [OpenGameArt](https://opengameart.org/content/the-free-firearm-sound-library) | CC0 | Disparos de todas las armas | 2026-12-26 |
| Muffled Distant Explosion | NenadSimic | [OpenGameArt](https://opengameart.org/content/muffled-distant-explosion) | CC0 | Explosiones de vehículos y edificios | 2026-12-26 |
| Chunky Explosion | Joth | [OpenGameArt](https://opengameart.org/content/chunky-explosion) | CC0 | Explosiones y derrumbes | 2026-12-26 |
| Mechanical Explosion | Spring Spring | [OpenGameArt](https://opengameart.org/content/mechanical-explosion) | CC0 | Explosiones chicas | 2026-12-26 |
| 25 CC0 bang / firework SFX | rubberduck | [OpenGameArt](https://opengameart.org/content/25-cc0-bang-firework-sfx) | CC0 | Cañón, mortero, obús, cohete y explosiones | 2026-12-26 |
| 75 CC0 breaking / falling / hit SFX | rubberduck | [OpenGameArt](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) | CC0 | Muros, árboles, balas que pegan, caídas, chatarra y cascajo | 2026-12-26 |
| 100 CC0 SFX | rubberduck | [OpenGameArt](https://opengameart.org/content/100-cc0-sfx) | CC0 | Construcción, puertas y clics | 2026-12-26 |
| Saira Stencil One y Saira Semi Condensed (letra) | Omnibus-Type | [Google Fonts](https://fonts.google.com/?query=Saira), [código](https://github.com/google/fonts) | SIL OFL 1.1, permite venderla dentro del juego; el texto va en `arte/letra/` | Títulos y toda la interfaz | 2026-12-26 |
| Símbolos de órdenes, casa, bandera, suministros y tropas | Lorc, Delapouite, Skoll, Sbed y DarkZaitzev | [game-icons.net](https://game-icons.net) | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), permite venderlos **si se da crédito también dentro del juego**: está en la portada | Botones de órdenes y contadores. Cambios: sin fondo, en blanco y uno tachado | 2026-12-26 |
| 100 CC0 SFX #2 | rubberduck | [OpenGameArt](https://opengameart.org/content/100-cc0-sfx-2) | CC0 | Pasos, trueno de los derrumbes, suministros y viento | 2026-12-26 |
| Engine sounds | pauliuw | [OpenGameArt](https://opengameart.org/content/engine-sounds2) | CC0 | Motores | 2026-12-26 |

Los originales no se guardan aquí. `herramientas/sonido/preparar.py` los recorta y los mezcla, y deja el resultado en `arte/sonido/`.

## Hecho por nosotros

| Qué | De dónde sale |
|---|---|
| Soldados, animaciones, vehículos, dron, aviones, paracaídas, edificios, casas, defensas, árboles y objetos | Scripts de `herramientas/blender/`, sin modelos ni texturas de terceros |
| Símbolos de atrincherarse, de hacer escuadra, de suprimir y de replegarse | Dibujados a mano en SVG para el juego |
| Texturas de suelo, desgaste, camuflaje, humo y cráteres | `herramientas/blender/texturas.py`: ruido calculado, sin fotos ni imágenes ajenas |
| Bocanadas de humo y fuego, y manchas de sangre | `herramientas/blender/efectos.py`: calculadas, sin fotos ni imágenes ajenas |
| Tonos de aviso, radio de las órdenes, silbido, dron, fuego, ecos y granadas de mano | `herramientas/sonido/preparar.py`: calculados, sin grabaciones ajenas salvo los clics de la tabla de arriba |
| Motores del avión y del helicóptero | `herramientas/sonido/aire.py`: calculados, sin grabaciones ajenas |
| Artillería y ráfagas a lo lejos, lámina que rechina y lluvia | `herramientas/sonido/guerra.py`: calculados, sin grabaciones ajenas |
| Salvas de cohetes y misil | `herramientas/sonido/cohetes.py`: calculados, sin grabaciones ajenas |
| Retratos de unidades, edificios, aeronaves y defensas, y portadas del menú | `herramientas/iconos/retratar.gd` y `portada.gd`: fotos de nuestros propios modelos |
| Ilustraciones de seis marcas (`arte/anuncios/originales/`) | Las dio el usuario el 2026-12-27. **Falta anotar con qué se hicieron y si su licencia permite vender el juego.** Una cruz roja se pintó de verde: es un emblema protegido |
| Ilustraciones de tres mascotas políticas (`arte/privado/politicos/`, fuera del repositorio) | Las dio el usuario el 2026-12-27. **Falta lo mismo que en las anteriores.** No se usaron las siglas de partidos reales, el sello electoral ni lo que alude a víctimas |
| Retratos de los dieciocho comandantes (`arte/oficiales/`) | `herramientas/blender/retratos.py`: cabezas hechas con números. Son personas inventadas |
| Voces de la radio (`arte/sonido/radio_*.wav`) | `herramientas/sonido/radio.py`: sílabas calculadas, sin grabar a nadie. No dicen palabras |
| Papel y rótulo de los menús (`arte/interfaz/`) | `herramientas/interfaz/papel.py`: ruido calculado y la letra Saira |
| Marcas de los letreros (Salud Litoral, Salud Interior, comercios) | Inventadas. **Falta buscarlas en el IMPI antes de vender el juego** |

## Fuentes permitidas (revisadas el 2026-12-25)

| Fuente | Licencia | ¿Vender el juego? | ¿Archivos en repo público? |
|---|---|---|---|
| [Kenney](https://kenney.nl/support) | CC0 | Sí | Sí |
| [Poly Haven](https://polyhaven.com/license) | CC0 | Sí | Sí |
| [ambientCG](https://docs.ambientcg.com/license/) | CC0 | Sí | Sí |
| [Quaternius](https://quaternius.com/faq.html), packs CC0 | CC0 | Sí | Sí |
| Quaternius, packs [QAL](https://quaternius.com/license.html) | Propia | Sí | **No**: prohíbe redistribuir los archivos |
| Freesound | Varía por sonido | Solo los marcados CC0 | Sí, si es CC0 |
| [Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) | Adobe, sin regalías | Sí | **No** |

- **Quaternius ya no es todo CC0.** Hay que mirar la licencia en la página de cada pack.
- La página de Mixamo no se pudo abrir directamente; lo anotado viene de un resumen de búsqueda. Se vuelve a leer antes de usar algo de ahí.

## Candidatos que no hicieron falta en la 8a (sin descargar)

| Para | Candidato | Licencia |
|---|---|---|
| Animaciones de soldado | [Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html): más de 120, incluye correr, agacharse y armas | CC0 |
| Base de cuerpos | [Ultimate Modular Men](https://quaternius.com/packs/ultimatemodularcharacters.html) | CC0 |
| Referencia de blindado | [Animated Tanks](https://quaternius.com/packs/animatedtanks.html) | CC0 |

No se usó ninguno ni Mixamo: los modelos y animaciones son propios.
