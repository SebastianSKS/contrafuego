# Arquitectura

Estado: vigente. Hecho hasta la Entrega 8a: mapa, cámara, simulación (`sim/simulacion.gd`), órdenes, rutas, movimiento en grupo, combate, cobertura, supresión, IA del soldado, comandante enemigo, suministros, puntos de captura, construcción, reclutamiento, guardado, vehículo blindado, Puestos de Mando, victoria y derrota, niebla de guerra, selección, y modelos y animaciones propios.

## 1. Regla central: dos mundos separados

```
 Entrada / IA enemiga            SIMULACIÓN (sim/)              PRESENTACIÓN (vista/)
 ─────────────────────   Orden   ─────────────────   Eventos   ──────────────────────
 clics, teclas, IA     ───────►  20 ticks/segundo  ─────────►  modelos, animación,
                                 datos puros                   sonido, interfaz
                                       │      lectura del estado
                                       └─────────────────────►  interpola a 60+ FPS
```

- `sim/` no usa nodos, física, `Input`, reloj del sistema ni azar global. Una prueba lo revisa buscando esos nombres en el código.
- La vista **lee** el estado, nunca lo modifica. Todo cambio entra como `Orden`.
- El jugador y la IA enemiga usan las mismas órdenes. La IA no hace trampa, tampoco en Difícil.

De aquí salen casi gratis las pruebas sin ventana, el guardado, las repeticiones y el multijugador futuro.

## 2. Carpetas

```
sim/         mundo, tick, unidades, azar con semilla
  ordenes/   ia/   mando/   combate/   rutas/   economia/   defensas/   casas/   terreno/   transporte/   drones/   aire/
guardado/    archivo de partida: firma, versión y migraciones
vista/       camara/  unidades/  mapa/  efectos/
interfaz/    HUD, menús, tutorial
audio/       reproduce sonidos a partir de eventos
datos/       Resources: unidades, armas, edificios, facciones, mapas, dificultades
arte/        modelos .glb listos para el juego y texturas (unidades/, edificios/, entorno/, texturas/)
herramientas/blender/   scripts que generan y exportan modelos
herramientas/mapas/     scripts que trazan las ciudades
herramientas/sonido/    scripts que recortan, mezclan y calculan los sonidos
inicio.tscn             lo primero que abre: elegir ciudad
principal.tscn          la partida
pruebas/     se ejecutan sin ventana
```

## 3. Datos

`DatosUnidad`, `DatosArma`, `DatosEdificio` y `DatosFaccion` son clases `Resource`. Agregar una unidad es crear un `.tres` que apunta a su arma y su modelo. Una prueba lo garantiza: carga una unidad inventada y comprueba que se mueve y dispara sin tocar `sim/`.

## 4. Movimiento sin atascos

1. El mapa es una rejilla de celdas de 1 m. Los vehículos tienen la suya, un metro más estrecha por lado (sección 4f).
2. `BuscadorRutas` usa el A* de Godot, que es rápido. La unidad sale de inmediato con la ruta celda por celda, y se enderezan hasta 6 rutas por tick.
3. `Formacion` reparte **un lugar propio** a cada quien y procura conservar la forma del grupo.
4. `Movimiento` hace que cada unidad esquive, haga fila y empuje a quien quedó encimado. De frente, cada quien se abre a su derecha.
5. Quien está quieto cede el paso y regresa a su puesto, rodeando a quien le estorbe.
6. Una vez por segundo se revisa si la unidad avanza. Si se desvió, recalcula. Si lleva más de 5 s detenida, se aprieta contra sus aliados hasta pasar.

**Costo de esa última regla:** en un atasco extremo dos aliados pueden encimarse un momento. Se prefiere a desobedecer. En la peor prueba, un hueco de 1 m con 100 soldados, hubo 0.76 casos por cada 100 revisiones de soldado.

No se usa `NavigationAgent3D` con `CharacterBody3D`: es más difícil de probar, de repetir igual y de escalar.

## 4b. Combate y visión

- **Una sola regla:** `MapaSim.vista_libre` decide quién ve y quién dispara. Revisa todas las celdas que toca la recta. Tapan los muros altos, edificios y árboles; el muro bajo, no.
- Cada unidad mira 4 veces por segundo, por turnos. Elige al enemigo ordenado, luego al que ya tenía y al final al más cercano.
- Un enemigo que se esconde se sigue viendo 1 segundo.
- Las balas impactan al instante; el cohete viaja y puede llegar cuando el blanco ya se movió, pero el acierto se decide al disparar.
- Cada orden es una `Tarea`. *Mover* nunca se detiene; *avanzar* se planta mientras tenga a quién disparar; *atacar* persigue, y si pierde al enemigo lo busca donde lo vio por última vez.
- La simulación anota eventos (disparo, impacto, baja) y la vista los dibuja.
- La niebla (`vista/niebla/`) es solo dibujo y se calcula en otro hilo cada 0.2 s. Los enemigos se ocultan según la simulación, no según la niebla.

## 4c. Cobertura y supresión

- **Cobertura:** cada celda guarda qué da cada uno de sus cuatro lados. El muro bajo evita el 50 % de los impactos; el muro alto, edificio o árbol, el 75 %. Solo protege si el tirador está a menos de 60° de ese lado y a 2 m o más.
- Hay que estar en la celda pegada al muro y quieto. Caminando no hay cobertura.
- **Flanquear** no es una regla aparte: es dispararle desde un lado que su cobertura no tapa.
- **Supresión:** de 0 a 1. Cada disparo enemigo que cae a menos de 2 m la sube. Completa, quita 60 % de puntería y 40 % de velocidad. Se repone tras 1 segundo sin disparos. Nunca detiene ni cancela una orden.
- Los números están en `MapaSim`, `Combate` y `Unidad`; cuánto suprime cada arma, en `DatosArma`.

## 4d. Edificios y final de la partida

- `Edificio` es aparte de `Unidad`: no se mueve ni se empuja. Su id es negativo, así que `objetivo` puede ser cualquiera de los dos sin confundirse.
- `Simulacion.crear_edificio` ocupa las celdas en `MapaSim`, y avisa a rutas e IA para que recalculen. Al destruirse, sus celdas quedan libres; la ruina es solo dibujo y se hunde a los pocos segundos.
- Se le apunta al punto de la fachada más próximo al tirador. Los soldados prefieren a otros soldados, salvo que les ordenen el edificio.
- `desenlace` queda vacío mientras se juega y guarda ganador y tick al terminar. Solo pierde quien pierde su núcleo: sin soldados todavía se puede reclutar. `principal.gd` deja de avanzar la simulación.

## 4e. Economía y construcción

- `Economia` (`sim/economia/`) guarda los suministros de cada bando, los `PuntoSuministro` y las obras. Se paga cada 4 s: 4 por el Puesto y 4 más por punto, es decir, 60 por minuto cada uno.
- **Capturar:** `dominio` va de -1 a 1. Un fusilero tarda 12 s en tomar un punto libre; tres, la mitad. Uno ajeno cuesta el doble porque primero hay que quitárselo al rival. Con soldados de los dos bandos dentro, nadie avanza. Si se van a medias, el avance se pierde poco a poco.
- **Construir** es una `Orden` más, con el edificio (índice en `Simulacion.construibles`) y su celda. La simulación la comprueba con `impedimento()`, la misma función que colorea la silueta, así que lo que se ve en verde es lo que se acepta.
- Reglas del lugar: a 20 m o menos de un edificio propio terminado, fuera de los puntos, sin soldados encima y **con una celda libre alrededor**. Esa última garantiza que nadie quede encerrado, y permite actualizar solo las rutas de esas celdas (`BuscadorRutas.cerrar_bloque`) en vez de las del mapa entero.
- La obra se paga al empezar, nace con el 10 % de la vida y la gana mientras avanza; el daño recibido no se perdona. Quien iba a pasar por ahí busca otro camino.
- Un edificio rival se ve y se puede atacar desde que un soldado propio lo descubre (`Edificio.descubierto`).
- **Reclutar** también es una `Orden`. Cada edificio tiene una cola de hasta 5, ya pagada; cancelar devuelve todo y perder el edificio pierde la cola. El soldado sale por el lado de su punto de reunión y recibe una orden de mover normal.
- Hay un máximo de 50 soldados por bando, contando los que están en cola: son los 100 que se miden en la sección 8.
- Agregar un edificio es crear su `.tres` con su modelo y sumarlo a la facción. Si es el cuarto, también lleva su tecla en `ControlOrdenes.TECLAS_CONSTRUIR`.

- **Hospital:** `DatosEdificio.cura` devuelve 6 de vida por segundo a los soldados propios a menos de 9 m que lleven 6 s sin fuego. Cada facción tiene el suyo, con las mismas cifras y otro modelo. El comandante lo construye con 12 soldados y manda ahí a los heridos sin tarea.

## 4f. Vehículos

- `DatosUnidad.es_vehiculo` activa todo lo de esta sección. Otro vehículo es otro `.tres`.
- **Rutas:** `rutas_vehiculo` es otro `BuscadorRutas`, donde una celda sirve solo si sus ocho vecinas están libres. Pasa por huecos de 3 m o más.
- **Construir nunca encierra a un vehículo:** si un edificio partiría su terreno en dos, no se permite. Los rincones de menos de 60 celdas que queden aislados se le cierran.
- **Movimiento:** gira el casco poco a poco y aparta a los soldados. Entre dos vehículos tiene la preferencia el más antiguo.
- **Garantía de llegada:** quien lleve 7 s sin avanzar deja de chocar con los vehículos que toca hasta dejarlos atrás.
- **Blindaje:** el daño se multiplica por `DatosArma.contra_vehiculos` (balas 0.1, cohete 3) y por 2 si entra por los 120° de atrás. Parado, encara a su blanco.
- **Cohetes:** solo ellos lo suprimen, y eso lo hace más lento y menos certero. No usa cobertura.
- **Blancos:** quien lleva cohetes prefiere vehículos; los demás, soldados. La orden del jugador siempre gana.
- **Reparación:** 12 de vida por segundo a menos de 9 m de un taller propio, tras 6 s sin fuego.
- **Comandante:** con taller, ahorra para un vehículo por cada 8 soldados, hasta 4. Recluta dos antiblindaje por cada vehículo que ha visto.

## 4g. Modelos

- Todo el arte 3D sale de los scripts de `herramientas/blender/`. **No se edita un `.glb` a mano:** se cambia el script y se corre `GENERAR_MODELOS.bat`, que tarda menos de un minuto. `VER_MODELOS.bat` los enseña.
- Los scripts trabajan en metros y con los ejes del juego: Y arriba y el frente hacia -Z. `comun.py` trae las piezas (cajas, tubos, perfiles, letreros).
- **Color:** el tono va en los vértices y el detalle, en las texturas de la sección 4i. El violeta de `comun.BANDO` es una marca: `Figuras` (`vista/figuras.gd`) lo cambia por el color de cada bando y guarda el resultado, así que hay una sola copia por bando. El cian de `comun.TELA` es la otra marca: se vuelve el tono del uniforme y lleva camuflaje.
- **Soldados:** un esqueleto y siete animaciones: quieto, apuntar, agachado, correr, avanzar y dos caídas. La vista elige cuál según el estado de la simulación. La velocidad de los pasos sigue a la del soldado, y una prueba revisa que los pies no patinen.
- **Blindado:** casco, torreta y rueda por separado. La vista gira la torreta y las ruedas.
- **Edificios:** cada archivo trae `base` y `alto`; el segundo es lo que se cae al derrumbarse. Una prueba comprueba que quepan en sus celdas. Lo de la obra está en la sección 4zq.
- **Pueblo:** `VistaMapa` arma las casas con piezas de `entorno.glb` en `MultiMesh`. Los daños salen de la posición, siempre iguales, y cada comercio lleva la marca del bando con la base más próxima. Es solo dibujo.

## 4h. Casas que se derrumban

- `Construccion` es la base común de `Edificio` y `Casa`: id, vida, zona y fachada. Combate dispara a cualquiera de las dos sin distinguirlas.
- Las casas salen del mapa: cada rectángulo de `B` es una. Sus ids van de -100000 hacia abajo, para no chocar con los edificios. `Simulacion.construccion(id)` busca en ambos.
- Derribar es la orden `ATACAR` con el id de una casa. Nadie apunta a una casa sin esa orden. Cuánto daño hace cada arma está en `DatosArma.contra_casas`.
- Al caer, sus celdas pasan a `ESCOMBRO`: se pisa, no tapa y da cobertura baja. Los vehículos no caben en él ni en las celdas que lo tocan (`MapaSim.estorba_a_vehiculos`), así que sus rutas no cambian.
- `BuscadorRutas.abrir_bloque` suma el hueco a la zona vecina. Solo revisa el mapa entero si une dos zonas. Una prueba exige que dé lo mismo que revisarlo todo.
- Se guarda el estado de cada casa. Las partidas anteriores no lo traen y se abren con el pueblo entero.
- **Dibujo:** las casas enteras comparten `MultiMesh`. Al dañarse, `VistaCasas` esconde sus piezas y le da un nodo propio. La vista compara estados en cada cuadro, por eso sirve igual al jugar que al cargar.

## 4i. Texturas y desgaste

- `texturas.py` calcula las imágenes de `arte/texturas/`, menos las bocanadas y las manchas, que son de `efectos.py`. Se rehacen con `GENERAR_MODELOS.bat`, como los modelos.
- **Suelo** (`suelo.gdshader`): `VistaMapa` hace una imagen con un píxel por celda que dice qué hay (tierra, pasto, cemento, tablas o agua). El shader mezcla ahí el dibujo fino de `suelo.png`. Ese dibujo trae la sombra del relieve ya pintada para el sol de `principal.tscn`: si se gira el sol, hay que cambiar `SOL` en el script.
- **Casas, árboles y edificios** (`superficie.gdshader`): grano, manchas, chorreaduras y mugre según el lugar en el mundo, así dos piezas iguales no se ven igual. Las piezas con `Malla.pared` llevan alfa 0 en los vértices: esas se descascaran hasta el ladrillo.
- **Unidades:** usan el material normal de Godot, que hace falta para la silueta tras las casas. El camuflaje es una textura; su orilla izquierda es blanca y ahí apunta todo lo que no es tela.
- **Humo** (`humo.gdshader`): planos que miran a la cámara, todos en un `MultiMesh`.
- **Cráteres** (`Crateres`): hasta 256 de la partida; el más nuevo reemplaza al más viejo. Los que ya estaban, en la 4zs. Son de la vista: no se guardan ni cambian la simulación.

**Anuncios ilustrados.** Los originales están en `arte/anuncios/originales/`. `python herramientas/anuncios/preparar.py` los recorta y los junta en `hoja.png`, y anota en `hoja.json` dónde quedó cada uno. `marcas.py` los pega con `Malla.imagen()`, que corre la U en 2: así sabe `superficie.gdshader` que esa cara va con la hoja y no con color por vértice. No agrega materiales ni órdenes de dibujo. Los tres carteles políticos están aparte, en `arte/privado/politicos/`, que Git ignora: traen siglas reales. Sin ellos el juego funciona igual; solo no se puede rehacer la hoja. Una marca nueva: su imagen en `originales/`, su recorte en `preparar.py`, su renglón en `ILUSTRADAS` y el número en `VistaCasas.MARCAS`.

