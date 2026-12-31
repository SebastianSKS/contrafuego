# CONTRAFUEGO: diseño

*Nombre provisional. El 2026-12-25 la búsqueda de Steam no devolvió ningún juego con ese nombre. Eso no equivale a una búsqueda de marca registrada.*

## 1. La idea en una frase

Un RTS isométrico de guerra moderna donde das la intención y tus soldados resuelven los detalles, **sin desobedecerte nunca**.

## 2. Referencia y en qué nos diferenciamos

Investigado otra vez el 2026-12-25 en [su página de Steam](https://store.steampowered.com/app/5246700/Defilade/), sus noticias, [la página del autor](https://defiladerts.com/) y las reseñas más votadas. No lo hemos jugado. El detalle de unidades, mapas y opiniones está en [REFERENCIA.md](REFERENCIA.md).

- Salió en acceso anticipado el 15 de diciembre de 2026. Lo hace RBGames, también con Godot. Tiene cinco modos, tres facciones, trincheras, túneles, helicópteros, drones y multijugador.
- **Destrucción:** su autor anuncia campos de batalla totalmente destruibles. Las casas caen piso por piso con humo, los tanques atraviesan muros, los árboles tirados sirven de cobertura, las trincheras se derrumban con bombas y los puentes se rompen.
- **Lo que gusta:** la idea de no cuidar a cada soldado, el sonido y los detalles, sobre todo en combates chicos.
- **Lo que molesta:** órdenes que se cancelan solas, soldados que se atoran, lanzacohetes que no disparan al tanque, elegir a quien no querías con la cámara lejos, no saber qué ve ni hasta dónde tira cada quien, y FPS bajos en batallas grandes. La falta de guardado también molestó; ya lo agregó.
- **Ojo con la campaña:** no existe todavía, pero planea una sobre un solo mapa ficticio, con soldados que suben de nivel, pasan de misión en misión y mueren para siempre. Se parece a la nuestra, así que la campaña sola no nos distingue.
- Varias reseñas critican el uso de IA generativa y piden transparencia. Su página de Steam lo declara; la nuestra también tendrá que hacerlo.

No conviene competir en cantidad de contenido. Nuestros cinco frentes son:

| Frente | Qué haremos | Cuándo |
|---|---|---|
| Obediencia | Tu orden siempre gana sobre la IA, y se ve al instante | Base |
| Claridad | Antes de confirmar, ves dónde quedará cada soldado y qué cobertura tendrá | Base |
| Tutorial | Se aprende jugando, una acción a la vez | Entrega 8 |
| Campaña | Lo que pasa en una batalla cambia las siguientes | Tras aprobar la base |
| Identidad | Ciudad mexicana en guerra; Defilade usa pueblos del este de Europa, granjas y desierto | Hecho en la 8a |

De Defilade no se copia código, arte, nombres, textos, mapas ni interfaz. El género y sus mecánicas generales sí se pueden usar.

## 3. Ambientación (todo ficticio)

La cuenca de **Varn**, un valle minero, queda partida entre dos fuerzas. No se usan países, ejércitos ni conflictos reales.

- **Guardia del Litoral** (jugador, azul verdoso): ejército regular. Caro y preciso.
- **Mando Interior** (computadora, ocre): fuerza escindida e irregular. Barata, numerosa y con más camionetas.

En qué se distinguen: sección 6, "Bandos distintos".

## 4. Una partida

Dura de 20 a 35 minutos (Entrega 31; antes, de 15 a 25).

1. Empiezas con un Puesto de Mando, 4 fusileros y suministros iniciales.
2. Capturas **puntos de suministro** del mapa, que dan ingresos.
3. Construyes el Cuartel y el Taller, y reclutas.
4. **Ganas** al destruir el Puesto de Mando enemigo. **Pierdes** si cae el tuyo.

Hay un solo recurso, los *suministros*. No hay trabajadores recolectando: el juego trata de combatir.

## 5. Contenido de la base

Los números son los de la Guardia del Litoral y viven en Resources. Los del Mando Interior están en la sección 6, "Bandos distintos".

| Soldado | Papel | Vida | Alcance | Costo |
|---|---|---|---|---|
| Fusilero | Equilibrado, captura puntos | 100 | 30 m | 50 |
| Ametrallador | Suprime: frena y baja la puntería enemiga | 110 | 38 m | 90 |
| Antiblindaje | Cohete contra vehículos y edificios, débil contra infantería | 90 | 34 m | 110 |
| Tirador (10d) | Pega fuerte y de lejos; quieto y callado casi no se ve. Lento y frágil | 80 | 60 m | 130 |
| Operador de dron (10d) | Vigila y ataca con un dron. Solo lleva pistola | 80 | 15 m; el dron, 70 m | 150 |
| Ingeniero (10f) | Levanta defensas, quita minas y repara vehículos. Carabina corta | 90 | 24 m | 80 |
| Mortero (10g) | Tira por encima de las casas a lo que otros ven. Sin arma para defenderse | 90 | de 14 a 55 m | 120 |
| Médico (10b) | Levanta heridos y cura a medias. Solo lleva pistola | 90 | 15 m | 80 |

| Vehículo | Papel | Vida | Costo |
|---|---|---|---|
| Blindado ligero con ametralladora | Fuerte contra infantería, vulnerable a cohetes y por detrás | 600 | 300 |
| Camioneta artillada (10e) | La más rápida. Caza camiones y soldados sueltos; las balas la destruyen | 260 | 160 |
| Camión de suministros (10e) | Trae suministros de los puntos. Sin arma ni blindaje | 220 | 100 |
| Transporte (11b) | Lleva a 8 soldados deprisa. Ametralladora; si lo destruyen, se pierden todos | 480 | 200 |
| Tanque (10g) | El más fuerte. De frente aguanta mucho; por los lados y por detrás, no | 800 | 520 |
| Obús (10g) | Camión con un cañón de artillería: de 30 a 90 m, por encima de todo. Sin blindaje | 240 | 420 |
| Batería de cohetes (33) | Dieciséis cohetes seguidos sobre un área, de 38 a 95 m. Un minuto para recargar | 220 | 460 |
| Portamisiles (33) | Deja ardiendo un blindado a 48 m. Tira parado, y contra gente casi no sirve | 240 | 290 |
| Taller móvil (33) | Parado, repara a los vehículos a 14 m y aprovecha los destruidos | 460 | 200 |
| Arenero (33) | Lleva a cuatro encima, más rápido que nadie. No trae arma | 130 | 85 |

| Edificio | Función | Costo |
|---|---|---|
| Puesto de Mando | Núcleo, recluta fusileros | inicial |
| Cuartel | Recluta los tres soldados, al médico, al tirador, al operador de dron, al ingeniero y al mortero | 150 |
| Taller | Produce los once vehículos y repara | 250 |
| Hospital | Cura a los soldados cercanos que lleven 6 s sin recibir fuego y completa su pelotón | 200 |
| Base avanzada (11b) | Junto a un punto propio, lejos de la base. Recluta fusileros, médicos e ingenieros, y le llega su propio camión. Hasta tres (24) | 200, 240 y 280 |
| Torre (24) | Ve a 50 m a la redonda. Junto a la base o cerca de un punto propio | 60 |
| Búnker (25) | Cinco soldados fijos con ametralladora pesada tras concreto armado. Hasta dos | 420 |

## 6. Combate

- **Cobertura con dirección**: protege solo del lado que tapa. Baja (muro, sacos): 50 % menos impactos. Alta (esquina, edificio): 75 % menos y bloquea la visión.
- **Flanquear anula la cobertura**. Es la decisión táctica central.
- **Supresión**: el fuego sostenido baja la puntería y la velocidad.
- **Línea de visión** real: no se dispara a través de muros.
- **Niebla de guerra**: solo ves lo que ven tus unidades.

### Casas que se derrumban (Entrega 8d)

- Cada casa del pueblo tiene vida y tres aspectos: entera, dañada y escombro. Los cohetes la dañan mucho, el arma del blindado poco y las balas nada. Una casa mediana cae en unos 43 s con un antiblindaje, en 13 s con tres y en unos 130 s con un blindado.
- **Escombro:** ya no tapa la vista. Los soldados lo cruzan y les da cobertura baja; los vehículos no pasan.
- Se ordena con Ctrl + clic derecho sobre la casa. Van solo los que pueden dañarla; los demás siguen con lo suyo y un aviso lo dice. El clic derecho normal es para entrar. Un cohete que falla y pega en una casa también la daña.
- Quien esté pegado a la casa al caer recibe daño, pero no muere solo por eso.
- La computadora derriba una casa solo si le tapa el Puesto rival a dos o más antiblindaje que ya lo tienen a su alcance.
- Todo se guarda con la partida.
- **Queda fuera:** derribar cuarto por cuarto. Los árboles, muros y puentes llegaron en la 11c.

### Entrar a casas y bodegas (Entrega 11a)

- Clic derecho en una casa en pie con soldados elegidos: entran por el punto más próximo. Caben la mitad de sus ventanas, hasta 8; los demás esperan afuera. No entran vehículos, morteros ni obuses.
- **Adentro:** cada uno dispara desde una ventana, y ven por los cuatro lados. La casa entera para el 80 % de las balas y la dañada, el 60 %. A más de 14 m nadie los ve hasta que disparan.
- **Cómo sacarlos:** los cohetes que les pegan dañan también la casa. Si cae, quedan heridos en el suelo y un médico puede salvarlos. A menos de 2 m de la pared ya no hay protección: se les asalta por la puerta. El techo para la mitad de lo que hace un mortero.
- **Obedecen igual:** cualquier orden de moverse los saca. *Atacar* los deja tirar desde dentro, y salen solo si no alcanzan. Solos, nunca salen.
- **La computadora:** con 12 soldados o más mete hasta la quinta parte de su tropa en las casas junto a sus puntos y su Puesto, dos por casa. A quien le tira desde una, le tira la casa con cohetes o la asalta con tres por cada uno que ve.
- **Queda fuera:** pelear cuarto por cuarto y entrar a los edificios de las bases.

### Muros, árboles y puentes que se rompen (Entrega 11c)

- **Muros y costales del mapa:** los abren cohetes, cañones y artillería. Aguantan 200 y 120 de daño por metro; un muro cae con dos cohetes en el mismo lugar. Los contenedores no se rompen.
- **Árboles:** aguantan 90. Caen hacia el lado contrario del golpe y dejan de tapar la vista. El tronco mide hasta 3 m, se cruza a pie y da cobertura baja. Cualquier vehículo que le pase encima lo deshace.
- **El tanque atraviesa** muros, costales y árboles, a la mitad de su velocidad mientras rompe. Si el rodeo es corto, rodea. Los demás vehículos no pueden.
- **Puentes:** 60 de vida por metro cuadrado. Un antiblindaje solo tarda cerca de 100 s en tirar uno mediano. Se ordena con Ctrl + clic derecho. Un cohete perdido apenas lo daña.
- **Al caer** se pierden los vehículos que estén encima; los soldados quedan lastimados, sin morir. Desde entonces se cruza a pie, a menos de la mitad de la velocidad, y ningún vehículo pasa.
- **Repararlo:** clic derecho con un ingeniero. Es gratis; aguanta vehículos al llegar a la mitad de su vida, en unos 30 a 50 s. Cualquiera de los dos bandos puede.
- **La computadora** repara el que deja a sus vehículos sin paso al Puesto rival, y sus camiones esperan en vez de insistir. No tira puentes a propósito.
- Romper algo solo abre camino. Lo único que lo cierra es un puente, y solo para vehículos: así ninguna partida se queda sin final.
- **Queda fuera:** contenedores que se rompan, incendios, y puentes dañados que aguanten a unos vehículos y a otros no.

### Camiones que llegan solos (Entrega 24)

- El Puesto de Mando y cada base avanzada reciben un camión **sin pagarlo**. Entra por la orilla del mapa que queda detrás del Puesto, descarga en su base y regresa por más. El primero ya viene cargado.
- Trae más cuanto más lejos esté la base de la orilla, y se arriesga más. Con esto el Puesto cobra por su cuenta la mitad que antes (30 por minuto): lo demás lo trae el camión.
- **Si lo destruyen**, otro tarda un minuto. Quien lo destruye cargado se queda la mitad, como con cualquier camión. **Si cae la base**, el suyo trabaja como los comprados.
- No cuenta entre las 50 tropas. Obedece órdenes: al terminarlas vuelve a lo suyo.
- El número de arriba, "+N/min", ya los incluye. Con la base elegida, un aro señala por dónde entran.
- Los del Taller siguen igual: esos van a los puntos.
- En el modo por zonas el enemigo no los tiene. Las partidas guardadas de antes siguen sin ellos.

### Levantar y cuidar edificios (Entrega 28)

- **Girarlo antes de ponerlo:** R, un cuarto de vuelta cada vez. Junto al cursor se lee qué es, lo que cuesta y, si no cabe, por qué. En rojo quedan solo las celdas que estorban.
- **Los ingenieros sirven en la base:** clic derecho en una obra propia y la apuran, 35 % cada uno; en un edificio dañado, lo reparan a 15 de vida por segundo. Sin órdenes y sin enemigos a la vista lo hacen solos con lo que tengan a menos de 12 m.
- **Pedir lo mismo una y otra vez:** clic derecho en el botón de reclutar, o Ctrl y su tecla. Cada que sale uno y alcanza el dinero, pide otro. Cancelar lo detiene.
- **La obra se ve:** el trazo con cordel, los muros que suben hilada por hilada, andamios, varillas y dos albañiles que acarrean y pegan tabique, y se agachan si les tiran. Son de adorno: nadie les apunta.
- **Los reclutas salen por la puerta** y los vehículos por el portón, no aparecen junto al muro.
- **Cada ejército con lo suyo:** el Puesto, el Cuartel, el Taller y la base avanzada del Mando Interior son otros edificios, no los mismos en naranja: un casco de hacienda con torreón y campana, una bodega ejidal con graneros, un deshuesadero con vulcanizadora y un camión de pasajeros ponchado entre bardas de llantas.
- **Queda fuera:** apagar o vender por partes un edificio, y cambiarlo de lugar.

### Mejoras de los edificios (Entrega 24)

Con un edificio elegido, una fila de mejoras. Se prepara una a la vez, aparte de la cola de reclutas, y se ve junto al edificio.

| Edificio | Mejoras (costo) |
|---|---|
| Puesto de Mando | Camión extra (130), radio que ve a 45 m (90), muros dobles, 40 % menos daño (100) |
| Cuartel | Turno de noche, 30 % más rápido (120); campo de tiro, salen con un rango más (150); chalecos, 15 % menos daño (150) |
| Taller | Doble turno, 30 % más rápido (150); chapas soldadas, 15 % menos daño (200); grúa, repara al doble y más lejos (110) |
| Hospital | Quirófano, cura 75 % más rápido (120); camilleros, llega 60 % más lejos (90); muros dobles (100) |
| Base avanzada | Camión extra (130); ametralladora que dispara sola (130); interferencia 60 % más lejos y ve a 35 m (90) |
| Fortín, solo una | Observador que ve a 50 m (60), mortero (130), enfermería (90), arma pesada (110) |
| Torre | Tirador que dispara solo (120) |

- **Dos iguales trabajan más rápido:** cada Cuartel o Taller de más apura a los otros 25 %, hasta el doble.
- **Desmontar:** devuelve la mitad de lo que costó, menos lo dañado, y entero lo que estaba en cola. No se puede con el Puesto ni bajo fuego.
- **La computadora** compra mejoras con 14 soldados o más y 150 de sobra. No construye torres.

### Ritmo (Entrega 24)

Lento (50 %), normal (75 %), rápido (100 %) y muy rápido (150 %). De fábrica va en normal: a tres cuartos de como iba antes, porque se sentía muy aprisa. Solo cambia qué tan rápido pasa todo; los segundos que se leen son los del juego. Se recuerda.

### Ritmo pausado (Entrega 31)

El usuario pidió el 2026-12-27 un juego más pausado, como los de su género que se ganan acomodando a la tropa: que dé tiempo de mejorar, construir y organizarse **sin perder de vista el frente**.

- **Combates más largos:** las balas hieren 30 % menos a la gente. Un tiroteo se decide por cubrirse, clavar y rodear, no por quién disparó primero. Los explosivos, los cañones y las balas contra vehículos y edificios siguen igual.
- **Repliegue** (Retroceso, o su botón): el pelotón vuelve corriendo al hospital o al taller si le queda cerca, o a la base propia más próxima. Mientras corre no tira, va 30 % más aprisa y le aciertan 45 % menos. Cualquier otra orden lo corta. Sirve para no perder gente con rango: junto al hospital se curan y se completan solos.
- **Ofensivas que se anuncian:** el enemigo primero se concentra, a la vista de todos, y luego sale. Arriba a la izquierda está el **parte del frente**: calma y cuánto falta, se concentran y desde dónde, ofensiva y hacia dónde, se retiraron. Un clic lleva la cámara. Los tiempos van redondeados a medio minuto.
- **Más tiempo entre una y otra,** según la dificultad (ver la tabla). El primer apoyo aéreo nunca llega antes que el primer asalto.
- **La computadora también cuida a su gente:** en Normal y Difícil saca a los pelotones deshechos y a los blindados con menos del 35 % de vida. En Fácil los pierde.
- **Pausa sola, si la quieres:** en Opciones, "Pausar si el enemigo va a atacar". En pausa se pueden dar órdenes.
- **Cada ejército empieza con lo que le cuesta su primer pelotón:** 240 la Guardia y 200 el Mando Interior. Con lo mismo para los dos, a la Guardia le quedaba menos y juntaba el segundo casi un minuto después; se le notaba toda la partida.
- **Ninguna partida se queda empatada:** pasado el minuto 22, la computadora deja de ir derecho al Puesto. Primero le quita al rival las banderas, para que deje de reponerse, y a un asalto que se traba le manda a los que vayan saliendo del cuartel.

### Radio y comandantes (Entrega 32)

El usuario pidió el 2026-12-27 que los soldados se comuniquen, y poder designar comandantes de infantería, de mecanizados y de aire a los que les lleguen las peticiones de ayuda y que decidan según lo que la tropa ocupe.

**Lo que piden.** Cada pelotón tiene su nombre de radio (Faro, Garza, Ancla; Mina, Coyote, Zopilote) y llama solo cuando de verdad lo necesita:

| Llamada | Cuándo | Quién puede contestar |
|---|---|---|
| Refuerzos | El enemigo a 45 m los supera por 20 % o más, o perdieron 4 de cada 10 | Infantería, blindados o aire |
| Blindado enemigo | Lo tienen encima y no hay con qué pararlo | Los tres |
| Fuego de apoyo | Los tienen clavados desde un lugar cubierto | Los tres |
| Médico | Un herido se desangra y no hay médico a 14 m | Infantería |
| Antiaéreo | Un helicóptero encima | Blindados |
| Avería | Un vehículo con menos del 45 % de vida | Blindados |
| Defender | Atacan un edificio o toman una bandera, y ahí no hay nadie | Los tres |

**A quién se designa.** Desde el panel del edificio: infantería en el Cuartel, blindados en el Taller y aire en el Puesto de Mando. Cada ejército tiene tres candidatos por rama, dieciocho en total, con su cara, su costo y su manera de decidir. El arrojado contesta en un segundo y manda al primero que tenga; la paciente junta 70 % más fuerza que el enemigo antes de mover a nadie; el metódico clava, tapa con humo y rodea; la cazadora busca la espalda de los blindados y no se mete donde haya cohetes; el artillero tira primero con los morteros. Si cae el edificio, muere con él y hay que pagar otro.

**Cómo deciden.** Cuentan la fuerza que hay enfrente, la que hay de este lado y la que ya va en camino, y mandan solo la que falta: la más próxima que sirva, a cubierto y por donde menos la vean. Dos pelotones no llegan por el mismo lado. Si ni con todo alcanza, no mandan a nadie a morir: piden que se replieguen. Al terminar, los que fueron vuelven a donde estaban, y los lastimados pasan antes por el hospital o el taller. **Solo saben lo que tu bando está viendo.**

**Con quién cuentan.** Con los pelotones que dejes **en reserva** (Insert). Lo que puede hacer cada uno sin preguntarte se escoge en su panel:

| Permiso | Qué hace solo |
|---|---|
| Nada | Propone, y espera a que digas que sí (Intro) o que no (Supr) |
| La reserva (de fábrica) | Mueve a los que estén en reserva. Para lo demás, pregunta |
| Todo | Además recluta, pide aviones y saca a pelotones que estén en calma |

- **Tu orden siempre gana.** En cuanto le mandas algo a una unidad deja de estar a cargo del comandante, en el mismo tick. Ninguno toca a quien esté cumpliendo una orden tuya, y ninguno gasta los suministros que tiene por regla dejarte.
- **Se ve y se oye:** el panel de la radio, bajo el parte del frente, dice quién llama, dónde está y qué le contestaron, con su clic para ir a verlo. En el mapa y en el minimapa hay una señal sobre quien pide, y una línea punteada de los que van.
- Con una ofensiva anunciada, los comandantes adelantan a la reserva y la ponen a cubierto, viendo hacia donde van a llegar.

**Lo que se gritan los soldados.** Lo hacen los dos bandos, sin que nadie deje su puesto ni una orden:

- Quien descubre al enemigo tras un rato de calma lo canta: los que cuidan algo a menos de 30 m se cubren de ese lado antes de verlo.
- A quien están clavando grita que lo cubran. Hasta tres compañeros con las manos libres le tiran, cada uno, a uno distinto de los que lo tienen así, y al saberse cubierto se repone un poco. Primero le tiraban todos al mismo, pero así ganaba casi siempre el bando con más gente.

Sin comandantes el juego es el de siempre: las llamadas se oyen y las atiende el jugador. La computadora no los usa; dirige a su manera.

### Transporte de tropas y base avanzada (Entrega 11b)

- **Subir:** clic derecho en un transporte propio con soldados elegidos. Caben 8 de cualquier tipo, a pie; suben los más próximos y el resto espera junto a él. Si el vehículo se mueve, lo siguen hasta donde se detenga.
- **Bajar:** U, o su botón, y salen por atrás, uno cada 0.3 s. Con Mayús, bajan al llegar a donde va. Cualquier otra orden al transporte corta la bajada y se va con los que quedan.
- **A bordo** no ven, no disparan y nadie les tira. **Si destruyen el vehículo, mueren todos**, sin heridos que salvar: un médico ya no puede hacer nada.
- Siguen contando entre las 50 tropas. Un operador que sube suelta su dron. Un grupo con número responde por medio de su transporte.
- El del Mando Interior es más barato y aguanta menos: 155 y 400 de vida.
- **Base avanzada:** se construye a 22 m o menos de un punto de suministro propio, aunque el resto de la base esté lejos. Hasta tres en pie (una sola hasta la Entrega 24), y cada una encarece 20 % a la siguiente. Recluta cerca del frente y a su lado se puede construir lo demás. Perderla no hace perder la partida; perder el punto tampoco la quita.
- **La computadora** compra un transporte con 8 soldados o más, sube hasta 8 de los que van al asalto y los baja al cruzar el paso, o antes si ve a un enemigo a menos de 40 m. Levanta su primera base avanzada con 11 tropas y 2 puntos, junto al más adelantado que nadie amenace; la segunda, con 20, y la tercera, con 28, a 40 m o más de las otras.
- **Encima de un tanque** (Entrega 19c): caben 4, a la vista, con las mismas órdenes. En cuanto le tiran saltan solos y el tanque sigue con lo suyo. Si lo destruyen antes de que salten, se pierden. No disparan mientras viajan. La computadora no los lleva así.
- **Queda fuera:** disparar desde dentro, llevar heridos o vehículos, y elegir quién baja.

### Heridos y médico (Entrega 10b)

- Un soldado que se queda sin vida **cae herido**. No se mueve ni dispara, nadie le tira y muere a los 45 segundos.
- Los **explosivos** matan sin dejar herido. Un vehículo destruido tampoco deja heridos.
- El médico se arrodilla junto al herido y en 4 segundos lo levanta con el 40 % de su vida. Mientras lo atiende, el tiempo del herido se detiene.
- Sin órdenes, busca heridos a menos de 12 m del lugar donde lo dejaste y luego regresa. Al *avanzar atacando*, se desvía por ellos y después sigue. Con *mover* no se desvía, y con *mantener posición* solo atiende a quien tenga al lado.
- Clic derecho sobre un herido con un médico elegido: va por él, esté donde esté.
- Si no hay heridos, cura a los soldados que tenga a 6 m y lleven 6 segundos sin fuego, pero solo hasta el 70 %. Lo demás es trabajo del Hospital.
- El herido sigue contando entre las 50 tropas. Cuenta como baja solo si muere.
- El enemigo usa médicos con las mismas reglas: uno por cada 8 soldados, hasta 4.
- La marca del médico es una cruz blanca sobre el color de su bando. La cruz roja es un emblema protegido.

### Heridos a cuestas y prisioneros (Entrega 11d)

**Arrastrar a un herido**
- Quien arrastra va a la mitad de su velocidad y no dispara. El herido se sigue desangrando mientras lo llevan.
- **Con orden:** clic derecho en el herido sin médicos elegidos. El soldado más cercano lo lleva con tu médico o al Hospital, lo que esté más cerca; si no tienes ninguno, solo lo pone a cubierto. El Hospital levanta heridos sin médico, en 8 segundos.
- **Por su cuenta:** un soldado sin órdenes quita del fuego a quien cayó a menos de 12 m de su lugar, si hay un sitio claramente más protegido y al menos dos compañeros siguen peleando. Luego vuelve.
- Cualquier orden nueva, *alto* o *mantener* hacen que lo suelte en ese instante. Médicos, ingenieros y operadores de dron no arrastran.

**Rendirse**
- Se rinde quien está solo (nadie de los suyos a 14 m), con menos del 45 % de su vida, clavado por el fuego y con dos o más enemigos a la vista a 28 m.
- **Nunca se rinde quien tiene una orden por cumplir ni quien mantiene su posición (H).**
- Se arrodilla con una bandera blanca. Nadie le dispara y deja de contar entre las tropas.
- **Tomarlo:** basta con que un soldado enemigo a pie llegue a 3 m. El preso camina solo a la base de ese bando y al llegar cuenta lo que sabe: 40 suministros.
- **Rescatarlo:** uno de los suyos que llegue a 3 m lo libera, incluso cuando ya va preso.
- Si no hay enemigos a 25 m durante 30 segundos, se escapa y vuelve a pelear.
- Los soldados sin órdenes van solos por un rendido a menos de 10 m de su lugar, si no ven enemigos cerca, y vuelven.
- **Queda fuera:** ejecutar o canjear prisioneros, y que se rindan vehículos o quien está en una casa.

### Iniciativa (Entrega 11g)

Pedido del usuario el 2026-12-26: más autonomía. Un soldado **sin órdenes** decide además:

- **Apoyar:** si un compañero a menos de 25 m de su puesto pelea y él no tiene a quién tirarle, va a una cobertura desde donde sí pueda. Hasta tres contra el mismo enemigo.
- **Flanquear:** si su blanco está cubierto y al menos dos compañeros le tiran, uno solo lo rodea hasta un sitio donde el muro no lo tape. Ocurre poco: con 15 m de límite solo alcanza a rodear a enemigos próximos.
- **Replegarse:** con menos del 40 % de su vida y bajo fuego, se va a donde ningún enemigo lo vea. Si ya lo clavaron, no puede.
- **Límites:** nunca a más de 15 m de su puesto. Vuelve tras 6 segundos de calma. Quien cuida un punto de suministro no sale de él.
- **La orden gana:** cualquier orden la cancela en el mismo tick. **H (mantener) la apaga por completo**.
- No aplica a vehículos, médicos, ingenieros, operadores de dron, morteros ni a quien está en una casa: tienen su propio trabajo.
- El panel de abajo dice qué hace cada quien por su cuenta; F4 enseña el motivo y hasta dónde puede ir.

### Patrullar una zona (Entrega 11h)

Pedido del usuario el 2026-12-26: dejarlos patrullando y que registren edificio por edificio, con tácticas. Es una **orden** (P), no algo que hagan solos.

- **La zona:** P y clic marca 25 m a la redonda; arrastrando se escoge de 12 a 45 m. Antes de soltar se ven las casas que abarca.
- **Equipos de unos cuatro.** Cada uno toma la casa libre más próxima: dos equipos no van a la misma. Si uno se queda solo, se junta con otro equipo.
- **En cada casa:** se acercan dispuestos a combatir; la mitad cubre desde dos esquinas opuestas, que juntas ven las cuatro caras, y hasta tres entran. Adentro miran 3 segundos y siguen con otra.
- **Si hay enemigos adentro:** le tiran 5 segundos y luego unos lo fijan mientras los otros asaltan por la puerta. Si hace falta, entran también los que cubrían.
- **Al terminar** la zona avisan y vuelven a empezar, hasta recibir otra orden. **Cualquier orden la cancela en el mismo tick**, salvo mandar un dron.
- **No se atoran:** si en 40 segundos sin pelea (90 con ella) no llegan, dejan esa casa para la siguiente vuelta. No se detienen a sitiar edificios.
- Los malheridos cubren en vez de entrar. Médicos y vehículos acompañan sin entrar. Morteros, obuses, camiones y transportes no patrullan.
- Con menos de tres casas también recorren cuatro puntos de la zona.
- La computadora todavía no usa esta orden.

### Nombre, rango y ascensos (Entrega 10c)

- Cada soldado tiene nombre y apellido propios. No se repiten entre los que siguen en la partida. Los vehículos no llevan nombre ni rango.
- La **experiencia** sale de lo que cada quien aporta, no de dar el último tiro:

| Acción | Experiencia |
|---|---|
| Quitarle toda la vida a un soldado enemigo (en parte, si fue entre varios) | 10 |
| Lo mismo con un vehículo | 30 |
| Lo mismo con un edificio enemigo | 20 |
| Estar entre los fusileros que capturan un punto | 8 |
| Levantar a un herido (médico) | 10 |

- **Rangos:** Soldado, Cabo (15), Sargento segundo (40) y Sargento primero (80).
- **Cada ascenso da:** 3 % más de puntería, 2 % menos de pausa entre ráfagas y 10 % más rapidez para reponerse de la supresión. Parece poco, pero se acumula: en duelos contra un recluta, el cabo gana 60 de cada 100; el sargento segundo, 74, y el sargento primero, 78. El médico, además, levanta heridos 15 % más rápido. La vida no cambia: un veterano muere igual que un recluta.
- El rango se ve como galones amarillos junto a la barra de vida. Al ascender, la barra aparece unos segundos y un aviso lo dice.
- Un herido salvado conserva nombre, rango y experiencia. Si muere, se pierde para siempre: por eso vale la pena el médico.
- El enemigo asciende con las mismas reglas. Todo se guarda con la partida.
- **Queda fuera:** carácter de cada soldado, elegir mejoras y pasar veteranos de una misión a otra. Lo último es de la campaña.

### Tirador (Entrega 10d)

- Alcanza 60 m y ve a 62; los demás ven a 42. Cada tiro quita 60 de vida y tarda 4.5 segundos en dar otro. No dispara caminando y casi no daña vehículos.
- **Sigilo:** quieto y con 5 segundos sin disparar, solo lo descubre quien esté a menos de 18 m o un dron. Al caminar se ve como cualquiera.
- **Al disparar se delata:** el bando rival lo ve durante 3 segundos, esté a la distancia que esté.
- **Cómo responder:** cubrirse, que los soldados hacen solos; acercarse con casas de por medio; un dron, que lo descubre y lo ataca; otro tirador, o un blindado, al que casi no le hace nada.

### Operador de dron (Entrega 10d)

- Con D y clic, el dron vuela a ese punto y vigila 26 m a la redonda, por encima de casas y muros. Llega hasta 70 m del operador y su batería dura 45 segundos. Luego regresa y tarda 15 en estar listo.
- Con clic derecho sobre un enemigo a la vista, el dron se estrella contra él: 100 de daño, 300 contra vehículos y hasta la mitad a quien esté a menos de 2.5 m. El operador tarda 45 segundos en preparar otro, sin costo. Si lo pierde de vista, va a donde estaba y ahí lo busca.
- Mientras el dron vuela, el operador no dispara. Puede caminar.
- **Cómo responder:** fusileros, ametralladores y blindados le tiran solos si no tienen a otro enemigo enfrente. A un grupo es difícil llegarle; a un soldado solo, fácil. Si cae el operador, cae el dron.
- No daña edificios ni casas.
- El enemigo usa los dos con las mismas reglas: un tirador por cada 8 soldados, hasta 3, y un operador por cada 8, hasta 2. Si ve a un tirador, pide un operador antes que nada.
- **Interferencia** (Entrega 22): el Puesto de Mando (20 m desde sus muros), la base avanzada (16 m) y el camión de suministros (14 m) cortan la señal de los drones enemigos.
  - El que vigila regresa solo y entero; alcanza a ver lo que hay delante.
  - El que ataca cae tras entrar unos 6 m. Lo que quede más adentro está a salvo; la orilla, no. Si se sabe que va a caer, se avisa al mandarlo, pero la orden se cumple.
  - Con un operador elegido, una línea morada enseña la interferencia enemiga ya descubierta; con una base o un camión tuyo, la suya. No estorba a los drones propios.
  - La computadora no estrella drones contra lo que sabe protegido.
- **Queda fuera:** drones terrestres.

### Camión de suministros y camioneta (Entrega 10e)

- Los puntos siguen pagando igual que siempre. El camión trae **aparte** medio suministro por cada metro entre el punto y el Puesto de Mando: cerca trae poco y seguido, lejos trae más y se arriesga más. Desde 60 m, cada metro de más paga extra (Entrega 22): por uno y medio con el camión del Interior y por dos y medio con el del Litoral (Entrega 26).
- Con un camión elegido, sobre cada punto se lee lo que trae por viaje, también en los que aún no capturas.
- **Trabaja solo:** va al punto propio más cercano que no atienda otro camión, carga 8 segundos, regresa y descarga 4. Un punto admite un camión.
- **Obedece como todos.** Clic derecho en un punto tuyo: esa es su ruta. En cualquier otro lugar, o con *alto*, se queda ahí. Clic derecho junto a tu Puesto: vuelve a trabajar solo.
- **Emboscada:** no va armado ni blindado. Quien lo destruye cargado se queda con la mitad de lo que llevaba; lo demás se pierde.
- La **camioneta** corre 7.5 m/s y dispara en marcha a 36 m, pero cuatro fusileros la destruyen en menos de 12 segundos. Sus balas casi no dañan a un blindado.
- **Sin blindaje** quiere decir que las balas hacen su daño completo, también las del tirador. Un solo dron destruye a la camioneta; al camión lo protege su interferencia.
- El enemigo usa los dos con las mismas reglas. Tiene un camión por punto, hasta 2, y los manda al que más paga si no ve enemigos cerca, y si le destruyen uno espera 75 segundos para pedir otro. Sus camionetas, hasta 2, no van al asalto: acechan en tu punto más cercano a ellos y vuelven al taller si están dañadas.
- Los dos cuentan entre las 50 tropas y se reparan en el Taller.
- **Queda fuera:** munición, escoltas automáticas y puentes o caminos que se corten.

### Ingeniero y defensas (Entrega 10f)

| Defensa | Mide | Costo | Tarda | Qué hace |
|---|---|---|---|---|
| Costales | 4 m | 15 | 6 s | Cobertura baja por los dos lados. Se saltan a la mitad de velocidad. Caen con unos 250 de daño de explosivos |
| Alambre | 5 m | 15 | 6 s | Se cruza a la cuarta parte de la velocidad. Cae con 120 de daño de explosivos |
| Minas | 5 m, 3 cargas | 45 | 9 s | Hasta 90 a un soldado y 260 a un blindado. Solo estallan con el rival, que no las ve |
| Trinchera | 5 m | gratis | 24 s | Quien está dentro tiene 65 % de protección por todos lados y la mitad del daño de los drones. Los vehículos la cruzan a la mitad de velocidad. Los obuses la derrumban por partes |
| Erizos (19b) | 4 m | 25 | 8 s | Cualquier vehículo, también un tanque, pasa a 8 % de su velocidad o los rodea. A pie se cruza igual. Caen con 260 de daño de explosivos |
| Red (19b) | 4 m, y cubre 1 m a cada lado | 20 | 7 s | Atrapa al primer dron que se lance contra quien esté debajo, a pie o en vehículo, y se rompe. Cabe sobre una trinchera |
| Refugio (19b) | 3 m | 40 | 12 s | Solo sobre una trinchera propia terminada. A los de abajo les llega 15 % de lo que cae de arriba, en vez de 50 % |
| Zanja antitanque (25) | 6 m | 20 | 16 s | Cualquier vehículo la rodea o cruza a 5 % de su velocidad. A pie, a 45 %. No cubre a nadie. Las explosiones no la rompen: la rellena un ingeniero enemigo |

- **Ninguna cierra el paso:** nadie puede quedar encerrado. Los soldados rodean costales y alambre si el rodeo es corto.
- Se paga al empezar a trabajar, no al ordenar. Varios ingenieros juntos tardan menos. Una obra a medias no sirve, pero cualquier ingeniero propio la termina.
- Los blindados aplastan costales y alambre del rival. A camionetas y camiones, el alambre los frena.
- **Contra las minas:** un ingeniero las descubre a 10 m y las quita. Si una estalla, las demás de esa línea quedan a la vista.
- **Por su cuenta**, sin órdenes y sin enemigos cerca, el ingeniero termina obras propias, quita minas descubiertas a 12 m o menos y vuelve a su lugar. Si está quieto junto a un vehículo propio, lo repara (6 de vida por segundo).
- Cada bando tiene hasta 30 defensas, y aparte 60 tramos de trinchera.
- **Meterse en ella** (Entrega 24): un clic a 3 m o menos de una trinchera propia mete a todos los que quepan; antes había que atinarle y varios quedaban afuera. Las zanjas se cruzan y se unen, topan con un muro sin cancelarse, y se puede construir sobre una propia.
- **Trazar una línea** (Entrega 19a): arrastrando salen hasta 12 tramos seguidos, 60 m de trinchera. En diagonal va escalonada. Antes de soltar se ve en verde lo que cabe y en rojo lo que no, contando el dinero. Con varios ingenieros, cada uno empieza por un tramo distinto. Las trincheras que se tocan se unen.
- **Atrincherarse** (Entrega 19a): coma o su botón. Cualquier soldado a pie cava un pozo donde está, gratis y en 12 s, y queda cubierto como en una trinchera. Si lo atacan tira mientras cava, más lento. Hay hasta 40 pozos por bando, aparte de las 30 defensas: al pasarse se tapa el más viejo que esté vacío. Los del enemigo que cuidan una bandera también cavan.
- El enemigo lleva 1 o 2 ingenieros y fortifica sus puntos y su Puesto de Mando del lado por donde llegarías.
- **Queda fuera:** limpiar escombro, puentes y minas contra vehículos aparte.

### Humo automático de los vehículos (Entrega 25)

- **Quién:** tanque, blindado y transporte, de los dos bandos. La camioneta y los camiones no.
- **Cuándo:** al recibir un golpe con la mitad de su vida o menos. Si ya se aleja de quien le tira, desde 85 %.
- **Qué hace:** una nube de 5.5 m entre él y quien le tira, durante 12 s. Tapa la vista de los dos lados, también a drones y aviones. Tarda un minuto en tener otra; su tarjeta dice si está listo.
- **No cambia tus órdenes:** no lo mueve ni lo detiene. Con la orden de atacar a alguien no la suelta, porque dejaría de verlo.
- **Contra drones:** dos siguen destruyendo a un blindado, pero el segundo tiene que esperar a que se disipe el humo que hizo soltar el primero.
- No la gasta con golpes de menos de 1 % de su vida ni si le tiran a menos de 11 m, donde no taparía.

### Vehículos con peso (Entrega 27)

- **Arrancan y frenan poco a poco**, cada uno a su manera: la camioneta casi de golpe, el tanque y el obús despacio. Bajan la velocidad antes de una curva cerrada. La orden se sigue notando en el mismo instante.
- **Reversa:** si el lugar queda a menos de 10 m y atrás, retroceden en vez de dar la vuelta. Si están peleando con alguien de frente, hasta 25 m: así no le enseñan la parte débil.
- **Se les nota:** la carrocería se mece al arrancar, frenar y dar vuelta; levantan polvo en tierra y dejan marcas de llanta o de oruga que se quedan.
- Lo que pisan los frena de inmediato: ninguno pasa volando una zanja o un alambre por la velocidad que traía.

### Marchar juntos (Entrega 27)

- **Un pelotón llega junto.** Quien se adelanta afloja el paso y quien se atrasa lo aprieta un poco. Al *avanzar atacando*, lo mismo entre todos los de esa orden: los vehículos ya no llegan solos.
- Nadie se detiene a esperar, y quien venga de más de 25 m atrás no frena a los demás. Si les tiran o ven a un enemigo, cada quien vuelve a su propio paso.
- **Formarse en línea:** clic derecho y arrastrar. Se reparten a lo largo de la línea, viendo al mismo lado, con los de apoyo tres pasos atrás y los vehículos al fondo. Antes de soltar se ve el lugar de cada quien. Si junto a su lugar hay con qué cubrirse de ese lado, se corre un poco hasta ahí.

### Brincar bardas y tirarse al suelo (Entrega 27)

- **Los soldados brincan los muros bajos** cuando rodearlos es más largo. Tardan casi un segundo y no disparan mientras tanto. Los vehículos no.
- **Bajo fuego corren agachados.** Si los tienen clavados donde no hay con qué cubrirse, se tiran al suelo. Solo es cómo se ven: las reglas de cobertura y supresión son las mismas.
- Lanzar una granada y recargar tienen su propio gesto.
- **Queda fuera:** avanzar por saltos, una mitad cubriendo a la otra. Se hizo, se midió y se quitó: llegaban más tarde y con más bajas.

### Fuego de supresión (Entrega 29)

- **Suprimir (W y clic)**, con ametralladoras de a pie o montadas en un vehículo: barren un círculo de 4 m durante unas doce ráfagas, haya o no alguien a la vista. Arrastrando, la línea se reparte entre las que elegiste. Si no alcanzan, se acercan.
- **Para qué:** quien está ahí se queda clavado aunque tenga dónde cubrirse, y los demás pueden acercarse. Cinco fusileros y dos ametralladoras contra seis cubiertos ganan 6 de 42 combates sin la orden y 32 de 42 con ella.
- **Por su cuenta** no barren, pero siguen tirando 3 s a donde se les escondió alguien.
- Los que están clavados llevan su marca y su tarjeta lo dice. Cualquier otra orden la cancela en el mismo tick.
- **La computadora** la usa en Normal y Difícil al asaltar: una ametralladora barre a dos o más que se cubren mientras al menos tres de los suyos avanzan.

### Restos de vehículos (Entrega 29)

- Un vehículo destruido **deja su casco**, que arde cerca de dos minutos y luego humea.
- **Cobertura baja** alrededor. A pie y en vehículo se pasa más despacio; los tanques lo apartan y los explosivos lo deshacen.
- **Chatarra:** un ingeniero lo desarma en 10 s (clic derecho) y recupera 15 % de lo que costaba, sea de quien sea.
- Quedan 24 a la vez como mucho; después se quita el más viejo. No quedan en el agua.

### Explosiones, balas y cuerpos (Entrega 29)

- El fuego se vuelve humo, saltan tierra, astillas o nieve según el terreno, y el metal suelta chispas. Las balas pegan distinto en lámina, pared, tierra o cuerpo.
- **Trazadoras** del color de cada ejército: se ve de quién es el fuego sin buscar al tirador.
- Una explosión **avienta** a quien mata.
- La cámara se sacude un poco con lo que truena cerca. Se apaga en Opciones.

### Clima, sangre y muertos (Entrega 30)

Todo esto es solo cómo se ve y se oye: ninguna regla lo lee.

- **Clima de cada lugar:** cielo cerrado, humo y ceniza (Villa Salitre), llovizna con lodo y charcos (Valle de Varn), neblina de mar (Puerto Coral) o nieve. Un mapa generado trae el suyo. El viento se lleva el humo hacia donde sopla.
- **Lo que ya estaba:** hoyos de bombardeos viejos, coches y troncos que siguen ardiendo, artillería y ráfagas a lo lejos que no son de tu partida.
- **Sangre:** salpica por donde sale la bala, hace charco bajo quien cae y rastro cuando arrastran a un herido.
- **Los cuerpos se quedan** donde cayeron, hasta 220; después se van los más viejos. Quien murió en una explosión o entre llamas queda negro.
- **Los que no volvieron:** al terminar, la lista de tus muertos, con nombre, oficio, minuto y cómo murió cada uno.
- La sangre y los cuerpos se apagan en Opciones.

### Cuatro vehículos nuevos por bando (Entrega 33)

No son los mismos con otro color: cada ejército resuelve el mismo problema a su manera.

| Para qué | Guardia del Litoral | Mando Interior |
|---|---|---|
| Barrer un área | **Batería de cohetes** (460): 16 cohetes en 5 s sobre 12 m a la redonda, y 60 s de recarga | **Batería de tubos** (350): 11 en un camión de redilas, sobre 16 m, y 48 s de recarga |
| Cazar blindados de lejos | **Portamisiles** (290): un misil cada 10 s a 48 m; atina 8 de cada 10 | **Camioneta con cañón** (190): sin retroceso, cada 7 s a 40 m; atina 5 de cada 10, y también tumba casas |
| Reparar en el frente | **Taller móvil** (200): blindado, sobre orugas | **Grúa taller** (130): camión con pluma, sin blindaje |
| Llevar gente deprisa | **Arenero** (85): 10 m/s | **Mototaxi** (55): 9 m/s; una ráfaga lo deshace |

- **La salva se anuncia una sola vez:** un anillo del tamaño del área, no uno por cohete. Los que faltan salen seguidos al mismo lugar aunque ya no se vea a nadie, así que correr en cuanto suena salva la vida. A diez soldados en descampado les tumba a dos y a los demás los deja a medias; agachados o en trinchera, mucho menos. No puede tirar a menos de 38 m, y recargando no sirve de nada: es el momento de ir por ella.
- **Bombardear (W)** funciona igual que con el obús, pero gasta la salva completa.
- **El que caza blindados tira parado** y tarda un segundo o más en apuntar. Al frente dura poco: su lugar es detrás de una esquina con vista larga.
- **El taller móvil** repara a 0.6 de lo que repara un Taller. Los vehículos que se repliegan van con él si les queda más a la mano que la base. Parado junto a un vehículo destruido y sin que le tiren, lo desarma y le saca **el doble de chatarra** que un ingeniero.
- **Los ligeros** cargan a cuatro a la vista. Si les tiran, los de encima saltan, igual que del tanque. Sirven para llegar antes a una bandera lejana, no para pelear.
- **La computadora** los usa para lo mismo: manda en ligero a los que van por una bandera a más de 70 m y los baja 18 m antes; compra un cazablindados por cada blindado tuyo que haya visto, hasta dos; su taller móvil va detrás del asalto y busca a los dañados; cohetes y obuses se cuentan juntos, hasta dos.

### Tanque, mortero y obús (Entrega 10g)

**Tanque**

- Su cañón pega a 36 m y daña a todos los que estén a 2.5 m de donde cae. Dispara en marcha.
- De frente recibe el 70 % del daño y por detrás, el doble. Un cohete le quita su vida en 9 tiros de frente, 6 de lado y 3 por detrás.
- **Se frena con** cohetes por los lados, drones, minas y costales: la cobertura reduce el daño de su cañón. Cuatro antiblindaje (440) repartidos a los dos lados destruyen un tanque (520) en 35 de cada 40 combates. A las balas de frente casi no les hace caso.

**Mortero y obús**

- Tiran en curva, por encima de casas y muros. **Solo tiran por su cuenta a lo que alguien de su bando ve**, y buscan donde haya más enemigos juntos.
- La granada cae donde estaba el blanco. Un anillo en el suelo enseña dónde y cuándo: rojo si es enemiga. **Quien se mueve se salva.**
- La cobertura no sirve contra lo que cae de arriba; la trinchera quita la mitad.
- Al detenerse tardan en quedar listos: 2.5 s el mortero y 4 s el obús. En marcha no tiran.
- **Cada tiro los delata 3 segundos** aunque estén detrás de una casa. No pueden tirar de cerca: a menos de 14 m el mortero y de 30 m el obús.
- **Bombardear (W y clic):** cuatro tiros a un lugar, se vea o no. Si nadie lo observa, el tiro se desvía el doble. Si no alcanza, se acerca; si está demasiado cerca, avisa.
- **Se frenan con** un dron cuando se delatan, con camionetas o con soldados que lleguen cerca: cuatro fusileros (200) que alcanzan un obús solo (420) siempre lo destruyen.
- Sus granadas dañan casas y edificios de los dos lados del frente, pero nunca a tus propios soldados ni a tus edificios.

**El enemigo** lleva hasta 3 morteros, 2 obuses y 2 tanques. Los dos caros los pide cuando ya tiene un blindado o domina 3 puntos. Si un obús tuyo se delata, manda a cuatro soldados y a sus camionetas por él.

**Queda fuera:** munición, bengalas y tripulaciones.

### Bandos distintos (Entrega 10h)

Los dos bandos tienen las mismas clases de tropa y los mismos edificios, con números distintos:

| Mando Interior | Costo | Contra el Litoral | En qué es peor |
|---|---|---|---|
| Miliciano | 40 | 50 | Puntería 0.30 en vez de 0.45 |
| Ametrallador | 70 | 90 | Puntería 0.26 en vez de 0.32 |
| Antiblindaje | 90 | 110 | Puntería 0.42 en vez de 0.50 |
| Tirador | 105 | 130 | Puntería 0.72 en vez de 0.85 |
| Mortero | 95 | 120 | Sus granadas se desvían 4.2 m en vez de 3 |
| Médico e ingeniero | 65 | 80 | En nada |
| Operador de dron | 130 | 150 | En nada |
| Camioneta | 120 | 160 | En nada |
| Camión | 85 | 100 | De lejos trae menos: 105 en vez de 155 a 160 m. Hasta 60 m, lo mismo |
| Blindado viejo | 235 | 300 | Vida 500 en vez de 600, y peor puntería |
| Tanque viejo | 410 | 520 | Vida 680 en vez de 800, menos blindaje de frente y peor puntería |
| Obús viejo | 330 | 420 | Sus granadas se desvían 7 m en vez de 5 |
| Batería de tubos | 350 | 460 | 11 cohetes en vez de 16, y más abiertos |
| Camioneta con cañón | 190 | 290 | Atina menos, pega menos y llega a 40 m en vez de 48 |
| Grúa taller | 130 | 200 | Vida 240 en vez de 460, y sin blindaje |
| Mototaxi | 55 | 85 | Vida 100 en vez de 130, y más lento |

- También recluta más rápido: un miliciano tarda 6.5 s y un fusilero, 8.
- Su comandante pide camionetas antes (una por cada 6 soldados en vez de 10) y hasta 4 en vez de 2.
- Uno contra uno, el fusilero casi siempre le gana al miliciano. **Con el mismo dinero quedan parejos**, porque ellos son más. Conviene pelear desde cobertura y no dejarse rodear.
- **Se ven distintos:** el Litoral lleva casco, chaleco y uniforme completo; el Interior, gorra, cartuchera cruzada y pantalón de civil. Al empezar, un aviso dice contra quién peleas.
- El límite sigue siendo de 50 tropas para los dos.
- **Por qué los camiones** (Entrega 26): quien es más barato saca antes su primer pelotón y gana la carrera por los puntos. Con los 12 de Villa Salitre eso decidía la partida: el Interior ganaba 24 de 28. La ventaja del camión del Litoral crece con el tamaño del mapa, igual que ese problema, y casi no toca a Paso de Varn. También cuenta para los que llegan solos.
- Desde la 8c-1 se elige a cuál diriges.
- Desde la 33, los que cazan blindados y los que barren un área son armas distintas en cada bando.

### Dificultad (Entrega 8c-1)

Cambia cómo decide el rival. **En ninguna cobra más ni ve de más.**

| | Fácil | Normal | Difícil |
|---|---|---|---|
| Puntos que busca | 1 | Todos | Todos, y va antes por los lejanos |
| Primer asalto, desde | 10:00 | 7:50 | 5:30 |
| Descanso entre asaltos, al menos | 210 s | 150 s | 90 s |
| Avisa que se concentra, antes de salir | 75 s | 50 s | 30 s |
| Espera antes de ir por una bandera recién tomada | 150 s | 110 s | 60 s |
| Retira a los pelotones deshechos | No | Sí | Sí |
| Tropas para el primer asalto | 8 | 8 | 11 |
| Tropas que junta como máximo | 24 | 24 | 30 |
| Revisa la batalla cada | 4 s | 2 s | 1 s |
| Lanza granada o humo, como mucho, cada | No usa | 30 s | 20 s |

### Ciudades (Entrega 10i)

Se elige al abrir el juego. Cambian el terreno, no las reglas.

| Ciudad | Qué tiene | Cómo se pelea |
|---|---|---|
| Paso de Varn | Pueblo minero, río con tres puentes, campo abierto | De todo un poco |
| Puerto Coral (10i-1) | Canal con tres puentes, dos muelles con barco y grúas, seis bodegas, contenedores y barrios con palmeras | Los puentes deciden. Los contenedores tapan la vista y obligan a pelear de cerca; las avenidas son largas y las aprovechan tiradores y ametralladoras |

- **Las bodegas** se derrumban como las casas. Los contenedores, las grúas y los tanques de combustible no se rompen: son cobertura fija.
- **Tamaño** (2026-12-27): Villa Salitre mide 512 m; el Valle de Varn, el Valle nevado y los mapas generados, 256; Paso de Varn, Puerto Coral y Varn en invierno, 128, y quedan como mapas cortos. La lista lo dice en cada uno.
- **Nada suelto a media nada** (Entrega 18d): las casas dan a una calle y siguen su línea, las bardas cierran un terreno o unen dos casas, los árboles van en huerta, en cerca o en monte, y la ropa, los juguetes y los coches van junto a una casa.
- **Queda fuera:** barcos que naveguen, grúas que se muevan y tanques de combustible que exploten.

### Las dos ciudades principales (Entregas 12a a 12d)

Las pidió el usuario el 2026-12-26: dos mapas muy trabajados, basados en lugares reales de una guerra, lo más grandes que se pueda, donde se note que ahí vivía gente. Sustituyen a las ciudades que faltaban de la 10i.

**Tamaño: 512 m por lado,** 16 veces el terreno de un mapa de 128. La tarjeta del usuario aguanta 768 m, pero cruzarlos a pie llevaría más de cuatro minutos y con 50 soldados por bando quedarían vacíos.

Se toma la forma del lugar, no sus nombres ni un calco: el trazado se repite girado 180 grados para que sea justo. No se representan personas, unidades ni hechos reales.

| Ciudad del juego | Basada en | Qué se conserva | Cómo se pelea |
|---|---|---|---|
| Villa Salitre | Bajmut | Ciudad chica partida por un río angosto, centro de manzanas, barrios de casas, mina de sal y bodega de vino espumoso | Casa por casa, y los puentes deciden |
| Puerto Acero | Azovstal, en Mariúpol | Acería enorme junto al mar y a la boca de un río: altos hornos, naves, vías, patios de chatarra y escoria | Naves y pasillos largos, chimeneas como referencia y patios abiertos para tanques |

**Gente que ya no está.** Tendederos con ropa, juguetes y bicicletas tirados, un puesto de tacos con las sillas puestas, una cancha con porterías, una parada de camión, un tianguis a medio levantar, un parque con su kiosco, carteles de una feria y de un perro perdido, y coches con la cajuela abierta y maletas. Nada de esto estorba las órdenes: lo que cubre se ve como cobertura.

**Marcas inventadas, y graciosas.** Reemplazan en estas ciudades a los letreros serios. Van en anuncios de azotea, espectaculares, bardas, cortinas, toldos y camiones.

| Marca | Qué vende | Lema |
|---|---|---|
| Burbujón | Refresco | "Eructa con confianza" |
| Don Bigotes | Botana | "Más aire que papa" |
| El Último Suspiro * | Cantina y carnitas | "¡Comida que te mata antes que las balas!" |
| Municiones La Rápida * | Municiones y recargas | "Rápida, dura y entra directo" |
| Seguros "Si te vi" * | Seguros, funeraria y préstamos | "Si te vi... ¡no me acuerdo!" |
| Blindajes "El Concha" * | Blindaje y chalecos | "¡Para que no te la perforen!" |
| Ferretería El Tiroteo * | Ferretería | "Todo para arreglar tus problemas a balazos" |
| Clínica y Seguros Cero Supervivientes * | Clínica y seguros | "Pagamos antes de que te enfríen" |
| Farmacias El Remedio de mi Suegra | Farmacia | "Peor no te vas a poner" |
| Banco Casi Seguro | Banco | "Su dinero estaba aquí" |
| Celulares Sin Señal | Telefonía | "¿Bueno? ¿Bueno?" |
| Funeraria Hasta Luego | Funeraria | "Aquí lo esperamos" |
| Llantera La Ponchada | Llantas | "Nos vemos pronto" |
| Estética Ya Ni Modo | Peluquería | "El pelo crece" |
| Abarrotes Hoy No Fío | Tienda | "Mañana tampoco" |
| Gimnasio Mañana Empiezo | Gimnasio | "Desde 1998" |
| Colchones El Quinto Sueño | Colchones | "Llegue tarde con justificación" |

Las de asterisco llevan las ilustraciones que dio el usuario el 2026-12-27: van en espectaculares, azoteas, bardas, cortinas y banderolas. Tres de ellas tienen además un cartel que aparece pegado en las paredes de todas las ciudades.

Son inventadas por este proyecto y no imitan el nombre, los colores ni la letra de una marca real. Antes de vender el juego hay que buscarlas en el IMPI.

### Minimapa (Entrega 12a)

- Abajo a la derecha, en todos los mapas. Gira con la cámara: lo de arriba en la pantalla está arriba en él.
- Enseña bases, puntos, tropas, lo que alcanza a verse y el recuadro de la cámara. Nunca más de lo que el jugador sabe.
- **Clic** lleva la cámara, y arrastrando la pasea. **Clic derecho** manda a los elegidos, también encadenado con Mayús.
- Con A, D, W o P pulsada, el clic escoge ahí el lugar: avanzar, dron, bombardeo o patrulla.
- Un aro rojo señala a quien recibe fuego.

### Mapas generados (Entrega 11f)

La última ciudad de la lista, "Mapa nuevo", trae uno cada vez que se abre el juego.

- **Otro mapa** traza uno distinto. Cada uno tiene su **número**, del 1 al 999999: quien escriba el mismo recibe el mismo mapa.
- Miden 256 m por lado, con seis puntos de suministro. Dos de cada tres, más o menos, tienen un río con cinco puentes; los demás son campo abierto.
- Traen pueblos con sus calles, parcelas cercadas, huertas y monte.
- Cambian las bases, los caminos, los puntos, las casas y bodegas, los muros, los árboles y el nombre.
- **Son justos por construcción:** la mitad de un bando es la del otro, girada 180 grados.
- "Jugar otra vez" repite el mismo mapa, y una partida guardada abre siempre en el suyo.
- **Queda fuera:** elegir el tamaño o el estilo, y mapas generados de puerto.

### Informe final (Entrega 11e)

Al terminar, además del resultado:

- **Comparación** con el enemigo: tropas que llegaron y se perdieron, heridos salvados, prisioneros, puntos capturados y edificios.
- **Suministros:** de dónde salió cada uno y en qué se gastó. Lo de arriba suma siempre lo que quedó sin usar.
- **Gráfica** de tropas en el campo, con los edificios perdidos. Al pasar el cursor dice cuántas había.
- **Momentos clave:** la primera baja de cada bando, el minuto con más bajas de cada uno y los últimos tres edificios perdidos.
- **Tus más destacados:** los tres de más experiencia, aunque hayan muerto.
- **Los que no volvieron:** cada muerto con su nombre y cómo murió (Entrega 30).
- **Por tipo de tropa:** cuántos llegaron, cuántos se perdieron y a cuántos derribaron. Un botón enseña las del enemigo: la partida ya terminó y no hay nada que ocultar.
- Derribar no es matar: a un derribado lo puede levantar un médico. "Quien ya había caído" son los derribos de una mina o un proyectil cuyo autor ya no estaba.

### Opciones (Entrega 8c-1)

- Todas las teclas se cambian, menos Esc, los números de los grupos y Mayús, Ctrl y Alt. Si la tecla ya se usaba, las dos se intercambian y se avisa.
- Volumen general, del combate y de los avisos; pantalla completa; mover la cámara con los bordes y su rapidez.
- Pausar solo cuando el enemigo se concentra para atacar o contraataca (Entrega 31). De fábrica va apagado.

### Pelotones (Entrega 20)

El usuario pidió el 2026-12-27 que ya no se pueda llamar soldado por soldado.

- **Reclutar:** el Puesto, el Cuartel y la base avanzada solo ofrecen pelotones, con la tecla sola. Todo soldado viene en alguno: el médico y el ametrallador, en Asalto; el operador, en Drones, que es nuevo (un operador y dos fusileros). La base avanzada ofrece Fusileros, Asalto y Zapadores.
- **Los vehículos** se siguen pidiendo uno por uno, o en pareja con Mayús.
- **Junto a un Hospital propio** (9 m de su fachada, se ve el contorno al elegirlo) y con 6 s sin recibir fuego, todos se curan solos y al pelotón le llegan los que le faltan, de uno en uno, del mismo tipo que los caídos.
- Cada repuesto cuesta y tarda lo mismo que dentro de su pelotón (un fusilero, 45 y 4 s). Se cobra solo; sin suministros o con 50 tropas, espera. Si el pelotón se va antes, se devuelve.
- Basta con que uno del pelotón esté cerca. Un herido en el suelo aún cuenta: se puede salvar. Los prisioneros, no.
- Al partir un pelotón, cada parte queda completa con los que tiene. También se reponen los iniciales y los paracaidistas.
- **La computadora** sigue las mismas reglas y manda a su hospital a los incompletos que no tengan nada que hacer.

### Escuadras (Entrega 18b)

Quienes probaron el juego pidieron que la tropa no saliera de uno en uno. El Puesto, el Cuartel, el Taller y la base avanzada ofrecen grupos completos. En el juego se llaman pelotones.

| Escuadra | Quiénes |
|---|---|
| Fusileros | 4 fusileros |
| Asalto | 3 fusileros, ametrallador y médico |
| Cazatanques | 2 antiblindaje y un fusilero |
| Morteros | 3 morteristas y un fusilero que los cuida |
| Tiradores | 2 tiradores |
| Zapadores | 2 ingenieros y un fusilero |
| Drones | Operador de dron y 2 fusileros |
| Patrulla | 2 camionetas |
| Acorazada | Tanque y blindado |

- Cuestan 10 % menos que sus integrantes por separado, tardan la mitad y **salen todos juntos**. Cuentan completos para el tope de 50.
- La tecla del edificio pide el pelotón. En el Taller, sola pide un vehículo y con Mayús, la pareja.
- Clic en uno elige a toda su escuadra. Alt y clic, solo a él. Cada quien sigue cubriéndose y muriendo por su cuenta.
- El rival también las compra.
- **Partir o juntar** (Entrega 19a): con los que quieras elegidos, punto o su botón los hace una escuadra aparte, sin interrumpir lo que hacen. Uno solo queda suelto. El botón sale solo si cambiaría algo.

### Panel de mando (Entrega 13a)

- **Tarjetas:** una por elegido, con icono de su tipo, vida, rango y qué le pasa. Con más de 16 se juntan por tipo: cuántos son y cuántos están mal o bajo fuego.
- **Qué dice el estado,** de lo más urgente a lo menos: suprimido, flanqueado, bajo fuego, disparando, lo que hace (un herido, reparar, el dron), en marcha, en casa, a cubierto, en espera.
- **Grupos:** siempre al pie de la pantalla, en el mismo lugar. Punto rojo: tiene un herido por salvar. Ámbar: le disparan. El botón + forma uno con los elegidos.
- **Botones de órdenes:** solo salen las que los elegidos pueden cumplir. El que espera un clic en el mapa se enciende.
- **Iconos, textos y acomodo propios.** Ninguno viene de otro juego.

### Órdenes de combate (Entrega 13b)

- **Granada** (fusileros e ingenieros): una por clic, la lanza quien ya alcance (20 m) o quien esté más cerca. Pasa por encima de muros, árboles y costales, no de una casa. Tarda 0.9 s en estallar tras caer y un anillo dice dónde: quien se mueve se salva. No hiere a los propios. Cada soldado tiene otra a los 35 s.
- **A una casa** entra por la ventana: alcanza a todos los de adentro y a nadie de afuera. Hacen falta dos para limpiarla. A la casa casi no le hace nada.
- **Humo** (fusileros y médicos): 5 m a la redonda durante 18 s. Nadie ve ni tira a través de él, de ningún bando; a menos de 3 m sí se distinguen. También tapa a los drones. Los morteros tiran igual a un lugar. Cada soldado tiene otro a los 45 s.
- **Si no alcanza,** se acerca, la lanza y sigue con lo que hacía.
- **Alto el fuego:** no disparan hasta que se les mande pelear (avanzar, atacar, patrullar o bombardear) o se les dé fuego libre. Moverlos no lo cambia. Dentro de una casa sirve para emboscar: callados, solo los ven a 14 m. Quien asalta una casa con enemigos sí dispara.
- **Orientar:** cuidan un lado. El soldado busca el muro que tape de ahí; el que está en una casa cambia de ventana; el vehículo le da su blindaje y no voltea aunque le tiren por otro lado. Si van en camino, lo hacen al llegar. Alto o cualquier otro movimiento lo olvida.
- **El rival usa las dos,** con las mismas reglas: granadas contra quien se cubre o está en una casa, y humo para tapar a quien está clavado o carga un herido. Cada cuánto, según la dificultad.
- **Tus soldados no las lanzan solos:** se gastarían cuando no quieres.
- **Queda fuera:** humo de los vehículos, granadas que se devuelven y munición contada.

### Aire (Entrega 10j)

- **Hace falta un taller.** Se piden con sus botones de la derecha o con su tecla.
- **Ataque aéreo:** F6 y arrastrar por dónde cruza. Cuesta 220, espera 150 s entre uno y otro. El avión tarda unos segundos: los dos bandos ven la franja y los soldados sin orden se apartan. Deja caer 7 bombas que incendian; el fuego daña a quien se quede y mucho menos a quien está en una casa.
- **Helicóptero:** F7 y clic. Cuesta 260, espera 180 s. Cuida ese lugar 40 s, ve y dispara solo. Pedirlo otra vez mientras vuela lo mueve sin pagar.
- **Paracaidistas** (Entrega 19d): F12 y clic. Cuestan 330, esperan 200 s y piden taller y lugar para 5 tropas. Caen dos fusileros, ametrallador, antiblindaje y médico, ya en escuadra, a más de 45 m del Puesto enemigo y nunca en un techo o en el agua. Si derriban el avión antes, se pierden los que falten por saltar. Cada ejército tiene su avión.
- **Antiaéreo:** séptimo vehículo del taller, 170 (140 el del Interior). Alcanza a 62 m todo lo que vuela y lo prefiere sobre cualquier otro blanco. Los fusiles y las ametralladoras también tiran hacia arriba, hasta 32 m y solo si no tienen a nadie enfrente.
- **Volar el dron:** F8 o su botón, con un operador elegido. Se ve por la cámara del dron: W y S avanzan y retroceden, A y D giran, clic lo estrella contra el enemigo marcado, F8 o Esc lo sueltan. La batería y la señal son las de siempre y la partida sigue corriendo.
- **La computadora** pide las dos cosas en Normal y Difícil, contra lo que ha visto, y compra antiaéreos si le mandaste algo. Desde que puede salir su primer asalto (7:50 en Normal, 5:30 en Difícil) y cada 4 minutos deja de reclutar para juntar lo que cuestan. En Fácil no los pide. En Villa Salitre se ven varios por partida; en los mapas chicos, con menos ingresos, en cerca de la mitad de las partidas.
- **Queda fuera:** bombas guiadas, minas desde el aire, subir tropas al helicóptero, tirarle a quien va cayendo, aeropuertos y combates entre aviones.

### Por zonas (Entregas 15a a 15c)

- El mapa tiene 6 zonas. Empiezas con la de tu base; las demás tienen niebla y nadie entra, ni a pie, ni en vehículo, ni construyendo.
- **Preparación:** sin límite de tiempo y sin ataques. Se construye, recluta y acomoda. Cada preparación produce hasta 400 suministros.
- **Desbloquear siguiente zona:** solo las pegadas a una tuya. Si hay varias, eliges, la cámara te la enseña y confirmas.
- **Tregua** (Entrega 18a): al llegar al punto ya sin defensores hay 90 s para acomodarse, con la cuenta en pantalla. Corre solo mientras alguien tuyo esté ahí. Mientras corre tampoco avanza el contraataque. Quien no la necesite pulsa "Estamos listos: que vengan". Si pierdes el punto, la siguiente vez vuelve a haberla.
- **Arranque** (Entrega 21): empiezas con dos pelotones, fusileros y asalto. La primera zona trae la mitad de defensores y de oleadas, y solo de fusileros; la segunda, tres cuartos; y desde la tercera vienen completas.
- **Ataque:** elimina a los defensores y aguanta 2 minutos en el círculo de la bandera. A los 15, 55 y 95 s del contador llegan 3 oleadas, cada una mayor, avisadas 10 s antes con una flecha roja en la pantalla y en el minimapa.
- **Una oleada a la vez** (Entrega 21): mientras quede alguien de la que llegó, el contador se detiene y no viene otra. Al caer el último hay unos 40 s hasta la siguiente. A los 20 s, los que sigan tirando de lejos cargan al punto, para que no haya que buscarlos; si pasan 90 s, los que queden se van. Mientras peleas con una oleada tampoco avanza el contraataque.
- **El contador** se detiene con un enemigo dentro del círculo. Si te quedas sin nadie ahí 5 s, vuelve a empezar y la oleada se repliega.
- **Premio:** 200 suministros por la primera zona y 50 más por cada una siguiente.
- **Contraataques:** desde la segunda zona y solo mientras atacas. El primero, a los 3 minutos, y luego uno cada 4. Avisan 60 s antes y dicen a cuál van: siempre una que dé al enemigo. Si el enemigo se queda solo 20 s en el punto, la pierdes. Se recupera eliminándolo y aguantando 30 s, y hasta entonces no hay preparación.
- **Ganas** al tener las 6. **Pierdes** si cae tu Puesto de Mando, que solo se ataca si una zona vecina no es tuya.
- El enemigo no construye, no recluta ni cobra: llega con cada zona, oleada y contraataque. La dificultad cambia cuántos son.
- **Queda fuera:** ataques aéreos del enemigo y misiones distintas por zona.

### Varn en invierno (Entrega 14e)

- Es Paso de Varn, con las mismas casas y banderas, nevado. Se elige en el inicio.
- **El río está congelado:** a pie se cruza por donde sea, al 60 % de la velocidad y sin cubierta. Los vehículos siguen necesitando los puentes, así que tirar uno ya no detiene a la infantería.
- **La nieve frena** un 12 % fuera de los caminos, a todos por igual.
- Quien pasa deja huellas. Las del enemigo solo se marcan si alguien lo ve.
- **Queda fuera:** hielo que se rompe, frío que hiere y cambios de clima durante la partida.

### Fortín (Entrega 14d)

- **Construirlo:** F2 y clic a 20 m o menos de un apoyo: tu base avanzada terminada, u otro fortín ya unido y con gente. Cuesta 130 y tarda 20 s. Seis por bando como mucho.
- **Su gente:** tres soldados fijos que disparan solos con ametralladora hacia todos lados. No cuentan para el máximo de tropas ni se mueven.
- **Trinchera:** al terminarlo se cava sola la que lo une con su apoyo. Unido a la cadena llega un relevo cada 12 s; aislado, cada 30. Bajo fuego no llega nadie.
- **Cadena** (Entrega 23): los fortines se cuelgan uno de otro desde la base avanzada, y cada uno unido empuja la línea del frente. Si uno queda vacío, cae o lo toman, los de adelante quedan aislados: el relevo les tarda más y desde ellos no se construye otro. Se vuelve a unir ocupándolo o con uno nuevo en medio. Un fortín tomado al rival se suma a tu cadena si le alcanza.
- **Se ve:** con un fortín o la base avanzada elegidos, o al ir a poner uno, una línea verde une la cadena y un marco rojo señala al aislado.
- **Silenciarlo:** la obra para tres cuartas partes de las balas y menos de los cohetes y explosiones. A balas, 6 fusileros lo callan en unos 37 s, 8 en 28 y 12 en 16. Humo, morteros y tanque lo hacen más barato.
- **Vacío es de quien llegue:** un soldado a pie junto a él 3 s, sin rivales al lado. Con el fortín cambia de dueño su trinchera. También se puede derrumbar.
- **La computadora** también los construye, hasta el minuto 19: uno con 11 soldados, otro con 18 y otro con 26, cada uno por delante del anterior. No sigue si ve enemigos ahí ni a menos de 45 m del Puesto rival.
- **Puesto especial** (Entrega 24): uno por fortín, a escoger entre observador, mortero, enfermería y arma pesada.
- **Queda fuera:** meter soldados propios.

### Búnker (Entrega 25)

- **Construirlo:** Ñ y clic, a 20 m o menos de tu Puesto de Mando o de cualquier apoyo de la cadena de fortines. Cuesta 420 y tarda 45 s. Hasta dos por bando, aparte de los seis fortines.
- **Es un fortín más duro:** cinco soldados con ametralladora pesada, trinchera propia, relevos y puesto especial (observador, mortero o enfermería). También sostiene a otros fortines, y vacío es de quien llegue.
- **El concreto deja pasar** 8 % de una bala, 30 % de un cohete y 20 % de lo que estalla encima. Una granada de mano entra completa por la aspillera.
- **Medido:** 8 fusileros no lo callan en tres minutos, ni 3 antiblindaje, ni un tanque solo. Lo tumban o vacían 6 antiblindaje en 67 s, 2 tanques en 98 s y 2 obuses en 68 s.
- **La computadora** levanta uno frente a su Puesto desde el minuto 12, si tiene 18 soldados y nada más urgente que pagar. Medido entre dos computadoras: en Villa Salitre lo hizo alguna en las 16 partidas; en Paso de Varn, en 3 de 16.

### Casas por dentro (Entrega 14c)

- La casa se abre a la altura del pecho y se ve quién está en cada cuarto y qué ventana cuida, con muebles.
- **Cuándo:** si algún elegido está dentro, o al pasar el cursor sobre una casa con alguien a la vista. Al soltarla vuelve a cerrarse.
- **No delata:** si adentro hay un enemigo que nadie ve, la casa no se abre.
- Con gente a la vista en la azotea no se abre: taparía a los de arriba.
- Es solo dibujo: las balas y la protección no cambian. Se abren 8 casas a la vez como mucho.
- **Queda fuera:** pelear cuarto por cuarto, otros pisos y el interior de los edificios de las bases.

### Casas fortificadas y azoteas (Entrega 14b)

- **Fortificar:** con un ingeniero elegido, N y clic en una casa en pie, vacía o con gente. Cuesta 40, tarda 10 s y se paga al empezar. Sirve a quien la ocupe, también al rival si la toma.
- **Fortificada**, la casa entera para el 90 % de las balas y la dañada, el 75 %. Con el tirador en la puerta todavía para la mitad. Le entra el 60 % del daño.
- **Azotea:** clic derecho en la casa donde ya están los elegidos: suben, y otro clic los baja. Tardan 2 s. Solo las casas de techo plano y enteras tienen azotea; las bodegas y las de teja, no. Si la casa se daña, bajan a una ventana.
- **Arriba** ven 25 % más lejos y tiran 20 % más lejos. A cambio, no se esconden, el pretil solo para la mitad de las balas (65 % si está fortificada) y ningún techo los cuida de los morteros.
- **La computadora** fortifica las casas donde ya tiene gente. Sus soldados vigilan desde arriba y bajan cuando el fuego los clava. Refuerza dos casas de su lado como mucho y, a los 19 minutos, deja de reforzar y de subir: si los dos se atrincheran, la partida no se acaba.
- **Queda fuera:** morteros en azoteas y ver por encima de los muros.

### Conquista (Entrega 14a)

- Se elige en el inicio, en "Se gana por". Lo de siempre se llama ahora Destrucción.
- Cada 4 segundos, cada bandera dominada suma 1 punto y la central, 3. Gana quien llegue primero a la meta: 300 por cada bandera del mapa; si llegan juntos, el primero que se adelante. Destruir el Puesto de Mando rival también gana.
- **La central** es la bandera más pareja entre los dos Puestos. En los mapas sin una en medio son las dos más parejas, una de cada lado.
- Arriba al centro se ve cuánto lleva cada bando, lo que suma y quién gana si nada cambia. Avisa cuando al rival le falta menos de un minuto.
- **La computadora** toma primero la central, manda un equipo de captura más y dirige sus asaltos a la bandera ajena que más le conviene. Si ya tiene todas, va por el Puesto.

### Mapa vivo (Entrega 13c)

- **Frente:** cada lugar es de la bandera o base más próxima, hasta 75 m. Se pinta en el suelo al alejar la cámara y siempre en el minimapa. Solo con lo que el jugador ya vio.
- **Junto al cursor,** sobre un enemigo: "A tiro", o lo que lo impide (lejos y cuánto falta, algo o el humo lo tapa, alto el fuego, sus balas no le hacen nada, recarga). Con varios, cuántos sí y el motivo de los demás.
- **Con Ctrl,** alcance y visión de los elegidos, hasta doce.
- **Letreros** donde pasa: ganancias, capturas, bajas, heridos, ascensos.
- **Frases:** cortas y siempre por algo que pasa. Tres a la vez como mucho, y cada quien calla 14 s tras hablar. Solo las tropas propias: si el rival hablara, se delataría.

## 7. Contrato de obediencia

Es la regla más importante. La prioridad va de mayor a menor:

1. **Orden del jugador**
2. Reacción de supervivencia, que nunca cancela la orden ni abandona el destino
3. Comportamiento automático, solo sin orden activa

Reglas que se comprueban con pruebas automáticas:

- Toda orden se acusa en pantalla en el mismo cuadro y la unidad reacciona en 100 ms o menos.
- Con orden de *mover*, el soldado llega. Puede disparar en marcha, pero no se detiene a pelear.
- Si el destino es inalcanzable, va al punto alcanzable más cercano y lo indica.
- Al llegar, cada soldado ocupa la mejor cobertura a menos de 4 m del punto pedido. No se aleja más. El médico y el ingeniero son la excepción: hasta 12 m por un herido o una obra, y vuelven. Desde la 11d también quien arrastra a un herido o va por un rendido, solo mientras lo hace y solo sin órdenes. Desde la 11g, hasta 15 m por iniciativa propia, con las mismas condiciones.
- Sin órdenes, defiende su puesto y vuelve a él. No persigue por todo el mapa.
- Un comandante solo dispone de la reserva o, con permiso para todo, de quien esté en calma y sin órdenes. Una orden del jugador le quita a la unidad en el mismo tick (Entrega 32).

## 8. Controles

| Acción | Control |
|---|---|
| Seleccionar / arrastrar caja | Clic izquierdo |
| Todos los de un tipo en pantalla | Doble clic |
| Elegir a uno solo de su escuadra | Alt + clic |
| Quedarse con uno / quitarlo / ir con él | En su tarjeta: clic / Mayús + clic / clic derecho |
| Orden según contexto (mover, atacar, capturar) | Clic derecho |
| Formarse en línea | Clic derecho y arrastrar |
| Encadenar órdenes | Mayús + clic derecho |
| Entrar a una casa / salir | Clic derecho en ella / clic derecho afuera |
| Subir a un transporte | Clic derecho en él con soldados elegidos |
| Bajar de un transporte | Con él elegido, U o su botón; con Mayús, al llegar |
| Elegir a los que están dentro | Clic en la casa |
| Derribar una casa o un puente | Ctrl + clic derecho |
| Reparar un puente o un edificio, o apurar una obra | Clic derecho en él con un ingeniero |
| Atender a un herido | Clic derecho sobre él con un médico elegido |
| Llevarse a un herido | Clic derecho sobre él sin médicos elegidos |
| Tomar a un rendido o rescatar a uno tuyo | Mandar a un soldado a pie a su lado |
| Avanzar atacando | A, o su botón, y clic |
| Patrullar una zona casa por casa | P, o su botón, y clic; arrastrando se escoge el tamaño |
| Mandar el dron a vigilar | D, o su botón, y clic |
| Estrellar el dron | Clic derecho en un enemigo con un operador elegido |
| Volar el dron por su cámara | F8, o su botón, con un operador elegido. W, S, A y D lo mueven; clic lo estrella; F8 o Esc lo sueltan |
| Ataque aéreo | F6, o su botón, y arrastrar por dónde cruza |
| Helicóptero | F7, o su botón, y clic; otra vez, moverlo |
| Paracaidistas | F12, o su botón, y clic |
| Atrincherarse | Coma, o su botón; con Mayús, al llegar a donde van |
| Hacer una escuadra con los elegidos | Punto, o su botón |
| Bombardear un lugar | Con un mortero o un obús elegido, W, o su botón, y clic |
| Suprimir un lugar | Con ametralladoras elegidas, W, o su botón, y clic; arrastrando se reparten |
| Desarmar los restos de un vehículo | Clic derecho en ellos con un ingeniero |
| Lanzar una granada / humo | L / I, o su botón, y clic; con Mayús, varias |
| Alto el fuego / fuego libre | Y, o su botón |
| Cuidar un lado | O, o su botón, y clic hacia allá, o arrastrar |
| Poner una defensa | Con un ingeniero elegido, Z, X, V, B, G, F, J o {, o su botón, y clic. Arrastrando se traza una línea. R la gira; Mayús + clic pone varias |
| Quitar una defensa enemiga o terminar una propia | Clic derecho sobre ella con un ingeniero |
| Quitar una defensa propia | Ctrl + clic derecho con un ingeniero |
| Dar su ruta a un camión | Clic derecho en un punto tuyo |
| Construir Cuartel / Taller / Hospital / Base avanzada / Fortín / Torre / Búnker | C / T / M / K / F2 / F1 / Ñ, o su botón, y clic |
| Girar un edificio antes de ponerlo | R |
| Mejorar un edificio | Clic en él y en la mejora; otro clic mientras se prepara, cancelarla |
| Desmontar un edificio | Clic en él y dos veces en Desmontar |
| Más despacio / más rápido | − / +, o sus botones arriba a la derecha |
| Reclutar | Clic en el edificio y Z, X, V, B, N, G, F o J, o su botón |
| Pedirlo una y otra vez, o dejar de hacerlo | Clic derecho en su botón, o Ctrl + su tecla |
| Reclutar una pareja de vehículos | Con el Taller elegido, Mayús + la tecla, o su botón |
| Curar y completar un pelotón | Llevarlo junto a un Hospital |
| Punto de reunión | Clic derecho con el edificio elegido |
| Menú de pausa | Esc, o su botón. Con una orden a medias, primero la cancela |
| Guardar / cargar rápido | F5 / F9 |
| Volumen: 100, 60, 30 % y sin sonido | F10 |
| Alto / mantener posición | S / H, o sus botones |
| Replegarse a lo propio | Retroceso, o su botón |
| Dejar en reserva, para los comandantes / sacar de ella | Insert, o su botón |
| Designar a un comandante | Clic en el Cuartel, el Taller o el Puesto, y en Designar. También en su casilla de la radio |
| Contestar a lo que propone un comandante | Intro, sí / Supr, no; o sus botones en la radio |
| Ir a donde piden ayuda | Clic en la llamada, en la radio o en el minimapa |
| Ver dónde se concentra el enemigo | Clic en el parte del frente, arriba a la izquierda |
| Crear y llamar grupo | Ctrl + 1–9, o el botón + / 1–9, o clic en su icono. Dos veces: ir con él. Mayús + clic: sumarlo |
| Mover cámara | Flechas, bordes o arrastrar con botón central |
| Acercar / girar | Rueda / Q y E |
| Pausa con órdenes | Espacio |

La cámara no usa WASD porque A y S son órdenes. La pausa con órdenes ayuda a principiantes.

## 9. Estilo visual y sonido

Guerra sucia y creíble con modelos sencillos (cambiado en la 10a a pedido del usuario; antes era de colores planos). Se comparte el tono del género, no el arte de nadie: modelos y texturas son propios.

**Tono sobrio y crudo** (decisión del usuario, 2026-12-27, en la 30). Cielo cerrado, lodo, árboles quemados o partidos, humo de fondo y casi ningún color. El color fuerte queda para lo que hay que leer de un vistazo: de quién es cada tropa y qué está en peligro. La violencia se enseña con sus consecuencias, sin festejarla: nadie grita victoria, los muertos tienen nombre y se quedan donde cayeron. El mundo sigue siendo inventado: ningún país, símbolo ni víctima reales.

Los soldados tienen proporciones de adulto. Cada tipo conserva una silueta distinta. **Cada ejército tiene sus propios soldados, vehículos y aeronaves** (decisión del usuario, 2026-12-26): no son el mismo modelo con otro color.

| | Guardia del Litoral | Mando Interior |
|---|---|---|
| Quiénes son | Ejército regular, equipo parejo | Milicia numerosa, cada quien con lo suyo |
| Ropa | Camuflaje digital gris azulado, casco, chaleco y rodilleras | Caqui, lona y lana oscura: capotes, gorros, capuchas con máscara |
| Vehículos | De fábrica, angulosos, con blindaje a medida | Viejos o adaptados en un patio: lámina soldada, jaulas contra drones, costales, tambos, redes y números a brocha |
| Color | Azul verdoso apagado en banda, brazaletes y paneles | Ocre en paños, brazaletes y paneles |

**Interfaz** (2026-12-26, más sobria desde la 30). En la partida, placas casi negras de esquina recta, con una línea delgada del color de tu ejército. Ocre solo para lo elegido y los encabezados. Títulos en letra de plantilla, como la pintada en cajas y blindados. Unidades y edificios se piden por su retrato, tomado de su modelo 3D; las órdenes, por un símbolo. Nombre, costo y tecla siempre a la vista.

**Menús** (2026-12-27; rehechos en la 30). La portada es una calle destruida con cuatro soldados de tu ejército, humo que pasa y ceniza que cae; el nombre va en letra de plantilla gastada y las opciones son texto, sin cajas. Lo demás es papel sucio de lodo sobre esa calle a oscuras: tinta, sello rojo y orillas rotas. Nada de placas brillantes ni bordes de neón.

**Campañas políticas** (ilustraciones del usuario, 2026-12-27). Tres partidos inventados con su mascota: El Dinosaurio, El Rabioso y El Águila. Se pintan en una de cada cinco bardas largas; otra de cada cuatro solo está encalada y las demás llevan marcas. No llevan siglas de partidos reales, el sello de la autoridad electoral ni alusiones a víctimas.

**Ciudad mexicana en guerra** (decisión del usuario, 2026-12-25). Las casas son de pueblo y ciudad de México: azotea con tinaco y varillas, fachadas de color con guardapolvo, herrería, cortinas metálicas y letreros pintados. Encima llevan las marcas de una guerra actual: boquetes, hollín, ventanas tapiadas o con cinta, sacos, azoteas reventadas y escombro.

**Marcas ficticias por bando.** Cada lado de la ciudad lleva las del bando cuya base queda más cerca. El hospital se construye en la base, como los demás edificios.

| Giro | Guardia del Litoral | Mando Interior |
|---|---|---|
| Hospital | Salud Litoral | Salud Interior |
| Tienda | Brisa 24 | Pronto 24 |
| Farmacia | Farmacia Coral | Farmacia Sierra |
| Comida | Mariscos El Ancla | Carnes El Mezquite |
| Barrio | Abarrotes La Marea | Tortillería La Milpa |

**Daño en las bases.** Un edificio de base enseña la vida que perdió: hollín y manchas que crecen, humo gris desde el 25 % de daño, boquetes por los que se ve el otro lado desde el 35 %, y humo negro con llamas desde el 60 %. Al repararlo se limpia.

**Vehículos con historia** (33). A los vehículos se les cae la pintura en los filos, se oxidan por donde escurre el agua, juntan lodo abajo y hollín en los escapes; la lona, la madera y el hule se gastan distinto. Los del Interior se armaron con lo que había: el tanque lleva un techo de lámina contra drones, el blindado, costales y tablones, y el camión, láminas en las puertas.

**Unidades tapadas** (2026-12-27). Detrás de una casa se ve su silueta a rayas y del color de su bando. Antes eran manchas blancas que cubrían media batalla y no decían de quién eran.

**Sonido.** Cada arma tiene su voz, y se oye más bajo al alejar la cámara. Lo que el jugador no ve no suena: el oído no delata a un enemigo escondido. Lo que sí delata la vista, como una granada que viene, se oye antes de caer. Los avisos usan tonos de radio; no hay voces ni música.

No se usan nombres, logos ni emblemas reales, como el del IMSS: son marcas registradas y el juego se quiere vender. Antes de venderlo hay que buscar estos nombres en el IMPI.

## 10. Después de la base: campaña y mundo reactivo

Lo investigado en Defilade (soldados, vehículos, defensas, bandos, ciudades y modos) entra por partes en las entregas 10b a 10l de [PROGRESO.md](PROGRESO.md). Las reglas de cada una se escriben aquí antes de programarla.

**La campaña no se programa hasta que apruebes la base.** Se anota para que la arquitectura no lo impida.

- **Campaña "La cuenca de Varn"**: mapa de unos 15 sectores. Cada operación dura de 20 a 40 minutos. Terminarla rápido y bien lleva de 6 a 8 horas; explorando y recuperando sectores perdidos, días o semanas de sesiones.
- **Consecuencias**: soldados veteranos que sobreviven o mueren para siempre; edificios y puentes destruidos que siguen así al volver; un enemigo que refuerza donde más lo atacas.
- **Mundo reactivo en batalla**: cobertura que se rompe, árboles que caen, humo, fuego y civiles que huyen.

"Días o semanas reales" se interpreta como duración total de juego. No habrá esperas con reloj real como en los juegos de móvil.
