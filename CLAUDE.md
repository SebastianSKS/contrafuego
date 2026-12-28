# CONTRAFUEGO (nombre provisional)

RTS isométrico de guerra moderna. Godot 4.7.2, GDScript, Blender. Solo PC, un jugador contra la computadora.

**Al iniciar cada sesión lee:** PROGRESO.md (dónde vamos), ARQUITECTURA.md (cómo se construye) y DISENO.md (qué se construye).

## Trato
- Responde en español, claro y sin rodeos. El usuario estudia Ingeniería en Sistemas y aprueba cada entrega.
- Da pasos concretos para abrir y probar el juego.

## Reglas de trabajo
1. Entregas pequeñas en el orden de PROGRESO.md. Cada una terminada, probada y con su commit antes de seguir. Espera aprobación entre entregas.
2. Nada de TODOs, funciones vacías ni botones sin efecto. Si no cabe, se hace más chico.
3. Corre todas las pruebas antes de cerrar. No rompas lo que ya funciona.
4. No digas que algo funciona sin haberlo ejecutado. Lo que solo el usuario pueda comprobar, dale los pasos.
5. **Pregunta antes de** instalar, descargar, borrar o cambiar el diseño. Los detalles menores decídelos y anótalos.
6. Si un error persiste tras 3 intentos, explica las opciones.
7. Al cerrar: qué quedó, cómo probarlo, capturas, FPS y qué sigue. Actualiza PROGRESO.md.

## Alcance
Base: 1 mapa, 2 bandos, 3 soldados, 1 vehículo, 4 edificios (el Hospital y las casas que se derrumban los pidió el usuario el 2026-12-25). El 2026-12-25 pidió además todo lo investigado en Defilade: son las entregas 10a a 10l de PROGRESO.md, una por una y en ese orden (la 10i, una ciudad por entrega). Ese mismo día pidió sumar las seis de la lista 11 (11a a 11f), que van antes de la 10i-3. El 2026-12-26 pidió más autonomía (11g) y patrullar casa por casa (11h), y dos ciudades principales de 512 m basadas en Bajmut y Azovstal con marcas inventadas (12a a 12d), en lugar de las 10i-3 a 10i-7. También ese día pidió la interfaz por pasos (13a, 13b y 8c) y, tras ver un video de Defilade, seis cosas más en orden y **sin esperar aprobación entre ellas**: 13c, 14a a 14e y 10j. Después pidió un modo de conquista por zonas (6 por mapa): son las 15a a 15c. Y antes de eso, rehacer menús, interfaz e iconos y dar a cada ejército sus propios soldados y vehículos (16). El 2026-12-27 dio ilustraciones para los anuncios de las tiendas (17). Ese día, con lo que dijeron quienes lo probaron, pidió más tiempo antes de las oleadas, reclutar por escuadras, mascotas políticas en algunas bardas, mapas más grandes y naturales, y menús que no parezcan de IA (18a a 18e). También ese día dio dos guías en video de Defilade y pidió mejorar con lo que faltara: trincheras arrastrando y pozos, obras nuevas, soldados sobre el tanque y paracaidistas (19a a 19d). Después pidió que los soldados se recluten solo por pelotones, y que junto a un hospital se curen y se repongan solos (20), y que las oleadas del modo por zonas no se encimen ni sea imposible empezar (21). Después, interferencia contra drones y camiones que pagan más lejos (22), y fortines en cadena (23). El 2026-12-27, tras probarlo, pidió más cosas del original, un juego menos rápido, trincheras que funcionen, más opciones en los edificios, hasta tres bases avanzadas y suministros que lleguen solos en camiones (24). Ese mismo día pidió humo automático de los vehículos, zanja contra tanques y búnker de concreto (25). Después, emparejar los bandos en Villa Salitre (26), y pulir y mejorar todo, "desde movimiento todo edificios todo", para superar a Defilade (27 movimiento, 28 edificios y 29 combate), **sin esperar aprobación entre ellas**. Luego pidió cambiar el tono del juego a sobrio y crudo, sin censura (30); un ritmo más pausado, como el de Company of Heroes (31); soldados que se hablan y comandantes de infantería, mecanizados y aire que atienden sus peticiones (32); mejores vehículos del Mando Interior y más para los dos (33); más edificios y bases (34); sucesos al azar (35), y un mapa detallado hasta dar miedo, Villa Salitre (36). Al final quedan interfaz y tutorial (37). Nada fuera de esa lista. Sonido, menús y campaña van después; multijugador, no.

Estilo: guerra sucia y creíble con modelos y texturas propios (DISENO.md, sección 9).

## La base se aprueba si
- Las órdenes se obedecen siempre.
- Las unidades se cubren y no se atoran.
- 60 FPS con 100 soldados en la PC del usuario.
- Una partida completa sin errores.

## Comandos
- Jugar: `JUGAR.bat`. Probar: `PROBAR.bat`. Medir FPS y capturar: ver ARQUITECTURA.md, sección 9.
- El repositorio de GitHub es público. Los commits llevan solo al usuario como autor: sin `Co-Authored-By` ni otra mención, por petición suya.
- Tras crear una clase nueva (`class_name`), correr `godot --headless --import` antes de las pruebas.

## Reglas técnicas
- `sim/` no conoce nodos, física, `Input`, reloj ni azar global. La vista lee y nunca escribe.
- Todo cambio en la simulación entra como `Orden`, también los de la IA enemiga.
- Unidades, armas, edificios y facciones son Resources en `datos/`. Agregar uno no toca la lógica.
- El guardado lleva número de versión y migraciones.
- La orden del jugador siempre gana sobre la IA (DISENO.md, sección 7).

## Costo y licencias
- $0. Solo assets cuya licencia permita vender el juego; prioridad CC0. Si algo solo existe de pago, dilo y propón la alternativa gratis.
- Anota cada asset en CREDITOS.md antes de usarlo.
- Archivos de Mixamo y packs QAL de Quaternius: nunca en un repositorio público. Van en `arte/privado/`, que Git ignora.
- No copiar nombres, arte, código, textos ni interfaz de Defilade.