## 4j. Heridos y médicos

- Lo lleva `Sanidad` (`sim/unidades/sanidad.gd`), después del combate en cada tick.
- Un herido sale de `Simulacion.unidades` y pasa a `Simulacion.heridos`. Es la misma `Unidad` con su id. Así ninguna regla de combate, captura u órdenes tiene que preguntar si alguien está herido, y al levantarse conserva su grupo.
- `Unidad.atiende` dice por quién va un médico; `Unidad.muere_en` y `atencion`, cómo va el herido. Solo uno lo atiende a la vez.
- Que una unidad sea médico es un dato: `DatosUnidad.sana`.
- La orden es `ATENDER`. Cualquier orden nueva borra `atiende`: el jugador siempre gana.
- Eventos `HERIDO` y `SALVADO`. `BAJA` sale solo al morir.
- El guardado sigue en la versión 1: las partidas anteriores se abren sin heridos.

## 4k. Nombre y rango

- `Escalafon` (`sim/unidades/escalafon.gd`) tiene los rangos, los umbrales, lo que da cada acción y lo que mejora. No guarda nada: los datos van en `Unidad`.
- Los nombres salen de `datos/nombres.tres` según la semilla y el id. No gastan el azar del combate.
- Cada impacto lleva `autor`, el id de quien disparó. Si ya cayó cuando llega el cohete, nadie gana la experiencia.
- Evento `ASCENSO`. `BAJA` y `SALVADO` dicen de quién se trata, porque al leerlos el soldado puede ya no existir.
- Las partidas anteriores se abren con soldados rasos y les ponen nombre.

## 4l. Tirador y drones

- El tirador es un `DatosUnidad` con `sigilo` mayor que 0. `Combate.escondida` dice si lo está; `Unidad.disparo_en` guarda cuándo tiró por última vez. Al disparar, `visto_hasta` se adelanta 3 segundos sin mirar distancias.
- Un dron **no es una `Unidad`**: vive en `Simulacion.drones`, como los heridos viven en `heridos`. Vuela, así que rutas, choques, cobertura, tropas y captura no deben contarlo.
- `Vuelo` (`sim/drones/vuelo.gd`) lo mueve, mira desde arriba y lo estrella. Quién le tira lo decide `Combate`, con `DatosArma.contra_drones`. Comparte los ids de las unidades: `punto_de_mira` sirve igual para los dos.
- `Orden.Tipo.DRON` no es una `Tarea`: el operador sigue con lo que hacía. Si hay varios operadores elegidos, va uno solo, el más próximo.
- Eventos `DRON_CAE` y `DRON_ESTALLA`. Que regrese no avisa a nadie.
- En la niebla, un mirador con visión negativa ve por encima de todo.
- `VistaDrones` los dibuja al doble de su tamaño real, con una marca en el suelo: en vista isométrica no se sabría sobre qué están.

## 4m. Camiones y camionetas

- **Interferencia (22):** `interferencia` (metros) en `DatosEdificio` y `DatosUnidad`; con más de 0, cualquiera la emite. `Vuelo.emisores()` los junta, `_se_corta()` decide y `Vuelo.llega()` responde antes de lanzar, para el aviso y para el comandante. `Dron.cortado` se guarda.
- `Acarreo.LEJOS` y `DatosUnidad.extra_lejos` dan el pago extra; cada ejército tiene el suyo (26). `Comandante._repartir_camiones()` elige punto con una orden común.

- `Acarreo` (`sim/economia/acarreo.gd`) mueve los camiones. Un camión es un `DatosUnidad` con `carga_por_metro` mayor que 0. Solo actúa si la unidad no tiene `tarea`: así la orden del jugador siempre gana.
- `Simulacion._aplicar` avisa a `Acarreo.ordenar` y `Acarreo.detener`, que deciden si después de la orden sigue trabajando (`Unidad.acarrea`) y en qué punto.
- El botín se reparte en `dar_por_muerta`, y el evento `BAJA` dice cuánto. `ENTREGA` avisa de cada descarga.
- `DatosUnidad.blindado` separa dos cosas que antes eran una: `es_vehiculo` es cómo se mueve y `blindado`, si las balas le hacen poco.
- Quien no combate lleva `sin_arma.tres`, de alcance 0. Así ninguna regla de combate necesita preguntar si hay arma.
- `ModeloVehiculo` (`vista/unidades/modelo_vehiculo.gd`) sirve a los tres: ruedas, torreta y carga son datos de su escena.

## 4n. Ingeniero y defensas

- Cada defensa es un `DatosDefensa` (`datos/defensas/`), y `DatosUnidad.defensas` dice cuáles sabe levantar una unidad. Agregar otra es un `.tres` y una pieza en `entorno.glb`: los botones, las teclas y la computadora la toman de esa lista.
- `Ingenieria` (`sim/defensas/`) hace todo: construir, quitar, reparar, descubrir y hacer estallar. Guarda qué `Defensa` hay en cada celda.
- El efecto sobre el terreno va en `MapaSim.fortificar`: freno, parapeto y zanja. No cambia el tipo de celda, así que quitarla deja el terreno como estaba y las zonas conectadas no se recalculan.
- `Cobertura.TRINCHERA` vale por los cuatro lados de su propia celda, a diferencia de un muro, que vale para las vecinas.
- `BuscadorRutas.pesar` hace más cara la celda para A*, y `atajo_libre` impide que al enderezar la ruta se pise lo que la ruta rodeaba. Los vehículos no rodean.
- Las tareas de `Simulacion.CON_ENCARGADO` no terminan al dejar de caminar: alguien más las da por cumplidas.
- Las minas que un bando no conoce no se delatan: `impedimento` las ignora, y la obra que se ponga encima las retira.

- **Dos capas** (19b): `DatosDefensa.techo` va en `_techos` y no toca el terreno; lo demás, en `_de_celda`. `sobre_zanja` pide una trinchera debajo y se va con ella. `en_zanja()` dice cuánto llega de lo que cae de arriba y lo usan combate, drones y aire.
- `freno_vehiculos` se guarda en `MapaSim` por celda, con un metro de margen porque un vehículo mide más de una. Pesa en las dos rutas de vehículos. `Movimiento._revisar_atasco` baja lo que exige avanzar ahí: sin eso, un tanque entre erizos se daba por atorado y volvía a empezar.
- `Ingenieria.trazo()` parte una línea en tramos rectos que se tocan. Es estática y sin azar; el control la usa para la silueta y para las órdenes, así que sale lo que se vio.
- **Pozos:** `Ingenieria.POZO` no está en ningún catálogo: lo pone la orden `ATRINCHERARSE`, que atiende `_cavar`. Quien cava sí dispara.
- `VistaDefensas` arma cada trinchera por celdas: fondo siempre, lado donde no sigue otra y esquina donde faltan dos lados. La rehace cuando cambia quién tiene al lado.

## 4o. Tanque y artillería

- Todo sale de `DatosArma`: `radio_explosion` hace que un proyectil dañe alrededor; `indirecta`, `alcance_minimo`, `dispersion` y `preparacion` hacen a la artillería. `DatosUnidad.dano_de_frente` es el blindaje de proa. Otra pieza es un `.tres`.
- `Combate` aparta a quien tira en curva (`_elegir_blanco_lejano`, `_disparar_curvo`): no pide línea de tiro, pide que su bando vea el blanco. `Combate.a_distancia` es la única cuenta de alcance.
- Un proyectil en vuelo lleva en `explosion` lo que hará al caer, en datos sueltos y no el Resource: así se guarda y vale aunque quien disparó haya muerto. Las partidas viejas no lo traen y siguen abriendo.
- El cañón vuela raso: la cobertura cuenta desde donde se disparó o desde donde estalla, la que más proteja. Lo que cae de arriba la ignora.
- `Orden.BOMBARDEAR` está en `CON_ENCARGADO`; `Tarea.objetivo` lleva los tiros hechos.
- El suceso `DISPARO` de un tiro curvo trae `llega` y `radio`: con eso `VistaOrdenes` pinta el anillo y `VistaCombate`, la curva. La vista no calcula nada de la simulación.

## 4p. Facciones

- `DatosFaccion` reúne lo de un bando: nombre, color, descripción, `puesto`, `edificios` y las cuotas de camionetas de su comandante. Lo que recluta cada edificio está en el edificio, así que cada bando tiene sus propios `.tres` de Cuartel, Taller y Puesto. Otro bando se agrega solo con datos.
- Los del Mando Interior terminan en `_interior.tres` y sus modelos, en `_interior.glb`. Los hace `soldado.py` con las mismas animaciones y otra ropa (`generar.py -- interior`).
- Lo que los dos comparten en datos (aeronaves, defensas, fortín) cambia de cara con `modelos_propios` y `retratos_propios`, dos diccionarios de "lo común" a "lo mío". Se leen con `modelo_de()` y `retrato_de()`.
- La simulación no sabe de facciones: solo ve `construibles` y los Resources de cada unidad.
- `Comandante._lugar_para` busca sitio con el rival siempre "adelante", para que las dos bases construyan en espejo. Antes una ponía el Cuartel hacia el frente y la otra, detrás. Una prueba lo revisa.

## 4q. Ciudades

- Cada una es un `DatosMapa` en `datos/mapas/`. Paso de Varn se hizo a mano; las demás las traza un script de `herramientas/mapas/` (`python herramientas/mapas/puerto.py`), que escribe el `.tres`. `dibujo.py` copia cada cosa girada 180 grados, así los dos bandos reciben lo mismo.
- Símbolos: `.` suelo, `=` camino, `P` puente, `~` agua, `+` muro bajo, `#` muro alto, `B` casa, `T` árbol, `,` patio de concreto, `:` asfalto y `X` estorbo. Los tres últimos llegaron con el puerto. `X` no se cruza, tapa la vista y cubre; lo que se ve ahí es un adorno.
- **Aspecto:** `DatosMapa` dice qué árboles salen, si el agua es de mar y qué adornos hay (grúas, barcos, tanques). Los adornos son solo dibujo.
- **Marcas:** `DatosMapa.marcas` nombra la familia de letreros de toda la ciudad; vacía, cada lado lleva las de su bando. Las familias están en `VistaCasas.MARCAS` y las piezas en `herramientas/blender/marcas.py`. Agregar una marca es sumar un renglón ahí y subir su cuenta. Las que están en `CON_ANUNCIOS` también pintan los muros altos de 6 m o más: cada anuncio son seis piezas de 1 m, una por celda, para que se rompa junto con su pedazo de muro.
- **Bardas de campaña:** `CAMPANAS` en `marcas.py` da las piezas y `VistaMapa._muros` escoge con la posición de la barda, sin azar: siempre las mismas en cada mapa.
- **Huellas de la gente:** las piezas salen de `herramientas/blender/gente.py` y las reparte el final de `herramientas/mapas/salitre.py` con su propio azar, para no mover la ciudad. `cabe()` cuida la base, los puntos y lo ya puesto. Entre estorbos de un mismo grupo, 5 m: más juntos, el combate encarece el tick.
- `VistaMapa` reconoce por la forma: un bloque de `#` de dos metros o más de ancho son contenedores, y una casa de 10 metros o más por lado es una bodega. Se derrumban con las reglas de cualquier casa.
- **Agregar una ciudad:** crear su `.tres` y sumarlo a la lista `ciudades` de `inicio.tscn`. `prueba_ciudades.gd` la toma de ahí: revisa que sea justa, sin rincones encerrados, que lo que estorba se vea, que los grupos con vehículos la crucen y que las partidas terminen.
- `Principal.ciudad` recuerda la elegida, y por eso "Jugar otra vez" repite ciudad. Una partida guardada abre siempre la suya.

## 4r. Mapas grandes

- `PiezasMapa` reparte las copias de cada pieza en cuadras de 32 m, cada una con su `MultiMesh`: Godot descarta las que no se ven. Con uno solo por pieza se dibujaba el mapa entero en cada cuadro. Se probaron cuadras de 16, 32 y 64: con 64 baja de 114 a 84 FPS al alejar la cámara, y con 16 casi no mejora y se duplican las órdenes a la tarjeta. Las piezas que en todo el mapa suman menos de 60 000 triángulos van en cuadras de 128 m: en ellas cuesta más pedir el dibujo que dibujar de más.
- `Movimiento._ruta_compartida`: en viajes de más de 90 m, el primero de un grupo busca el camino entero y los demás solo su entrada y su salida. Los caminos se olvidan en cada tick, así que no van en el guardado, y `BuscadorRutas.cambios` los invalida si algo se construye o cae en ese tick.

## 4s. Soldados dentro de casas

- `Guarnicion` (`sim/casas/`) mete, asoma y saca. `Unidad.dentro` es el id de la casa, y se guarda. Las ventanas no se guardan: `Casa.ventanas()` las calcula de la forma de la casa, igual que `VistaCasas` las dibuja.
- Mientras está dentro, la posición de la unidad es la de su ventana. No la mueve `Movimiento` ni reserva casillas, y `IASoldado` no la reacomoda.
- Para mirar usa la fachada que da a cada enemigo; para disparar necesita una ventana libre con línea de tiro (`ventana_para`). Todo lo que reduce su daño pasa por `Combate.cubierta_contra` y `Guarnicion.proteccion`.
- `Simulacion._caer` llama a `aplastar`: los de dentro pasan a heridos.
- `VistaCasas.puesto_en` dice en qué ventana y piso se dibuja. El segundo piso es solo aspecto: la simulación no tiene alturas.
- `Comandante._guarnecer` manda uno por decisión y `_sacar_de_casas` responde a los del rival que ve.

## 4t. Muros, árboles y puentes que se rompen

- `MapaSim.rompible` dice qué celdas se rompen; se calcula al leer el mapa. `Celda.TRONCO` y `Celda.VADO` no vienen en los mapas: las pone `Destrozos` (`sim/terreno/`).
- `Destrozos` acumula los golpes por celda y rompe al final del tick, después de moverse y disparar. `rotas` solo crece: `VistaDestrozos` la lee en orden y con ella se rehace el mapa al cargar.
- `Puente` es otra `Construccion`, con ids desde -200000. `Simulacion.construccion` lo devuelve en pie, así que atacarlo usa lo mismo que una casa.
- `rutas_tanque` es una tercera cuadrícula: también sirve la celda donde solo estorba algo rompible, con cuatro veces su peso. Quien use rutas de una unidad debe pedirlas con `Simulacion.rutas_de`. Para aparecer o estacionarse, un tanque usa las de vehículo.
- Nada de esto vuelve a marcar el mapa entero, que tarda más de 100 ms: `abrir_bloque` une zonas y `cerrar_celdas` solo recorre el lado que quedó aparte. Una prueba compara el resultado con revisar todo.

## 4u. Transporte y base avanzada

- `Transporte` (`sim/transporte/`) sube y baja. Quien sube sale de `Simulacion.unidades` y pasa a `a_bordo`, con `Unidad.transporte` = id del vehículo. Es el mismo arreglo que `heridos`: nada de lo que recorre `unidades` necesita saber que existe.
- Por eso `Simulacion.unidad(id)` da null para quien va a bordo. Quien guarde ids (grupos del jugador, grupo del comandante) debe contar con ello.
- Las listas solo cambian al final de `Transporte.avanzar`, nunca mientras se recorren. `poner_en_tierra` reparte el lugar con `Formacion`, como cualquier orden.
- `dar_por_muerta` de un vehículo llama a `perder`; el evento BAJA trae cuántos iban (`pasajeros`).
- `DatosUnidad.plazas` hace transporte a cualquier vehículo y `DatosEdificio.avanzada` cambia la regla de cercanía: no hay nombres en la lógica.
- `DatosUnidad.encima` (19c) marca a los que llevan gente a la vista: `es_transporte()` los deja fuera de lo que la computadora usa para mover tropa, y `lleva_tropa()` no. `VistaUnidades._sentar` los dibuja con el casco.
- `Comandante._embarcados` guarda aparte a los que suben, fuera de `_grupo`, y los devuelve al bajar.

## 4v. Heridos a cuestas y prisioneros

- `Rescate` (`sim/unidades/rescate.gd`) mueve a quien arrastra; `Unidad.arrastra` es el herido y `sujeta`, que ya lo tiene. El herido sigue en `heridos`: solo cambia su posición, así que médicos y reloj no se enteran.
- Con orden es una tarea `ARRASTRAR`, de las que llevan encargado. Sin orden no hay tarea: por eso cualquier orden lo interrumpe sin casos especiales.
- `Simulacion._dejar_a_quien_ayuda` se llama al empezar cualquier tarea, en ALTO y en MANTENER. Es el único lugar que suelta por una orden.
- `Cautivos` (`sim/unidades/cautivos.gd`): quien se rinde sale de `unidades` y pasa a `rendidos`, el mismo arreglo que `heridos` y `a_bordo`. Nada que recorra `unidades` puede dispararle ni darle órdenes.
- El preso camina con su propia ruta, sin `Movimiento`: no empuja ni estorba a nadie, así que no puede atorar a un grupo.
- `_buscar` mira primero lo barato (distancia, bando) y deja al final la ruta caminando; cada soldado lo hace 2 veces por segundo y solo si hay heridos o rendidos.
- `Comandante._arrastrar_heridos` e `_ir_por_rendidos` dan órdenes normales a un soldado libre fuera del grupo de asalto, una por decisión.
- El arma del preso se encoge en `ModeloSoldado`: enterrada no basta, porque lo tapado se dibuja en silueta.
- El guardado sigue en la versión 2: las partidas anteriores se abren sin rendidos.

## 4w. Iniciativa

- `Iniciativa` (`sim/ia/iniciativa.gd`) decide apoyar, flanquear y replegarse. `Unidad.iniciativa` dice cuál; mientras no sea 0, `IASoldado` no lo toca.
- `ancla` no cambia: es a donde vuelve y desde donde se mide el límite. No crea tareas, así que para todo lo demás sigue siendo alguien sin órdenes.
- `_dejar_a_quien_ayuda` también la cancela: es el único lugar donde una orden interrumpe lo que se hace por cuenta propia.
- Cada soldado lo piensa 2 veces por segundo y espera 3 s si no halló nada. Los sitios con cobertura a 15 m se calculan una vez por celda y se olvidan cuando cambia el mapa; línea de visión y ruta se comprueban solo en los mejores.

## 4x. Patrullas

- `Patrullas` (`sim/patrullas/`) lleva cada `Patrulla` de `Simulacion.patrullas`: zona, casas registradas y, por equipo, su parada y su paso (acercarse, cubrir, entrar, registrar). Se decide cada 10 ticks.
- `Unidad.patrulla` y `Unidad.equipo` dicen a cuál pertenece. `_aplicar` pone `patrulla` en 0 con cualquier orden menos `DRON`: es lo único que hace falta para cancelarla. La patrulla sin nadie se borra sola.
- Solo reparte tareas normales, AVANZAR y ENTRAR, con `asignar`. Movimiento, combate y guarniciones no cambian, salvo una regla en `Combate._tiene_que_parar`: quien patrulla no se planta a tirarle a un edificio.
- `Tarea` de tipo PATRULLAR nunca queda activa: `_empezar` la cambia por la pertenencia. Así se puede encadenar con Mayús.
- Se guarda completa. Las partidas anteriores cargan sin patrullas, sin migración.

## 4za. Mapas de 512 m y minimapa

- **Abrir un mapa** recorre las celdas en bloque (`PackedByteArray.find`, tramos y tablas) y no una por una con `Vector2i`. `MapaSim.pisables()`, `rompibles()` y `estorbos_de_vehiculo()` son la versión de todo el mapa de `es_transitable()`, `rompible()` y `estorba_a_vehiculos()`: si cambia una, cambia la otra.
- `BuscadorRutas._pisables()` y `_encoger()` hacen lo mismo que `_se_pisa()` y `_revisar_despejadas()`, que siguen sirviendo para los cambios chicos a media partida.
- `Minimapa` (`interfaz/`): el plano es una textura de un píxel por metro (`PlanoMapa`), oscurecida con la textura de la niebla. Las tropas van en otra capa que se dibuja 10 veces por segundo. **No usar `draw_circle` por soldado en cada cuadro:** costaba 3 ms.
- Los clics pasan por `ControlOrdenes.pulsar_minimapa()`, que usa las mismas órdenes que un clic en el suelo.
- **Por qué 512 y no más:** ver DISENO.md, "Las dos ciudades principales".

- **Ciudades grandes:** `Mapa(fondo, semilla, lado)` de `herramientas/mapas/dibujo.py`. Se dibuja una mitad y la otra sale girada. `salitre.py` avisa de rincones encerrados y despeja los puntos para que quepa un blindado.
- **Departamentos:** una casa de 16 m o más de largo y menos de 10 de ancho se dibuja con cuatro pisos (`VistaCasas._pisos_de`). Para la simulación es una casa más.

## 4ze. Granadas, humo, alto el fuego y orientar

- `DatosGranada` (`datos/granadas/`) describe lo que se lanza; `DatosUnidad.granada` y `.humo` dicen quién lo lleva. `Granadas` (`sim/combate/`) elige quién, lo acerca y lo lanza. El vuelo y la explosión son los de `Combate`, con la marca `dentro` si entró a una casa.
- **Humo:** `Simulacion.humos` guarda las nubes y `Granadas.tapar()` las copia a `MapaSim.humos`. `MapaSim.vista_libre()` las revisa: por eso valen para disparos, visión, cobertura e IA sin tocarlas. Sin nubes solo cuesta mirar si la lista está vacía.
- **Alto el fuego:** `Unidad.sin_fuego`. Las órdenes de `DE_COMBATE` lo quitan.
- **Orientar:** `Unidad.frente` es el lado que cuida ahora y `Tarea.frente`, el que cuidará al llegar. `IASoldado` lo usa al buscar muro.
- `AL_PASO` son las órdenes que no interrumpen lo que se hacía ni sacan de una patrulla.
- **Equilibrio:** el primer rival con granadas lanzaba cuando podía y le ganó 12 de 12 al que no usa. Por eso cada dificultad tiene su ritmo (`segundos_entre_granadas`).

| Contra un comandante Normal (30 s), en Paso de Varn | Gana |
|---|---|
| Normal que no lanza nada | 16 de 32 |
| Normal | 19 de 32 |
| Fácil | 1 de 32 |
| Difícil, cada 10 s (descartado) | 32 de 32 |
| Difícil, cada 20 s | 26 de 32, igual que antes de las granadas |

## 4zl. Aire

- `Aviacion` (`sim/aire/`) lleva lo que vuela y lo que arde. Otro aparato es otro `.tres` de `DatosAereo` en su `CATALOGO`. `Aeronave` y `Dron` heredan de `Volador`, y `Simulacion.volador(id)` busca en los dos.
- Entran con `Orden.aereo()`. Naves, fuegos y esperas se guardan; una partida vieja no los trae y empieza sin nada en el aire.
- **Paracaidistas** (19d): `DatosAereo.soldados` da el grupo común y `DatosFaccion.paracaidistas`, el de cada ejército, que llega por `Aviacion.propios`. Los que caen están en `saltos` hasta tocar el suelo; `Simulacion.tropas()` ya los cuenta. La lista de esperas crece al abrir una partida vieja.
- Lo que antes se decidía con `bombas == 0` ahora lo dicen `es_helicoptero()` y `lleva_gente()`.
- **Quién alcanza qué:** `DatosArma.alcance_aereo`. Lo resuelve `Combate._volador_a_tiro()`.
- `VistaAire` dibuja los aparatos y `VistaCombate.arder()`, el fuego. La franja la pinta `VistaOrdenes`.
- **Piloto:** `PilotoDron` (`interfaz/`) tiene su propia cámara en perspectiva y solo manda las órdenes de siempre: ir a un punto por delante y estrellarse. Por eso no hay nada suyo en la simulación. Mientras está activo, `Principal` esconde los paneles y las teclas no llegan a la tropa.
- En Puerto Coral una partida no acababa en 60 min: el taller reparaba el Puesto entre asaltos. Desde el minuto 22 (18 antes de la 31) la computadora va primero por el taller que ya vio (`Comandante.PARTIDA_LARGA`).
- `Comandante._ahorra_para_el_aire()` existe porque sin eso gastaba todo en tropa y en 14 partidas no pidió ni uno.
- Los sonidos de motores salen de `herramientas/sonido/aire.py`, calculados.

## 4zk. Nieve

- `DatosMapa.nieve` lo activa todo: en esos mapas el agua se vuelve `Celda.HIELO`, que se pisa a pie y no en vehículo, y `MapaSim` frena fuera de los caminos.
- `herramientas/mapas/invierno.py` hace el mapa a partir de Paso de Varn. Si cambia el original, se vuelve a correr.
- La nieve se pinta en los shaders con el parámetro global `nieve`; `Invierno` (`vista/mapa/`) lleva la textura de huellas. La luz y los copos son del clima (4zs).

## 4zj. Fortín

- Un edificio con `DatosEdificio.dotacion` es un fortín: otro con más gente u otra arma es otro `.tres`. `Fortines` (`sim/edificios/`) lleva la gente, los relevos, la toma y la trinchera; los disparos los resuelve `Combate`.
- Su gente es un número, `Edificio.gente` (100 por soldado; negativo, aún sin llegar), no unidades: no se eligen ni cuentan en el máximo.
- **Cadena (23):** `Fortines._enlazar()` numera cada tick `Edificio.eslabon` desde las bases avanzadas (0, aislado). `apoyo_de()` dice de qué se cuelga un lugar; lo usan el permiso de obra, la trinchera, la vista y el comandante. Al soltarse alguno se anota `Evento.CADENA_CORTADA`.
- **Un fortín cambia de bando.** Quien guarde a qué bando pertenece un edificio debe escuchar `Evento.FORTIN_TOMADO`.

## 4zi. Casas por dentro

- `ControlOrdenes.casas_abiertas()` decide cuáles y `VistaCasas.abrir()` las dibuja. Nada entra a la simulación.
- Las casas van en `MultiMesh`: abrir una esconde sus piezas y crea una versión cortada con nodos propios; cerrarla devuelve cada pieza a su lugar.
- Los muebles salen de `herramientas/blender/muebles.py` y van en `entorno.glb`. Ninguno tapa una ventana: una prueba lo revisa.

## 4zh. Casas fortificadas y azoteas

- `Casa.obra` es el trabajo que lleva la obra y `Unidad.en_azotea`, si está arriba. Las dos se guardan; en una partida vieja valen cero y falso.
- Qué casa tiene azotea sale de `Casa.techo_plano()`. `VistaCasas` usa esas mismas funciones para dibujarlas: si cambian las formas, cambian en `Casa`.
- El alcance y la visión de una unidad se piden con `unidad.alcance()` y `unidad.vision()`, no con sus datos: la azotea los aumenta.
- En la azotea su posición sigue siendo la de su ventana. `VistaCasas.en_azotea` dice dónde se dibuja.
- **Duración:** `Comandante.CASAS_REFORZADAS` y `DEJA_DE_FORTIFICAR` existen porque sin ellos 1 de 16 partidas entre dos comandantes pasó de 40 minutos. Con ellos terminaron 40 de 40, la más larga en 41, y la media quedó en 22; antes de esta entrega era de unos 20.

## 4zg. Conquista

- `Conquista` (`sim/economia/`) lleva la meta, el tanteo y las centrales. Se activa con `empezar()` cuando ya están los Puestos y las banderas; sin eso no hace nada. Una partida vieja no la trae y sigue en Destrucción.
- `desenlace` trae `por_puntos` cuando se ganó así. `Comandante._a_donde()` decide a dónde va cada asalto en los dos modos.
- `Principal.por_puntos` lo elige el inicio; al cargar manda lo guardado.

## 4zm. Por zonas

- `Zonas` (`sim/zonas/`) lleva la fase, el contador, las oleadas y los contraataques; `Zona`, el estado de cada una. Se activa con `empezar()`, después de los Puestos y las banderas. Sin eso no hace nada, y las partidas viejas no lo traen. No hay `Comandante` en este modo.
- **Agregar o cambiar zonas:** `zonas` en el `.tres` del mapa (nombre y centro), y en su generador de `herramientas/mapas/`. Cada celda es de la zona cuyo centro le quede más cerca caminando. Si está vacío, `Zonas.de_mapa()` las saca de las bases y los puntos de suministro. Dos zonas son vecinas si, abiertas solo esas dos, un vehículo va de un centro al otro.
- **Afinar:** `datos/zonas/ajustes.tres`. Las listas van por zonas ya tomadas y repiten la última. La dificultad multiplica con `tropas_de_zonas`; con qué tropa llega cada ejército está en su facción.
- **Paso cerrado:** `MapaSim.zona_de` y `zonas_cerradas`. `es_transitable()`, `pisables()` y `rompibles()` ya las descuentan, así que las rutas no saben de zonas. Al abrir una se releen las tres mallas (`releer_rutas()`), dos de ellas a la vez en hilos.
- **Tregua:** `Zona.tregua` cuenta los ticks que faltan para la primera oleada (`segundos_para_acomodarse` en los ajustes). La orden `EMPEZAR_OLEADAS` la acaba.
- **Una oleada a la vez:** `Zona.atacantes` detiene el contador mientras quede alguno; `_revisar_oleada()` avisa con `OLEADA_CAE` y, a los `segundos_de_oleada`, los retira. `medida` (en %) achica las primeras zonas y `pelotones_de_zonas`, en la facción, dice con qué se empieza.
- Se abre con la orden `DESBLOQUEAR`. La pantalla son `PanelZonas` y `SenalesZonas`; la niebla y el minimapa reciben una textura con lo cerrado.

## 4zn. Escuadras

- `DatosEscuadra` (`datos/escuadras/`) es una lista de unidades con nombre y descripción. `DatosEdificio.escuadras` dice cuáles ofrece cada edificio. Agregar una es crear su `.tres` y sumarla ahí, una por ejército.
- La cola del edificio guarda un número: menor que `recluta.size()` es una unidad; de ahí en adelante, una escuadra. Así las partidas guardadas de antes siguen valiendo.
- `Simulacion.desplegar()` saca a todos en el mismo tick y `agrupar()` les pone en `Unidad.escuadra` el número del primero. Solo sirve para elegirlos juntos: ninguna regla de combate la lee.
- `DatosEdificio.se_pide()` niega a los soldados sueltos (`Impedimento.SOLO_EN_PELOTON`). Siguen en `recluta` para no mover los números de la cola: una partida vieja termina lo que ya había pedido.
- `Pelotones` (`sim/unidades/`) recuerda quiénes forman cada número. Lo que falta se calcula: la lista menos los que quedan. `Economia` llama a `atender()` por cada hospital, que prepara un repuesto a la vez en `Edificio.repone`.
- Las partidas anteriores no traen la lista: cada pelotón se da por completo como está.
- `Orden.hacer_escuadra` (19a) usa un número de `nuevo_id()`: el del primero podría ser el de la escuadra de la que se separa.

## 4zg. Camiones de la retaguardia, mejoras y ritmo (24)

- `Convoyes` (`sim/economia/convoyes.gd`) pone un camión por base y lo repone. `Unidad.base` dice de cuál es; el viaje lo hace `Acarreo` con el mismo código que los comprados. `activos` es falso en una `Simulacion` nueva: lo prende `principal.gd`, para que las pruebas que cuentan unidades no los encuentren.
- Quien cuente tropas o camiones comprados debe saltarse los que tienen `base`.
- Una mejora es un `DatosMejora` (`datos/mejoras/`) en `DatosEdificio.mejoras`. Agregar una es crear el `.tres` y su pieza en `herramientas/blender/mejoras.py`; solo un efecto nuevo toca la lógica. Lo que cambia se pregunta con `Edificio.suma()`, `producto()`, `arma()`, `vision()`, `interferencia()` y `cura()`, nunca leyendo `datos` directo.
- `Orden.MEJORAR` y `Orden.DESMONTAR`. Desmontar anota un `DERRUMBE` con `desmontado`: así libera el terreno por el mismo camino.
- `Simulacion.costo(datos, bando)` es lo que cuesta ahora un edificio. `DatosEdificio.costo` es solo el de lista.
- `DatosEdificio.deja_construir()`: ni fortines ni torres extienden la base.
- `Ritmo` (`interfaz/ritmo.gd`) multiplica el tiempo que entra a la simulación. Ella no se entera.
- Retratos de las piezas: `godot --path . -s herramientas/iconos/retratar.gd -- mejora_`.
- **Trincheras:** `Defensa.huecos` son las celdas que ya no tiene, por un cruce, un muro o un derrumbe. `Ingenieria.cambios` sube cada vez que alguna cambia; la vista redibuja con eso.

## 4zh. Humo de vehículos, zanja y búnker (25)

- `Cortinas` (`sim/combate/cortinas.gd`) decide si un vehículo suelta su `DatosUnidad.cortina`. Todo lo que le quite vida debe llamar a `Cortinas.revisar()` después de restarla: lo hacen `Combate`, `Vuelo`, `Aviacion` e `Ingenieria`. La nube es la misma de `Granadas.soltar()`, y su espera va en `Unidad.lanza_en`.
- **Zanja:** es un `.tres` sin lógica propia. Una defensa se une con las que toca si su pieza trae `_fondo`, `_lado` y `_esquina` en `entorno.glb`.
- **Búnker:** es un fortín (`dotacion` > 0) con otros datos. Cuánto protege, cuántos caben por bando y si el Puesto lo sostiene están en `DatosEdificio` (`de_bala`, `de_cohete`, `de_explosion`, `de_granada`, `obra_a_balas`, `maximo`, `junto_al_nucleo`). Quien pregunte por un apoyo usa `Fortines.sostiene()`.
- `ModeloBunker` no enseña gente: asoma una pieza `arma` por aspillera y las quita conforme caen.

## 4zp. Movimiento con peso, juntos y brincando (27)

- **`Conduccion`** (`sim/rutas/conduccion.gd`) dice a cuánto puede ir un vehículo (`tope()`, según las curvas que siguen y su destino) y si le conviene la reversa. `Movimiento` lleva su `Unidad.rapidez` hacia ese tope con `DatosUnidad.aceleracion` y `frenado`. Lo que pisa (zanja, alambre, costales) baja su rapidez de golpe, sin inercia: si no, la cruzaría volando.
- **`Compas`** (`sim/rutas/compas.gd`) compara cada 10 ticks lo que le falta a cada quien de un pelotón, o de una misma orden de avanzar, y ajusta `Unidad.compas`. Nunca pone a nadie en cero.
- **`Linea`** (`sim/rutas/linea.gd`) reparte los lugares de `Orden.FORMAR`. La vista previa llama a lo mismo, por `Simulacion.en_linea()`: lo que se ve antes de soltar es lo que se hace.
- **Brincos:** `MapaSim.muros_bajos()` y `BuscadorRutas._con_brincos()`. Son **dos rejillas**: en la segunda esos muros están abiertos, y solo se usa si la ruta con brincos gana contando `PESO_AL_BRINCAR`. En la ruta queda como dos puntos seguidos, uno a cada lado. Mientras brinca, la unidad cuenta de este lado hasta caer; `Unidad.donde_pisa()` dice dónde, y es lo que se usa para anclar a quien recibe *alto* a medio brinco.
- **Atascos:** se guarda lo menos que le ha faltado (`Unidad.faltaba`). Comparar solo con la revisión anterior no servía si la ruta cambiaba de largo una vez sí y otra no.
- **Atajos sobre lo que frena:** un vehículo puede cortar una esquina que pise alambre o zanja si no pisa más que su ruta (`_vale_atajo`). Los soldados, no: con esa regla la defensa preparada bajaba de 99 % a 36 %, porque llegaban todos a la vez en lugar de uno tras otro.
- **Vista:** `Rodadas` guarda el polvo y las marcas de llanta (un `MultiMesh` que recicla las más viejas). Una partícula lanzada con `emit_particle` no se apaga sola: `polvo.gdshader` la da de baja con `ACTIVE = false`. `ModeloUnidad` tiene `tirarse`, `apurar`, `brincar` y `lanzar`; los gestos son animaciones de `soldado.py`.

## 4zq. Edificios: giro, obra y ayuda (28)

- **Giro:** `Edificio.giro` son cuartos de vuelta y `DatosEdificio.huella(giro)`, las celdas que ocupa así. `zona` ya lo toma en cuenta: nadie más debe usar `datos.tamano`. En la orden va junto con el lugar del catálogo (`Orden.POR_GIRO`), y así las partidas y órdenes de antes valen con giro 0.
- `Simulacion.estorbos()` usa las mismas reglas que `impedimento()`, celda por celda, para la silueta roja.
- **Repetir:** `Edificio.repite`, con `Orden.REPETIR`. Pide de uno en uno al vaciarse la cola: con la cola llena, el dinero quedaría amarrado.
- **Ingenieros:** `Ingenieria._trabaja_en()` sirve para la obra (`Economia.construir` con la parte que suman) y para reparar. `Simulacion.por_reparar()` dice si un puente o edificio se puede mandar arreglar.
- Al terminar una obra su vida se redondea: por sumas de decimales quedaba en 899.999 y salía "dañada".
- **Obra:** `ModeloEdificio.levantar()` sube la altura `corte`, y `superficie_abierta.gdshader` no dibuja nada arriba de ella. `Obra` pone lo de alrededor y a los dos `Albanil`. El mismo sombreador abre los boquetes. Cortar puntos es caro, así que un edificio entero y sano lleva `superficie.gdshader`; lo común está en `superficie.gdshaderinc`.
- **Puntos con nombre** en el modelo: `asta`, `radar`, `chimenea`, `soldadura` y las puertas. Se leen con `Figuras.marcas()`.
- **Salir por la puerta:** lo hace `VistaUnidades._salen`. La simulación los sigue poniendo junto al edificio; la vista los trae desde la puerta el primer segundo.
- **Siluetas:** `tapado.gdshader` va como `next_pass` del material de cada unidad. La unidad escribe un 1 en la plantilla (stencil) y la silueta se pinta solo donde no lo hay, una vez por punto. Todo material de unidad debe pasar por `Figuras.material_de_unidad(color)` o `material_de_asomado()`; si no, su silueta la taparía a ella misma.

## 4zr. Supresión, restos y partículas (29)

- **Suprimir** es una `Tarea` más: `destino` es el lugar y `objetivo` cuenta los tiros. `DatosArma.barrido` (metros) dice qué arma puede; en 0, ninguna. `Combate.lo_que_barre()` corrige el punto a donde de verdad llega el fuego y `puede_barrer()` lo usan también la interfaz y el comandante.
- Un tiro de supresión lleva `susto`, el radio en que suprime, y casi no hiere. `Unidad.barrida_hasta` es lo que enseña la marca.
- **Restos** son una `Defensa` de nadie (`bando` = `NADIE`) con `vehiculo`, `fue_de`, `lugar` y `rumbo`. Así heredan cobertura, freno, daño, guardado e ingenieros. `huecos` son las celdas de su zona que el casco no tapa.
- Los eventos de baja traen `restos` con el id del casco: la vista le pasa el mismo modelo a `VistaDefensas` (`ceder` y `recibir`), para que no parpadee.
- **Partículas:** `Particulas` tiene tres `GPUParticles3D` que nunca emiten solos; todo se suelta con `emit_particle()` y lo mueven `bocanada`, `pedazo` y `chispa.gdshader`. La transformación que recibe `emit_particle()` lleva los datos (duración, radios, freno, espera), no una posición girada.
- `Particulas.espera` retrasa lo que se suelte: sirve para que el polvo salga al llegar la bala.
- Una partícula empieza en la edad que se le pida. Por eso la nube de una partida cargada en pausa sale ya formada.
- **Colores:** `humo.gdshader` recibe sRGB; `bala.gdshader`, lineal. Lo que pasa mucho de 1 se ve blanco por la curva de pantalla, no del color pedido.
- `VistaCombate.empezar_tick()` va antes de los eventos: las explosiones del tick dicen a dónde sale aventado quien muere en él.

## 4zs. Tono: clima, sangre y caídos (30)

- Todo es vista, salvo la lista de muertos, que es de `Informe`.
- **Clima:** `DatosClima` (`datos/climas/`) trae luz, tono de la imagen, bruma, viento, mojado y lo que cae. `DatosMapa.clima` dice cuál; sin él, cielo cerrado o nieve. `Ambiente` lo pone en pantalla. Un clima nuevo es un `.tres` y nada más.
- **Parámetros globales de los shaders:** `mojado` (charcos y lodo), `lluvia` y `viento`. El viento mueve humo, bruma y rescoldos: se fija en un solo lugar.
- El tono de la imagen es una curva de color (`Environment.adjustment_color_correction`): lo oscuro tira a frío y lo claro a cálido. `orillas.gdshader` oscurece las orillas y pone grano; va debajo de la interfaz.
- **`Manchas`:** un `MultiMesh` con toda la sangre. 360 lugares son de salpicaduras y 540 de charcos y rastros, para que una balacera no borre los charcos.
- **`Caidos`** se hace cargo del modelo de quien muere. Al quedar quieto, `ModeloSoldado.quieta()` calca su postura en una malla sin esqueleto que comparten los que cayeron igual. Sin pantalla no se puede calcar: las pruebas ponen una malla cualquiera.
- **`Rescoldos`** elige coches y troncos con un orden fijo por mapa y solo echa humo cerca de lo que se ve. Al llegar la cámara, suelta la columna entera con edades distintas.
- **`Crateres.sembrar()`** pone los hoyos viejos en lugares fijos del `MultiMesh`; los de la partida reciclan los demás. `crater.png` trae cuatro dibujos con su relieve en R y G; `crater.gdshader` los alumbra y los llena de agua según `mojado`.
- **`Informe.caidos`:** por bando, `{quien, oficio, tick, como}`, hasta 400. `como` es "sangre", "estallido", "a bordo" o "preso"; las frases son de `PantallaFinal.FINALES`.
- **A lo lejos:** `Sonido.LEJOS` dice cada cuántos segundos suena algo que no es de la partida y a qué distancia. No sale de ningún evento.

## 4zt. Ritmo: repliegue, aviso y parte del frente (31)

- **`Repliegue`** (`sim/unidades/`) no guarda nada: es una `Tarea` de tipo `REPLEGAR`. `Unidad.velocidad()` y `Combate` preguntan `Repliegue.va(unidad)`. Un pelotón va completo al mismo lugar aunque a alguno le quede más cerca otro.
- **`DatosArma.contra_gente`** multiplica el daño a quien va a pie. Está en 0.7 en las once armas de bala y en 1 en las demás. Se cambia ahí y no en `dano` porque el mismo daño vale contra vehículos, casas y edificios.
- **El aviso es de verdad, no un adorno:** `Comandante` no sale de la reunión antes de `segundos_de_aviso`, aunque ya estén todos. `Comandante.parte()` dice fase, segundos, lugar y cuántos van; `ParteFrente` lo pinta y avisa al cambiar de fase. En el modo por zonas no hay comandante y el panel no sale.
- **`Ritmo.con_pausa`** viene de `Ajustes`. Solo `principal.gd` pausa: la simulación no sabe de pausas.
- **Con qué empieza cada quien pesa más de lo que parece:** con 300 suministros en vez de 200, el Interior ganaba 7 de 7 en Paso de Varn. Lo que decide es lo que sobra tras el primer pelotón: 20 a la Guardia (cuesta 180) y 55 al Interior (145). Por eso va en `DatosFaccion.suministros_iniciales` y `Economia.empezar_con()` lo reparte; una prueba avisa si a uno le sobra más que al otro.
- **Fin de los empates** (`Comandante.PARTIDA_LARGA`, 22 min): `_a_donde()` va por las banderas rivales antes que por el Puesto y `_reforzar()` suma a los libres a un asalto de más de 40 s. Dos bandos que cobran igual se reponen igual entre un asalto y otro. Se midieron seis maneras con las mismas 16 partidas; contraatacar tras rechazar un asalto y juntar a más gente antes de salir sirvieron menos.

## 4zu. Radio y comandantes (32)

- **`Mando`** (`sim/mando/`) escucha cada medio segundo y junta lo que oye en `Peticion`. Dos que piden lo mismo a menos de 28 m son una sola. Cada petición guarda la fuerza de enfrente y la de este lado, contra gente y contra blindados, en lo que cuesta cada unidad (`Mando.fuerza`).
- **`EstadoMayor`** decide por cada `Oficial`: toma la petición más urgente que le toca, busca a quién puede mandar (`libres`), escoge a los que bastan y los despacha. **`Maniobra`** escoge por dónde llegar: compara doce rumbos alrededor del enemigo y al final revisa el camino real de los tres mejores.
- **Todo entra como `Orden`** con `mando` encendido. `Simulacion._aplicar` la ignora si la unidad ya no está a cargo de un comandante, y cualquier orden sin esa marca la saca de su cargo (`de_reserva`, `encargo`). Así, "la orden del jugador gana" no depende de que cada comandante se acuerde.
- **Los candidatos son datos:** `datos/oficiales/*.tres` (`DatosOficial`). Agregar uno es crear el archivo y sumarlo a `DatosFaccion.oficiales`. El carácter son números: cuánto lo piensa, cuánta ventaja quiere, cuántos guarda, si rodea y si tapa con humo.
- **`Mando.escucha`** dice qué bando usa la radio; solo el del jugador. Una partida guardada antes de la 32 sigue sin ella.
- **`Voces`** (`sim/ia/`) son los gritos entre soldados, iguales para los dos bandos. Cambian a quién le tiran (`Unidad.pedido`) y de qué lado se cubren (`Unidad.alerta`), nunca a dónde van. Quien pide que lo cubran se repone un poco (`ALIVIO`), y cada compañero toma a un atacante distinto: cuando todos le tiraban al mismo, el Litoral ganaba 4 de 60 combates con el mismo dinero, y repartidos, 47 de 150, lo mismo que sin gritos.
- **Lo que se lee sale de `Radio`** (`interfaz/`): la simulación solo da clases y motivos. `PanelRadio`, `PanelMando` y `SenalesRadio` nada más pintan.

## 4zv. Vehículos nuevos y con historia (33)

- **Salvas:** `DatosArma` con `disparos_por_rafaga` mayor que 1 e `indirecta` tira una salva. `Combate.en_salva` mantiene el lugar al que apuntó aunque ya no lo vea, y `Combate.abarca` es el radio de todo lo que cae: es lo que dibuja `VistaOrdenes` como un solo anillo, no uno por cohete.
- **`DatosUnidad.repara_a`** (metros) hace de cualquier vehículo un taller. `Economia.servicio` da lo mejor que hay a la mano, un Taller entero o el móvil a 0.6; `Repliegue` lo toma en cuenta al escoger a dónde ir, y `Restos.desguazar` lo pone a desarmar el casco que tenga a 7 m, al doble de chatarra.
- **La computadora:** `_ir_montados` sube a los captores al ligero y los baja 18 m antes; `_mover_talleres` lleva el taller móvil 24 m atrás del grupo y a los dañados a su lado; `_elegir_vehiculo` cuenta juntos los obuses y los cohetes.
- **Modelos:** `guerra.py` trae lo que la guerra les pone encima (rejas, costales, redes, troncos, tambos, soldaduras) y lo usan los demás archivos; `apoyo.py` tiene los ocho nuevos. El blindado, el tanque, el transporte y el camión del Interior se rehicieron en `vehiculos_interior.py`.
- **`vehiculo.gdshader`** pinta el desgaste sin una textura por modelo: la lámina se proyecta por los tres lados (`lamina.png`, calculada en `texturas.py`: pintura que salta, mugre, lo que escurre y salpicaduras). El canal alfa de cada vértice dice qué filos se liman y qué partes no son lámina (hule, lona, madera), y abajo se junta el lodo, según la altura.
- **Menos triángulos de lejos.** Godot prepara versiones ligeras al importar un modelo, pero `Figuras` rehace la malla para fundir los colores del bando y las perdía. Ahora `Figuras._de_lejos` las lee de la malla original y se las pone a la nueva.
- **Versión 4 del guardado:** el Taller ofrece cuatro vehículos más antes de las parejas, así que los pedidos en cola de las parejas se recorren cuatro lugares. `version_3.guardado` es la muestra.

## 4zf. Mapa vivo

- Todo es vista: nada entra a la simulación ni al guardado.
- `Frente` pinta una textura de un píxel cada 4 m y solo la rehace si algo cambió de manos. La usan `niebla.gdshader` (que ya sabe qué punto del mapa hay en cada píxel, así que no agrega una pasada) y `minimapa.gdshader`.
- `MotivoFuego` explica por qué no se dispara con las mismas reglas de `Combate`. Si cambia `Combate._a_tiro()`, cambia también esto.
- `LetrerosMapa` pone letreros y globos a partir de `Simulacion.eventos`; lo que no llega como evento (clavados, flanqueados) lo mira cada medio segundo. Las frases están en `Frases`.

## 4zd. Menús, teclas y dificultad

- **Aspecto:** colores, letras y placas salen de `Estilo`. `herramientas/interfaz/tema.gd` los vuelca en dos temas: `interfaz/tema.tres`, el de la partida, e `interfaz/papel.tres`, el de los menús. Tras cambiar `Estilo` hay que correrlo.
- **Papel:** `Estilo.de_papel(panel)` cambia de tema un panel y todo lo que lleva dentro; `Estilo.ficha()` da un recorte. El rótulo y el papel los pinta `python herramientas/interfaz/papel.py` en `arte/interfaz/`.
- `Estilo.acento` es el color del ejército y se fija antes de crear los paneles.
- **Inicio:** `inicio.gd` arma la portada y "Nueva partida". Una ciudad más en `ciudades` sale sola en la lista. Las portadas las toma `herramientas/iconos/portada.gd` en una calle de Villa Salitre, una por ejército, más `lejos.png`, que dice qué tan lejos está cada punto: con ella `portada.gdshader` mueve la foto como si tuviera fondo.
- `MenuPausa` es el último nodo de `Interfaz`: recibe las teclas primero y, abierto, no deja pasar ninguna. `PanelPartidas` y `PanelOpciones` se usan también en el inicio.
- **Teclas:** `Acciones.TECLAS` trae las originales y `Acciones.tecla()`, la actual. Ningún texto debe escribir una tecla a mano: se usa `{accion}` con `Acciones.con_teclas()`, o el grupo `con_teclas` y su función `poner_teclas()`. Una acción nueva va también en `NOMBRES`, o no pasa las pruebas.
- `Estilo.boton_seguro` es para todo lo que borra o abandona algo: el primer clic pregunta.
- **Bando:** el jugador siempre es el bando 0. Elegir al Interior voltea `Principal.facciones`; nada más cambia.
- **Dificultad:** `DatosDificultad` cambia cómo decide el comandante. Se midió, porque la intuición falla: un primer "Fácil" que esperaba más y llevaba menos tropa le ganó 20 de 24 al Normal. Lo que decide es cuántos puntos captura.

| Contra un comandante Normal, en Paso de Varn | Gana |
|---|---|
| Fácil | 5 de 32 |
| Normal | 27 de 48 |
| Difícil, dirigiendo al Interior | 26 de 32 |
| Difícil, dirigiendo a la Guardia | 26 de 32 |

## 4zc. Panel de mando

- `EstadoTropa` traduce una `Unidad` a dos palabras y un color. Un estado nuevo se agrega ahí, en el orden de lo que más urge.
- `FichasTropa` (tarjetas) y `BarraGrupos` arman una lista de diccionarios 10 veces por segundo, o al instante si cambian los elegidos, y solo se redibujan si cambió. En cada cuadro costaban 0.9 ms con 44 elegidos. Las dos avisan con señales; quien decide es `ControlOrdenes`.
- Botón y tecla pasan por la misma función de `ControlOrdenes`: `pedir(orden)` recibe el nombre de la tecla en `Acciones`. `modo()` dice cuál espera un clic.
- **Retratos:** `godot --path . -s herramientas/iconos/retratar.gd` fotografía los modelos y los deja en `arte/iconos/retratos/`. Hay que correrlo otra vez, y luego `--import`, si cambia un modelo. Va en el campo `icono` de cada unidad, edificio, defensa y aeronave; sin él, o repetido, no pasan las pruebas.
- **Símbolos:** `python herramientas/iconos/generar.py <carpeta>` prepara los de game-icons.net en `arte/iconos/`.
- **Botones:** `Casilla` (`interfaz/`) es el de retrato o símbolo, con nombre, tecla, costo, cantidad y nota. Su `text` queda vacío: las pruebas leen esas propiedades.
- El panel queda 72 píxeles arriba del borde para que la barra de grupos nunca se mueva.

## 4zb. Sonido y daño visible

- `Sonido` (`audio/sonido.gd`) recibe cada evento en `atender()`, **antes** de que la vista lo atienda, porque una baja quita su modelo. Usa las mismas reglas de visibilidad que el dibujo.
- **Agregar un sonido:** dejar `arte/sonido/<nombre>_<n>.wav` (`.ogg` si suena sin parar) y sumarlo a `Sonido.CATALOGO` con su volumen, cuántos caben a la vez y la pausa mínima entre dos. Un arma dice el suyo en `DatosArma.sonido` y un vehículo en `DatosUnidad.motor`. La simulación no los lee.
- **Topes:** 36 voces en el mapa. Con el cupo de un sonido lleno, uno más cercano le quita la voz al más lejano. Motores, drones e incendios son otros 8, los más cercanos.
- El oído (`AudioListener3D`) está sobre el centro de la pantalla y sube con el zoom.
- Órdenes: `ControlOrdenes.ordeno` y `Seleccion.eligio`. Un aviso sin orden en el mismo cuadro suena a "no se pudo".
- Buses en `default_bus_layout.tres`: Mundo, con compresor; Interfaz; y un limitador en el principal. El volumen se guarda en `user://ajustes.cfg`, aparte de la partida.
- **Daño:** `VistaEdificios.dano_de()` descuenta lo que a una obra le falta por construir. `ModeloEdificio.danar()` lo pasa al sombreador (`dano`) y `VistaCombate.humear()` echa el humo.

## 4z. Mapas generados

- `GeneradorMapas.crear(numero)` (`sim/terreno/`) devuelve un `DatosMapa` común: el resto del juego no distingue uno generado de uno hecho a mano. No usa más azar que su número.
- Orden: río, puntos, caminos (buscan ruta sobre lomas inventadas, para no salir rectos), pueblos con calles y terrenos, parcelas y monte. `_poner` escribe cada celda y su pareja girada 180 grados.
- `GeneradorMapas.sirve` comprueba antes de entregarlo que soldados y vehículos lleguen a las bases y a todos los puntos. Si no, traza otro intento con el mismo número, y así el número sigue dando siempre el mismo mapa.
- `herramientas/mapas/valle.gd` guarda dos de ellos, uno con nieve, como el Valle de Varn y el Valle nevado, con sus zonas ya puestas.
- Tarda unos segundos, casi todo en esa comprobación. `inicio.gd` lo hace en otro hilo.
- **Guardado:** la partida guarda entero el mapa generado y no su número (`EstadoPartida.guardar_mapa`). Así sigue abriendo si el generador cambia. Las ciudades se siguen guardando por su ruta, y las partidas viejas cargan igual.
- **Al cambiar el generador**, los números dan otros mapas; las partidas guardadas no se afectan.
- `prueba_generador.gd` revisa 80 números, y `prueba_ciudades.gd` somete dos a lo mismo que a cualquier ciudad. `medir.gd` acepta un número en vez de una ciudad.

## 4y. Informe final

- `Informe` (`sim/informe.gd`) solo anota; nada de la partida lo lee. Se guarda con ella y entra en la huella.
- El dinero se mueve únicamente con `Economia.mover(bando, concepto, cuanto)`, que lo apunta en `cuentas`. **No tocar `suministros` directamente** en `sim/`: el informe dejaría de cuadrar.
- Dos igualdades se cumplen en todo momento: llegaron − perdidos = los que siguen en la partida; `INICIALES` + cuentas = suministros. `prueba_informe.gd` recuenta seis partidas completas por fuera y las compara.
- La gráfica toma una muestra cada 10 segundos y otra al terminar.
- Una partida guardada antes del informe cuenta desde que se carga, y la pantalla lo dice.
- `DatosFaccion.color_grafica` es el color del bando, más vivo: el normal se ve gris en una línea delgada sobre fondo oscuro.

## 5. IA en tres niveles

| Nivel | Decide | Frecuencia |
|---|---|---|
| Soldado (hecho) | Blanco, cobertura e iniciativa | Blanco 4 veces/s, cobertura 1 vez/s, iniciativa 2 veces/s, escalonado |
| Escuadra (sin hacer) | Quién cubre y quién avanza | 1 vez/s |
| Comandante enemigo (hecho) | Qué construir, capturar y atacar | cada 2 s |

`IASoldado` (`sim/ia/`) elige cobertura por puntos: hasta 100 por protección contra los 4 enemigos visibles más próximos, 20 más si desde ahí puede disparar y 3 menos por cada metro. Solo se mueve si gana 12 puntos o más, para que no baile entre dos sitios. F4 muestra el motivo.

Cómo se garantiza la obediencia:

- Cada unidad tiene un `ancla`, el punto que cuida: el destino ordenado o donde se detuvo. Solo se consideran sitios a 4 m o menos de ella y a los que se llega sin salir de esa zona.
- Con *mover*, la IA no se ejecuta hasta llegar. Con *mantener*, nunca.
- Al *avanzar* o *atacar* puede desviarse a una cobertura desde la que dispare (`Tarea.desviada`). Al quedarse sin blanco retoma la ruta. En ese caso el ancla es donde lo sorprendió el combate.
- Sin enemigos a la vista solo busca cobertura una vez, al llegar, de preferencia hacia donde caminaba.

`Comandante` (`sim/ia/`) va fuera de `Simulacion`: la lee y le manda `Orden`, igual que el jugador. Tiene tres fases, espera, reunión y asalto, y su propia semilla. Aparte, en cada decisión:

- **Gasta:** primero el cuartel, luego soldados; con 10 soldados quiere un taller y con 3 puntos, otro cuartel. No tiene nombres escritos: mira en los Resources qué recluta y qué repara cada edificio.
- **Captura:** manda parejas de fusileros a los puntos que no domina, empezando por los cercanos. Si pierde una, espera 45 s antes de insistir.
- **Espera a tener fuerza:** 8 soldados para el primer asalto y 3 más en cada uno, hasta 24. Si no los junta en 2 minutos, ataca con lo que haya.
- **No se estanca:** si un asalto pasa de 4 minutos y en casa hay más gente que en él, empieza otro con todos.
- **Vehículos caros:** desde `COSTO_CARO` solo se piden con un blindado en pie o con 3 puntos. Ahorrar desde cero para un tanque lo dejaba sin ningún vehículo.
- **Caza baterías:** un obús que se delata recibe a cuatro soldados y a las camionetas, y no insiste antes de un minuto.
- **Fortifica:** pide su primer ingeniero al tener 7 soldados y pone una defensa de cada tipo en cada punto propio y en su Puesto, sobre la ruta hacia el rival.
- Cobra y paga lo mismo que el jugador.

 Tras dos retiradas ataca con todo, para que ninguna partida quede en espera. Como sirve para cualquier bando, las pruebas enfrentan a dos.

El nivel de escuadra no lo exige ninguna regla de la base y se dejó sin hacer.

## 6. Multijugador: qué se prepara y qué no

Se prepara: tick fijo, órdenes serializables, azar con semilla, IDs estables y un *hash* del estado. Una prueba repite la misma partida y exige el mismo resultado.

**Límite conocido:** los decimales pueden variar entre procesadores distintos. Repetir igual en tu PC no demuestra que dos PC queden sincronizadas. Por eso el camino previsto es un servidor que manda. No se programa red en la base.

## 7. Guardado

- `EstadoPartida` (`sim/`) convierte la simulación en datos simples y la reconstruye. Copia las variables de cada objeto por nombre, así que una nueva se guarda sola. De los Resources solo anota la ruta: un cambio de equilibrio también vale para las partidas viejas.
- `Guardado` escribe el archivo: firma, versión, huella SHA-256 y contenido. Primero en un archivo aparte y al final lo reemplaza, para no perder el anterior si algo falla. Uno dañado, ajeno o de una versión más nueva se rechaza con una explicación.
- También van el comandante, la selección, los grupos, la cámara y lo explorado. No se guardan los efectos ni los cuerpos.
- El guardado rápido (F5 y F9) va en `user://partida_rapida.guardado` y los del menú, uno por archivo, en `user://partidas/`. Desde la versión 3 el contenido empieza con una ficha (nombre, ciudad, bando, dificultad y minuto): `Guardado.lista()` lee solo eso. Con cuatro partidas de 512 m tarda 4 ms.
- `Ajustes` guarda en `user://ajustes.cfg` lo que vale para todas las partidas. `pruebas/correr.gd` usa otra carpeta: nunca toca las partidas ni los ajustes de quien juega.
- **Al cambiar el formato** (renombrar o quitar una variable, o cambiar lo que significa): subir `Guardado.VERSION`, agregar el paso a `MIGRACIONES` y guardar en `pruebas/partidas/` un archivo de la versión que se deja. Ahí ya está el de la versión 1, y una prueba lo abre.
- **Versión 2 (10h):** los datos del bando rival pasan a los del Mando Interior y su vida se recorta a la que ahora les toca.
- **Versión 3 (8c-1):** guarda las dos facciones y la dificultad. A las anteriores se les ponen la Guardia contra el Interior y Normal.

## 8. Rendimiento medido

Prueba desechable del 2026-12-25 en esta PC: RTX 4060 Laptop, Godot 4.7.2, 1920×1080, GDScript, 1500 obstáculos con sombras. Cada soldado tenía 20 huesos moviéndose, A*, separación y búsqueda de blancos con línea de visión.

| Soldados | Tick mediana | Tick p99 | FPS medio | FPS (1 % peor) |
|---|---|---|---|---|
| 100 | 0.63 ms | 1.17 ms | 782 | 600 |
| 200 | 1.95 ms | 2.91 ms | 387 | 330 |
| 400 | 7.25 ms | 9.20 ms | 152 | 120 |

**Conclusión:** GDScript basta y no hace falta C#. Ojo con lo que **no** incluía: arte final, efectos, interfaz, niebla de guerra ni batería. Indica que hay margen; no aprueba el requisito de 60 FPS. La búsqueda de blancos crece con el cuadrado de las unidades, así que en el juego usará la tabla espacial.

**Presupuesto con 100 soldados:** tick ≤ 4 ms y cuadro ≤ 16.6 ms en el 1 % peor.

### Entrega 1 (mapa y cámara, sin unidades)

Ventana de 1920×1171, sin límite de FPS, 3 segundos por toma: entre 494 y 544 FPS de media, y 407 en el peor 1 % de la peor toma (mapa alejado).

### Entrega 2a (soldados provisionales, sin combate)

Mismas condiciones. Con 100 soldados caminando, todos seleccionados y con sus rutas a la vista: 444 FPS de media y 337 en el peor 1 %. Por llamada, medido aparte: tick entre 0.6 y 1.2 ms, y dibujar soldados entre 0.3 y 0.8 ms.

**Lección:** dibujar rutas con `ImmediateMesh` costaba 7.4 ms y bajaba a 97 FPS. Lo que se repite mucho se dibuja con `MultiMesh`.

### Entrega 2b (100 soldados cruzando el puente en grupo)

443 FPS de media y 164 en el peor 1 %. Tick: mediana 3.0 ms, peor 1 % 7.0 ms, máximo 11.8 ms. La mediana cumple el presupuesto de 4 ms; los picos no, aunque el cuadro sigue muy por debajo de 16.6 ms. **Hay que vigilarlo en la Entrega 3**, cuando se sume el combate.

Una orden a 100 soldados al otro lado del mapa pasó de 290 a 19 ms.

### Entrega 3 (combate de 50 contra 50, con niebla)

404 FPS de media y 135 en el peor 1 %. Con 100 cruzando el puente y sus rutas a la vista: 382 y 110. Tick en combate: mediana 3.8 ms, peor 1 % 10.8 ms, máximo 16.6 ms. El máximo ocurre cuando 100 soldados reciben orden y empiezan a verse en el mismo tick. La mediana ya roza el presupuesto de 4 ms: **la Entrega 4 debe ganar margen antes de sumar cobertura.**

### Entrega 4a (con cobertura y supresión)

Combate de 50 contra 50: 412 FPS de media y 164 en el peor 1 %. Tick en combate: mediana 2.7 ms, peor 1 % 6.9 ms, máximo 12.0 ms. En marcha: mediana 3.4 ms y peor 1 % 5.6 ms.

El margen salió de tres cambios que no alteran la partida (misma huella en tres semillas): el rayo de visión no llama funciones por celda, los blancos se ordenan como números y los vecinos se guardan por casilla.

### Entrega 4b (soldados que se cubren solos)

Combate de 50 contra 50: 389 FPS de media y 140 en el peor 1 %. Con 100 cruzando el puente: 343 y 113. Tick en combate: mediana 3.0 ms, peor 1 % 7.7 ms, máximo 12.1 ms. En marcha: mediana 3.5 ms y peor 1 % 6.4 ms. La mediana cumple el presupuesto de 4 ms; los picos no, aunque el cuadro no pasa de 16.6 ms en el peor 1 %.

### Entrega 5 (con comandante y edificios)

Combate de 50 contra 50: 411 FPS de media y 152 en el peor 1 %. Con 100 cruzando el puente: 372 y 123. Tick en combate: mediana 2.9 ms, peor 1 % 7.3 ms, máximo 11.9 ms. En marcha: 3.4, 5.5 y 9.4 ms.

### Entrega 6a (con economía y construcción)

Combate de 50 contra 50: 408 FPS de media y 152 en el peor 1 %. Con 100 cruzando el puente: 373 y 123. Tick en combate: 2.9, 7.3 y 11.9 ms; en marcha: 3.4, 5.5 y 9.2 ms. Igual que antes. Empezar una obra con 100 soldados en camino costó entre 9 y 29 ms, una sola vez.

### Entrega 6b (con reclutamiento y guardado)

Combate de 50 contra 50: 407 FPS de media y 147 en el peor 1 %. Con 100 cruzando el puente: 383 y 135. Tick en combate: 2.9, 7.3 y 12.0 ms; en marcha: 3.4, 5.5 y 9.4 ms. Cargar una partida tarda 0.44 s.

### Entrega 7 (con blindados)

| Escena | FPS de media | Peor 1 % |
|---|---|---|
| 50 contra 50, 12 de ellos blindados | 382 | 129 |
| 50 contra 50, solo soldados | 396 | 139 |
| 100 cruzando el puente | 375 | 132 |

Tick en combate con 14 blindados: 3.5 ms de mediana, 7.2 en el peor 1 % y 17.7 de máximo. Sin blindados: 3.0, 7.5 y 12.4 ms.

### Entrega 8a (con los modelos definitivos)

| Escena | FPS de media | Peor 1 % |
|---|---|---|
| 50 contra 50, 12 de ellos blindados | 268 | 112 |
| 50 contra 50, solo soldados | 280 | 120 |
| 100 cruzando el puente | 231 | 110 |

Los modelos cuestan cerca de un tercio de los FPS de media y bastante menos en el peor 1 %, que sigue muy por encima de 60. Cada soldado tiene unos 2000 triángulos. El tick no cambia: en combate con 14 blindados, 3.4 ms de mediana, 7.0 en el peor 1 % y 17.5 de máximo.

### Entrega 10a (nuevo estilo visual)

| Escena | FPS de media | Peor 1 % | Media antes (8d) |
|---|---|---|---|
| 50 contra 50, solo soldados | 163 | 110 | 276 |
| 50 contra 50, 12 de ellos blindados | 157 | 93 | 261 |
| 100 cruzando el puente | 156 | 105 | 231 |
| 50 contra 50 con el pueblo en ruinas | 143 | 104 | 221 |
| Explosiones seguidas | 187 | 178 | |

La simulación no cambió. El costo es de la tarjeta gráfica: texturas, árboles con hojas y mugre calculada en cada píxel.

### Entrega 33 (vehículos)
710 pruebas, 0 fallas. 50 contra 50 con blindados en Villa Salitre, alternando versiones: 109 a 114 FPS de media y 51 a 57 en el peor 1 %. La versión anterior, en la misma tanda, 110 a 115 y 53 a 55. Se midió antes de los últimos arreglos de la computadora, que no tocan el dibujo.

| 48 partidas entre computadoras, 16 por mapa | Gana el Litoral | Gana el Interior | Duración media | La más larga |
|---|---|---|---|---|
| Villa Salitre | 7 | 9 | 28.9 min | 47.1 min |
| Valle de Varn | 11 | 5 | 23.8 min | 43.4 min |
| Paso de Varn | 7 | 9 | 24.2 min | 39.1 min |

- **Una partida que no acaba es un error, no un empate.** Con más vehículos, algunas pasaban de una hora con un bando dominando. No era falta de fuerza, eran cuatro descuidos: seguía yendo por banderas en vez de por el Puesto; se detenía a tirarle a cualquier edificio del camino, aunque no contestara; dejaba gente olvidada a bordo de un transporte, y esperaba sin fin a que subiera quien ya no iba a llegar. Cada uno tiene su prueba.
- **Avanzar no es sitiar.** `Combate._solo_de_paso`: quien avanza y pasa junto a un edificio que no contesta le tira sin dejar de caminar, salvo que ahí esté su destino. Vale también para tus órdenes de avanzar.

### Entrega 32 (radio y comandantes)
685 pruebas, 0 fallas. 50 contra 50 con blindados en Villa Salitre, alternando versiones con descansos de 22 segundos para que la PC no se caliente: 112 a 115 FPS de media y 53 a 56 en el peor 1 %. La versión anterior, en la misma tanda, 116 a 119 y 51 a 55.

- **Poner el mismo color también cuesta.** La primera medida dio 8 FPS menos. No era la simulación: cada renglón del panel volvía a ponerse color de letra y de orilla en cada cuadro, y Godot acomodaba todo el panel otra vez. El parte del frente y el panel de zonas tenían el mismo descuido desde antes. Ahora pasan por `Estilo.entintar`, `rellenar` y `orillar`, que solo cambian lo que es distinto.
- **Un promedio bueno esconde un tirón.** La radio costaba 0.8 ms por tick de media, pero de golpe: 10 ms cada medio segundo con cincuenta soldados sueltos pidiendo a la vez. Repartirlo en diez ticks lo quitaba, y los comandantes, que veían el frente a pedazos, perdían 12 soldados en vez de 10 (14 combates). Quedó como estaba, en un solo tick, pero lo que pesa cada quien se calcula una vez, con las mismas decisiones, una por una: 0.25 ms de media y hasta 4.8 en el peor tick.
- **Avisarse salva gente sin quitar la crudeza.** En 12 combates al azar con vida normal caen 443 en vez de 496 (11 % menos), y los que sacan a rastras son casi los mismos: 27 de cada 100 caídos antes y 26 ahora.

| Cuatro oleadas de tres pelotones contra las banderas del Valle de Varn. Un pelotón en cada bandera; de reserva, cinco y un blindado | Sin comandantes | Con los tres |
|---|---|---|
| Banderas que se conservan, de 3 | 1.4 | 2.0 |
| Bajas del rival | 9.8 | 32.9 |
| Bajas propias | 7.0 | 9.6 |
| Rivales en pie al final | 33.1 | 9.7 |

Es el promedio de catorce semillas de ocho minutos, sin que el jugador toque nada y con el permiso de entrada: mover la reserva. Hubo entre nueve y diez llamadas por partida y las atendieron casi todas.

| Computadora contra computadora | Litoral | Interior | Duración media |
|---|---|---|---|
| Villa Salitre (16 partidas) | 9 | 7 | 28 min |
| Valle de Varn (16) | 10 | 6 | 25 min |
| Paso de Varn (16) | 6 | 10 | 27 min |

25 a 23, con los comandantes apagados en los dos lados: solo cambia que los soldados se avisen. La más larga dura 55 minutos y todas terminan. En Paso de Varn el Interior ha salido mejor en las tres tandas que llevan medidas. La prueba de las siete ciudades (42 partidas más) también termina: la más larga, 42 minutos y medio.

- **Pedir de más ensordece.** Al principio cada herido llamaba aparte y el panel se llenaba. Ahora se juntan por lugar, y tras un "no" se vuelve a pensar a los diez segundos, no en cada tick.

### Entrega 31 (ritmo)
655 pruebas, 0 fallas. 50 contra 50 con blindados en Villa Salitre, alternando versiones con la PC libre y conectada: 118 y 119 FPS de media, y 58 y 57 en el peor 1 %. La versión anterior, en la misma tanda, 116 y 118, y 50 y 62: el ritmo no cuesta cuadros. Las dos dan menos que la noche de la 30 porque la PC venía de varias horas de pruebas.

| Computadora contra computadora | Litoral | Interior | Duración media |
|---|---|---|---|
| Villa Salitre (16 partidas) | 9 | 7 | 30 min |
| Valle de Varn (16) | 11 | 5 | 23 min |
| Paso de Varn (16) | 5 | 11 | 26 min |
| Por puntos, Paso de Varn (28) | 16 | 12 | 18 min |
| Por puntos, Valle de Varn (12) | 7 | 5 | 18 min |

- **Lo que alarga una partida es que nadie ataque las banderas del otro.** Mandar el asalto a la bandera rival más próxima después del minuto 22 y reforzar el que se traba bajó la más larga de más de 60 minutos a 47, y la media de 34 a 29, en las 16 partidas más parejas.
- **Una ventaja de lado puede ser de la regla y no del mapa.** Por puntos ganaba 19 de 24 el lado de arriba. El mapa es simétrico (286 contra 284 m de camino a las banderas): lo que pasaba es que la partida acababa antes de la segunda ofensiva y una sola bandera decidía. Con la meta en 300, 13 a 15.

### Entrega 30 (tono)
50 contra 50 con blindados en Villa Salitre, alternando versiones con la PC libre y conectada: 134 y 137 FPS de media, y 67 y 68 en el peor 1 %. Antes del cambio, 135 y 138, y 66 y 66. El clima, la sangre, los cuerpos y los hoyos no se notan.
- **Los cuerpos salen casi gratis** porque al quedar quietos se calca su postura en una malla sin esqueleto, que comparten todos los que cayeron igual.
- **Un color negativo elevado a una potencia da NaN**, y con suavizado de bordes una sola muestra así se vuelve un destello blanco. En los sombreadores se recorta a 0 antes de `pow`.

### Entrega 29 (combate)
Las 636 pasaron. 50 contra 50 con blindados en Villa Salitre, vueltas alternadas con corriente: 115, 127, 125 y 124 FPS (el 1% peor, 60 a 63); la versión anterior en las mismas vueltas, 134, 130 y 128 (63 a 65). Con batería las dos bajan a la mitad: hay que medir siempre conectada.
Difícil gana 3 de 3 y Fácil pierde 3 de 3. Por puntos, el jugador automático gana 5 de 24.

| Computadora contra computadora | Litoral | Interior |
|---|---|---|
| Paso de Varn (16 partidas) | 8 | 8 |
| Villa Salitre (7) | 3 | 4 |
| Valle de Varn (17) | 8 | 9 |

- **La supresión decide asaltos, no partidas:** en un asalto preparado pasa de 6 a 32 victorias de 42; entre dos computadoras, la que la usa gana 22 de 40 en Paso de Varn y 11 de 25 en Villa Salitre.
- **Lo muy brillante se ve blanco:** la curva de tono lava cualquier color que pase mucho de 1. Las trazadoras van apenas arriba y con color saturado.

### Entrega 28 (edificios)
Las 614 pasaron. 50 contra 50 con blindados en Villa Salitre, cinco vueltas alternadas: 128, 131, 129, 136 y 122 FPS (el 1% peor, 59 a 66); la versión anterior en las mismas vueltas, 124, 141, 134, 137 y 128 (63 a 67). Difícil gana 2 de 3 y Fácil pierde 3 de 3. Por zonas, el jugador automático gana 7 de 9.

### Entregas 26 y 27 (bandos parejos y movimiento)
Las 598 pasaron. 50 contra 50 con blindados en Villa Salitre, cinco vueltas alternadas: 124, 141, 134, 137 y 128 FPS (el 1% peor, 63 a 67); la versión anterior en las mismas vueltas, 136, 144, 130, 137 y 130 (59 a 69). La laptop rendía menos ese día con las dos.
Fácil pierde 3 de 3 y Difícil gana 2 de 3. Por zonas en Difícil, 12 partidas con las mismas semillas: el jugador automático gana 10; con la versión anterior, 11.

| Computadora contra computadora, con el movimiento nuevo | Litoral | Interior |
|---|---|---|
| Villa Salitre (28 partidas) | 12 | 16 |
| Paso de Varn (28) | 16 | 12 |
| Valle de Varn (76) | 28 | 48 |

- **Los dos comandantes no pueden compartir semilla.** Decidían lo mismo en el mismo tick y la medición salía inclinada sin que nada estuviera mal.
- **El lugar pesa más que el ejército:** en Villa Salitre gana 22 de 28 la base del jugador; por puntos en Paso de Varn, 18 de 24 la del rival. Hay que voltear siempre los bandos para medir.
- Bajar precios al Litoral arreglaba Villa Salitre y rompía Paso de Varn. Lo que crece con el tamaño del mapa se corrige con algo que también crezca: la carga de los camiones.

### Entrega 25 (humo de vehículos, zanja y búnker)
Las 563 pasaron. 50 contra 50 con blindados en Villa Salitre, vueltas alternadas: 155 y 153 FPS (el 1% peor, 71 y 71); la versión anterior, 155 y 152 (69 y 70). Difícil gana 3 de 3 y Fácil pierde 3 de 3. Por zonas, el jugador automático gana 3 de 3 en las tres dificultades, en 33 a 46 minutos.
Godot a veces se cierra con un fallo de memoria al salir de una corrida sin ventana, ya con los resultados escritos. Pasa al menos desde la entrega 21, también con solo importar.

### Entrega 24 (bases, camiones, mejoras y ritmo)
Las 553 pasaron. 50 contra 50 con blindados en Villa Salitre, vueltas alternadas: 153 y 155 FPS (el 1% peor, 71 y 70); la versión anterior, 161 y 162 (73 y 74). Difícil gana 3 de 3 y Fácil pierde 3 de 3. Por zonas, igual que antes: Fácil y Normal se terminan en 41 a 42 minutos.

### Entregas 19a a 19d (trincheras, obras, tanque y paracaidistas)
Las 514 pasaron. 50 contra 50 con blindados en Villa Salitre, tres vueltas alternadas: 65, 86 y 64 FPS (el 1% peor, 31, 41 y 30); la versión anterior, 82, 83 y 58 (36, 36 y 28). Valle de Varn, 170 (88). La laptop rendía menos que en la medición de abajo, con las dos versiones.

### Entregas 18a a 18e (oleadas, escuadras, bardas, mapas y menús)
Las 499 pasaron. 50 contra 50 con blindados: Villa Salitre, 108 y 106 FPS (el 1% peor, 56 y 55), y la versión anterior en las mismas vueltas, 103 y 104 (47 y 56); Valle de Varn, 109 (67 a 75); Valle nevado, 108 (70). Difícil gana 3 de 3, Fácil pierde 3 de 3 y por puntos queda 10 a 14.

### Entrega 17 (anuncios ilustrados)
50 contra 50 con blindados en Villa Salitre, tres corridas alternadas: 135, 126 y 126 FPS (el 1% peor: 67, 62 y 62). La versión anterior: 135, 134 y 136 (68, 56 y 67).

### Entrega 16 (menús y ejércitos propios)

Las 476 pasaron. 50 contra 50 con blindados, tres vueltas alternadas: antes, 145 a 155 FPS de media y 71 a 78 en el peor 1 %; después, 145 a 157 y 73 a 76. Difícil gana 3 de 3, Fácil pierde 3 de 3 y por puntos queda 6 a 6.

### Entrega 10j (aire)

Las 475 pasaron. Difícil gana 3 de 3 contra Normal y Fácil pierde 3 de 3; por puntos, 6 y 6 de cada lado. 100 soldados peleando: 167 FPS de media y 79 en el peor 1 %; con avión, fuego y helicóptero, 146 y 78; volando el dron, 142 y 80 (FPS medidos antes del último ajuste de la computadora, que no toca el dibujo).

### Entrega 14e (nieve)

Las 460 pasaron. En la nieve, 72 partidas por puntos y 16 por destrucción acabaron todas: por puntos ganó 40 de 72 el lado de abajo y 44 de 72 el Mando Interior, que cruza el hielo con más gente; con esa muestra no se distingue del azar. El mismo combate de 100 soldados: 164 FPS de media y 76 en el peor 1 % en la nieve, contra 166 y 78 en Paso de Varn.

### Entrega 14d (fortín)

Las 454 pasaron. Entre dos comandantes, 40 de 40 partidas acabaron: 22 min de media, la más larga 40. La prueba de duración pedía menos de 40 y ahora pide menos de 60 y una media menor de 28: una pareja se pasó por segundos. El mismo combate de 100 soldados: 158 FPS de media y 76 en el peor 1 %, como la 14c.

### Entrega 14c (casas por dentro)

Las 444 pasaron; una de tiempo, solo con la PC libre. El mismo combate, tres vueltas alternadas: 160 FPS de media y 76 en el peor 1 %, lo mismo que la 14b (160 y 76).

### Entrega 14b (casas fortificadas y azoteas)

Las 438 pasaron. El mismo combate de 100 soldados, dos vueltas alternadas en la misma sesión: 144 FPS de media y 72 en el peor 1 %, contra 144 y 73 de la 14a. (Ese día la PC corría más despacio que cuando se midió la 14a.)

### Entrega 14a (conquista)

El mismo combate, tres corridas alternadas: 169 FPS de media y 80 en el peor 1 %, contra 167 y 79 de la anterior.

### Entrega 13c (mapa vivo)

El mismo combate, tres corridas alternadas: 169 FPS de media y 79 en el peor 1 %, contra 165 y 79 de la anterior.

### Entrega 13b (granadas y humo)

El mismo combate, tres corridas alternadas: 169 FPS de media y 80 en el peor 1 %, contra 171 y 82 de la anterior. Con seis nubes de humo en pantalla y poca tropa: 216 contra 239 sin humo.

Ojo al medir: con otro juego abierto, esta misma prueba daba 7 FPS, también con el código anterior.

### Entrega 8c-1 (menús y dificultad)

El mismo combate, tres corridas alternadas: 185 FPS de media y 85 en el peor 1 %, contra 184 y 85 de la anterior.

Godot a veces se cierra al terminar la primera importación de una copia recién hecha, también con versiones anteriores. Volver a abrir basta: lo importado queda.

### Entrega 13a (panel de mando)

Combate de 50 contra 50 con 12 blindados en Paso de Varn, tres corridas alternadas, sin nadie elegido: 175 FPS de media y 84 en el peor 1 %, contra 172 y 81 de la anterior.

Con 44 soldados elegidos y nueve grupos, en otro combate: 173 FPS de media contra 183. El panel cuesta unos 0.3 ms por cuadro.

### Entrega 8b (sonido y daño visible)

Combate de 50 contra 50 con 12 blindados en Paso de Varn, tres corridas de cada versión, alternadas: 166 FPS de media y 81 en el peor 1 %, contra 165 y 81 de la anterior.

Con los disparos en `.ogg` daba 152 y 68, contra 176 y 83: cada disparo preparaba su descompresor en ese instante. En `.wav` arrancan casi gratis.

### Entrega 12c (marcas y huellas)

50 contra 50, dos corridas de la versión nueva y una de la anterior, alternadas:

| Lugar | Cerca | Peor 1 % | Lejos | Peor 1 % |
|---|---|---|---|---|
| Tianguis, antes | 174 | 89 | 148 | 83 |
| Tianguis, ahora | 156 a 158 | 82 | 137 | 79 |
| Centro, antes | 159 | 82 | 134 | 78 |
| Centro, ahora | 158 | 82 | 140 | 80 |

Tick en el tianguis: mediana de 4.0 ms, contra 3.8 con el lote vacío.

Las bardas pintadas no se notan: entre 147 y 149 FPS junto a ellas, contra 145 sin ellas.

### Entrega 12b (Villa Salitre)

50 contra 50 en tres lugares de la ciudad: 155 FPS de cerca (peor 1 %, 84) y de 132 a 135 de lejos (peor 1 %, 80). Paso de Varn no cambia: 173 contra 162 de la versión anterior, dos corridas de cada una.

### Entrega 12a (512 m y minimapa)

Mosaico de copias de Paso de Varn, 50 contra 50, con la PC conectada:

| Lado | Carga antes | Carga ahora | FPS de cerca | FPS de lejos |
|---|---|---|---|---|
| 512 m | 11.7 s | 1.7 s | 137, peor 1 % 74 | 113 y 71 |
| 640 m | 17.9 s | sin medir | 136 y 71 | 112 y 67 |
| 768 m | 25.9 s | 3.0 s | 125 y 66 | 107 y 62 |

Los FPS de 640 y 768 son sin minimapa. En los mapas de siempre no cambian: Paso de Varn, 178 contra 185 de la versión anterior; Puerto Coral, 201 contra 200 (dos corridas de cada uno).

En 512 m, 10 de 12 partidas entre computadoras terminan antes de 60 minutos; la mediana es de 40.

### Entrega 11f (mapas generados)

Combate de 50 contra 50 con 12 blindados, dos corridas de cada uno: mapa 777 (con río), 207 FPS; mapa 4 (campo abierto), 227; Paso de Varn, 190 contra 184 de la versión anterior. El peor 1 %, 87.

### Entrega 11e (informe final)

Combate de 50 contra 50 con 12 blindados, dos corridas alternadas con la versión anterior: Paso de Varn, 190 FPS contra 184; Puerto Coral, 206 contra 202. El peor 1 %, 89. Las 96 partidas entre computadoras salen idénticas a las de antes.

### Entrega 11h (patrullas)

Combate de 50 contra 50 con 12 blindados, media de cuatro corridas alternadas con la versión anterior: Paso de Varn, 174 FPS contra 172; Puerto Coral, 189 contra 187. El peor 1 % de todas, 80. Entre corridas de la misma versión hubo hasta 38 FPS de diferencia, así que no se distinguen.

Tick con 100 soldados durante un minuto, en patrulla contra avanzando: 2.3 ms de mediana en ambos; peor 1 %, 10.0 contra 7.6 ms; máximo, 20.4 contra 17.0.

### Entrega 11g (iniciativa)

Medido alternando dos veces con la 11d. Combate de 50 contra 50 con blindados: Paso de Varn, 193 y 190 FPS de media, y 85 y 89 en el peor 1 %, contra 195 y 188, y 90 y 87. Puerto Coral, 205 y 206, y 99 y 101, contra 208 y 209, y 101 y 102.

El peor caso para la iniciativa es otro: 100 soldados peleando sin ninguna orden. Tick, 4.2 a 4.7 ms de mediana y 12.2 a 14.1 en el peor 1 %, en 3 semillas; la 11d daba de 2.0 a 8.2 y de 11.7 a 19.6. Pasa un poco de los 4 ms de presupuesto, igual que antes.

### Entrega 11d (heridos a cuestas y prisioneros)

Medido alternando dos veces con la versión anterior. Combate de 50 contra 50 con blindados: Paso de Varn, 190 y 192 FPS de media, y 89 y 87 en el peor 1 %, contra 192 y 192, y 87 y 91. Puerto Coral, 207 y 209, y 101 y 101, contra 210 y 205, y 102 y 100. No hay diferencia.

### Entrega 11b (transporte y base avanzada)

Medido alternando dos veces con la versión anterior, con la PC conectada. Combate de 50 contra 50 con blindados: Paso de Varn, 187 y 194 FPS de media, y 88 y 89 en el peor 1 %, contra 170 y 180, y 85 y 84. Puerto Coral, 207 y 204, y 101 y 102, contra 215 y 211, y 103 y 102. La diferencia está dentro de lo que varía una medición.

### Entrega 11c (muros, árboles y puentes)

Medido alternando con la versión anterior, con la PC conectada. Combate de 50 contra 50 con blindados: Paso de Varn, 197 FPS de media y 90 en el peor 1 %, contra 198 y 92; Puerto Coral, 209 y 100, contra 216 y 106.

Tick con tanques, morteros y obuses: 3.5 ms de mediana y 5.3 en el p99, contra 3.5 y 4.9. Romper un muro o un árbol cuesta 0.6 ms y levantar un puente, 3. Al caer un puente, con 60 unidades en camino, ese tick sube entre 14 y 46 ms, porque quienes iban por ahí buscan otra ruta.

### Entrega 11a (soldados en casas)

Medido alternando con la versión anterior, con la PC conectada. Combate de 50 contra 50 en Paso de Varn: 200 FPS de media y 98 en el peor 1 %, contra 206 y 99. En Puerto Coral, 229 y 114. En batería, la misma escena baja a 86 y 45.

Tick en combate: 3.3 ms de mediana, contra 3.4. En otra prueba en batería, con 50 de los 100 dentro de casas baja de 7.3 a 4.6: ya no buscan camino ni cobertura.

### Entrega 10i-2 (mapas grandes)

Mosaico de copias de Paso de Varn, 50 contra 50 con blindados, **con la PC en batería** (la tarjeta se limita sola a 120 FPS). Media y peor 1 %:

| Lado | Antes, cámara lejos | Ahora, cámara lejos | Ahora, cerca |
|---|---|---|---|
| 128 m | 107 y 65 | 101 y 61 | 103 y 63 |
| 384 m | 33 y 31 | 91 y 59 | 99 y 58 |
| 512 m | sin medir | 87 y 54 | 104 y 59 |

Ordenar a 50 soldados que crucen el mapa: 15.7 ms en 384 m (antes 42.9) y 15.0 en 512 (antes 77.0). Tick con 100 en marcha en 384 m: 3.0 de mediana y 6.4 en el peor 1 %. Carga: 5 s en 384 m y 8.5 en 512.

### Entrega 10i-1 (Puerto Coral)

En el puerto, combate de 50 contra 50: 199 FPS de media y 92 en el peor 1 %. Con 12 blindados: 203 y 103. Con 8 tanques, 12 morteros y 6 obuses: 158 y 87. El puerto entero a la vista, sin ejércitos: 251 y 220. En Paso de Varn, el mismo combate da 156 y 95: casi igual que antes.

Tick en combate: 3.6 ms de mediana, 8.2 en el peor 1 % y 13.4 de máximo. Con tanques y artillería: 3.8, 8.4 y 17.9. El máximo más alto fue de 20.6, con camionetas y camiones.

### Entrega 10h (con dos bandos distintos)

Combate de 50 contra 50, cada bando con sus modelos: 160 FPS de media y 97 en el peor 1 %. Con 12 blindados: 155 y 90. Con 60 defensas: 149 y 88. Con 8 tanques, 12 morteros y 6 obuses: 138 y 77.

Tick en combate: 3.5 ms de mediana, 7.9 en el peor 1 % y 12.6 de máximo. Con 14 blindados: 4.0, 7.4 y 18.4. Con tanques y artillería: 3.8, 7.6 y 18.0.

### Entrega 10g (con tanques, morteros y obuses)

Combate de 50 contra 50 con 8 tanques, 12 morteros y 6 obuses: 153 FPS de media y 87 en el peor 1 %. Sin ellos: 162 y 97. Con 12 blindados: 157 y 91. Con 60 defensas: 150 y 88.

Tick en combate: 3.4 ms de mediana, 8.0 en el peor 1 % y 12.3 de máximo. Con 8 tanques, 12 morteros y 6 obuses: 3.9, 7.5 y 17.8 ms.

### Entrega 10f (con ingenieros y defensas)

Combate de 50 contra 50: 161 FPS de media y 101 en el peor 1 %. Con 8 ingenieros y 60 defensas: 147 y 86. Con 12 blindados: 157 y 95.

Tick en combate: 3.4 ms de mediana, 8.0 en el peor 1 % y 12.5 de máximo. Con 12 ingenieros y 60 defensas: 3.4, 8.4 y 15.7 ms. Con blindados: 3.8, 7.3 y 18.2 ms.

### Entrega 10e (con camionetas y camiones)

Combate de 50 contra 50: 163 FPS de media y 100 en el peor 1 %. Con 5 camionetas y 5 camiones por bando: 158 y 95. Con 12 blindados: 157 y 96. Con 100 al puente: 155 y 98.

Tick en combate: 3.3 ms de mediana, 7.7 en el peor 1 % y 12.2 de máximo. Con 20 camionetas y camiones: 3.5, 7.7 y 21.0 ms.

### Entrega 10d (con tiradores y drones)

Combate de 50 contra 50: 162 FPS de media y 103 en el peor 1 %. Con 5 tiradores y 5 drones en vuelo por bando: 160 y 106. Con médicos: 163 y 113. Con 12 blindados: 159 y 97. Con 100 al puente: 155 y 96. Pueblo en ruinas: 143 y 102.

Tick en combate: 3.3 ms de mediana, 7.7 en el peor 1 % y 12.3 de máximo. Con 12 tiradores y hasta 14 drones a la vez: 3.0, 7.3 y 12.4 ms. `medir.gd -- carpeta ticks` mide solo esto.

### Entrega 10c (con rangos)

Combate de 50 contra 50: 162 FPS de media y 105 en el peor 1 %. Con 12 blindados: 158 y 100. Tick en combate: 3.0 ms de mediana, 7.4 en el peor 1 % y 12.1 de máximo.

### Entrega 10b (con médicos y heridos)

Combate de 50 contra 50: 163 FPS de media y 106 en el peor 1 %. Con 4 médicos y 8 heridos por bando: 166 y 116. Con 12 blindados: 158 y 99. Con 100 al puente: 154 y 100.

Tick en combate: 3.1 ms de mediana, 7.5 en el peor 1 % y 12.1 de máximo. Con 12 médicos y heridos: 3.0, 7.4 y 12.2 ms.

### Entrega 8d (con casas que se derrumban)

| Escena | FPS de media | Peor 1 % |
|---|---|---|
| 50 contra 50 con todo el pueblo dañado o en ruinas | 221 | 119 |
| 50 contra 50, 12 de ellos blindados | 261 | 109 |
| 50 contra 50, solo soldados | 276 | 123 |
| 100 cruzando el puente | 231 | 111 |

Tick en combate: 2.9 ms de mediana, 7.2 en el peor 1 % y 12.0 de máximo. Con 14 blindados: 3.4, 6.9 y 17.6 ms.

**Lección:** quitar un obstáculo pegado a otro recalculaba las rutas de todo el mapa y costaba 121 ms. También pasaba al caer cualquier edificio. Ahora se actualiza solo el hueco: 1.2 ms la peor casa y 1.0 ms el Puesto de Mando.

## 9. Pruebas

- `PROBAR.bat` corre todo sin ventana, en cerca de dos minutos. Para una parte: `godot --headless --path . -s pruebas/correr.gd -- rutas`. Un error del motor durante una prueba también cuenta como fallo.
- `godot --path . -s pruebas/medir.gd -- carpeta` mide FPS y guarda capturas. Con el nombre de una toma al final, hace solo esa; varias, separadas con comas. Un tercer dato cambia de ciudad: `... carpeta 50v50 puerto_coral`. Las tomas 40 a 42 son del puerto.
- Una prueba nueva es un método `prueba_...` en un archivo `pruebas/prueba_*.gd` que hereda de `Caso`.

## 10. Decisiones

| # | Decisión | Motivo |
|---|---|---|
| 1 | Godot 4.7.2 + GDScript | Ya instalado y el rendimiento sobra |
| 2 | Renderizador Forward+ | Mejores luces y sombras; tu GPU lo mueve bien |
| 3 | Cámara ortográfica inclinada, giro de 90° | Aspecto isométrico y selección precisa |
| 4 | Terreno plano para la simulación en la base | Las alturas complican visión, rutas y cobertura a la vez |
| 5 | Pruebas propias, sin complementos | Menos dependencias; se corren con un comando |
| 6 | Código y comentarios en español | Es el idioma del equipo |
| 7 | El mapa es texto dentro de un `.tres`, un carácter por celda | Se edita a mano y Git muestra los cambios |
| 8 | Mapa de 128×128 m con simetría de 180° | Ambos bandos tienen el mismo terreno; una prueba lo exige |
| 9 | La cámara limita su centro, no toda la pantalla | Así las bases, cerca de las esquinas, se pueden centrar |
| 10 | El suelo se dibuja por código; las casas y los árboles son piezas de Blender | El mapa se puede cambiar sin volver a modelar |
| 11 | `principal.gd` marca el ritmo: ticks fijos y dibujo interpolado | Una sola pieza une simulación y vista |
| 12 | El modelo de cada unidad es una escena que hereda de `ModeloUnidad` | Se cambia el arte sin tocar la simulación |
| 13 | Punto imposible: se va a la celda pisable más cercana y la marca sale ámbar | La orden siempre se cumple y se avisa |
| 14 | Los soldados tapados se ven como silueta | No se pierde a nadie detrás de una casa |
| 15 | Los aliados se empujan y, tras 5 s sin avanzar, se cuelan | Obedecer importa más que no rozarse |
| 16 | En grupo cada quien va a su propia velocidad | Un ametrallador lento no frena a todos |
| 17 | Solo el fusilero dispara caminando, con la mitad de puntería | Da sentido a detenerse y a *avanzar atacando* |
| 18 | No hay fuego amigo en la base | Con 100 soldados juntos sería frustrante y costoso |
| 19 | Diez enemigos quietos defienden su lado hasta la Entrega 5 | Hacen falta para probar el combate |
| 20 | `principal.gd` precarga el modelo del soldado | Sin eso, Godot avisa de memoria sin liberar al cerrar |
| 21 | Moverse o estar a un paso del muro anula la cobertura | Regla simple de ver y de explicar |
| 22 | El escudo se pinta de rojo cuando lo flanquean | El jugador entiende por qué está perdiendo |
| 23 | *Alto* permite cubrirse; *mantener* no | El jugador elige entre soldados listos o soldados fijos |
| 24 | Si otro ocupa su destino y no cede, el soldado se queda al lado | Llegar a menos de 1.5 m es mejor que empujar sin fin |
| 25 | `arte/muestra/` es una galería de los modelos definitivos (reemplaza al soldado de muestra) | Se revisan de cerca sin jugar una partida |
| 26 | Las bases se ven siempre, aunque las cubra la niebla | El jugador sabe a dónde ir; el comandante también lo sabe |
| 27 | Quedarse sin soldados es perder, hasta que se pueda reclutar | Si no, la partida quedaría viva sin que nadie pueda ganar |
| 28 | Todas las armas dañan edificios; el cohete, mucho más | Nadie queda sin forma de ganar si pierde a sus antiblindaje |
| 29 | Cuatro puntos: uno cerca de cada base y uno junto a cada puente lateral | El propio es fácil; los otros obligan a salir a pelear |
| 30 | Los edificios se levantan solos, sin constructor | DISENO.md no incluye trabajadores |
| 31 | No se puede cancelar una obra ni vender un edificio | No está en el diseño de la base |
| 32 | El taller repara edificios a 8 de vida por segundo tras 6 s sin fuego | Le da utilidad antes de que exista el blindado |
| 33 | Los dos bandos empiezan con 4 fusileros en lugares opuestos | Es lo que pide DISENO.md y ahora ya se puede reclutar |
| 34 | Quedarse sin soldados ya no es perder (reemplaza a la 27) | El Puesto siempre cobra y puede reclutar |
| 35 | Máximo de 50 soldados por bando | Mantiene la partida dentro de los 100 soldados medidos |
| 36 | Una partida cargada empieza en pausa | Da tiempo a recordar cómo iba |
| 37 | Se puede guardar en combate y en pausa | La partida cargada sigue exactamente igual, así que no hay motivo para impedirlo |
| 38 | El blindado aparta a la infantería, también a la enemiga, pero no la atropella | Atropellar pediría reglas nuevas y castigaría errores de ruta |
| 39 | Un vehículo atascado 7 s atraviesa a otro | Se ve menos mal que incumplir una orden |
| 40 | El blindado cuenta como uno de los 50 | Un solo límite es más fácil de entender |
| 41 | Los restos de un blindado no estorban | Un puente tapado para siempre arruinaría la partida |
| 42 | Animaciones propias, sin Mixamo ni Quaternius | Mismo estilo, sin licencias ajenas y se rehacen con un comando |
| 43 | Color en los vértices, sin texturas | Archivos chicos, estilo parejo y el bando se cambia sin duplicar modelos |
| 44 | El hospital es un edificio que se construye | Lo pidió el usuario; no viene con la base |
| 45 | Marcas inventadas, no IMSS ni otras reales | Son marcas registradas y el juego se piensa vender |
| 46 | La cruz del hospital es blanca sobre el color de su marca | La cruz roja sobre blanco es un emblema protegido |
| 47 | Un cohete no falla contra una casa | Es enorme; fallarla se vería absurdo |
| 48 | Todos ven caer una casa, aunque la tape la niebla | Es terreno, como los puntos de suministro; recordar cómo estaba complicaría la vista |
| 49 | La computadora no usa blindados para tirar casas | Tardan dos minutos: le conviene más rodearla |
| 50 | No se construye sobre el escombro | Limpiarlo pediría otra orden y no está en el diseño |
| 51 | Texturas propias calculadas por script (cambia la 43) | El aspecto realista las necesita; así no hay licencias ajenas ni descargas |
| 52 | El desgaste sale del lugar en el mundo, no de cada modelo | Una sola textura sirve para todo y nada se repite igual |
| 53 | El uniforme lleva 20 % del color del bando | Más se ve de juguete; menos, no se distinguen de lejos |
| 54 | Los cráteres no se guardan ni dan cobertura | Son adorno; darles reglas es una decisión de diseño aparte |
| 55 | El herido va en otra lista, no es un estado de la unidad | Ninguna regla existente tiene que aprender qué es un herido |
| 56 | Los explosivos matan sin dejar herido | Le da un peso propio a los cohetes y evita campos llenos de heridos |
| 57 | Nadie remata heridos | Es más limpio de leer y no premia gastar tiros en el suelo |
| 58 | El médico no se adelanta a quien pelea | Su pistola alcanza 15 m: avanzando igual que los demás, acabaría delante de todos |
| 59 | La experiencia se reparte por daño, no por el último tiro | Con el último tiro casi no ascenderían el ametrallador ni el antiblindaje |
| 60 | El rango no da más vida | Perder a un veterano tiene que ser posible y doler |
| 61 | Mejoras de 3 %, 2 % y 10 % por rango | Con 8 %, 6 % y 20 % el veterano ganaba 97 de cada 100 duelos |
| 62 | El dron no es una unidad | Tendría que exceptuarse en rutas, choques, cobertura, tropas y captura |
| 63 | Disparar delata al tirador a cualquier distancia | Sin eso, quien lo sufre no sabría ni a dónde mandar a alguien |
| 64 | El tirador falla más y tarda 4.5 s | Con la primera propuesta, dos sumaron 75 bajas en una partida |
| 65 | El comandante pide especialistas la mitad de las veces | Al azar entre todos, casi nunca llegaba a tener un operador |
| 66 | Los puntos pagan igual y el camión trae un extra | Que todo dependiera de camiones cambiaría una economía ya aprobada |
| 67 | Un camión por punto | Sin ese tope convendría llenar de camiones el punto más seguro |
| 68 | El camión mide menos que uno real | En fila se encimaba con el de adelante: para chocar, un vehículo es un círculo |
| 69 | El comandante espera para reponer un camión | Compraba uno tras otro para la misma emboscada: perdió 8 en una partida |
