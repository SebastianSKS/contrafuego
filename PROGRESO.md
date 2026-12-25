# Progreso

**Ahora:** Entrega 2a terminada, esperando aprobación.
**Sigue:** Entrega 2b, movimiento en grupo: que no se atraviesen ni se atoren. No requiere instalar ni descargar nada.

## Entregas

Las grandes van partidas. Cada parte se termina, se prueba y lleva su commit.

| # | Contenido | Se da por buena si | Estado |
|---|---|---|---|
| 0 | Revisión de PC, investigación, plan y diseño | Lo apruebas | Aprobada |
| 1 | Proyecto, pruebas, cámara y mapa de prueba | La cámara se mueve, gira, acerca y no sale del mapa | Aprobada |
| 2a | Simulación, selección y mover una unidad | Clic, caja, doble clic y grupos funcionan | Por aprobar |
| 2b | Movimiento en grupo | 100 soldados cruzan un paso estrecho y llegan todos, en 20 semillas distintas | Pendiente |
| 3 | Disparo, daño, línea de visión y niebla de guerra | Nadie dispara a través de muros | Pendiente |
| 4a | Cobertura con dirección y supresión | Flanquear cambia el resultado de forma medible | Pendiente |
| 4b | Comportamiento automático y contrato de obediencia | Pasan todas las reglas de la sección 7 de DISENO.md | Pendiente |
| 5 | Enemigo, victoria y derrota | La computadora ataca y la partida termina | Pendiente |
| 6a | Suministros, puntos de captura y edificios | Se construye y se cobra | Pendiente |
| 6b | Reclutamiento, IA con economía y guardado | Partida completa, guardar y cargar da el mismo estado | Pendiente |
| 7 | Vehículo | No se atora y los cohetes lo frenan | Pendiente |
| 8a | Modelos y animaciones | Se distingue cada tipo desde lejos, 60 FPS | Pendiente |
| 8b | Sonido y efectos | Cada acción importante se oye | Pendiente |
| 8c | Menús y tutorial | Alguien que no conoce el juego lo termina sin ayuda | Pendiente |
| 9 | Ejecutable para Windows | Abre y se juega fuera del editor | Pendiente |

## Qué falta instalar (con tu permiso, cuando toque)

| Qué | Para | Cuándo |
|---|---|---|
| Blender 4.5 LTS (gratis, por winget) | Modelos propios | Antes de la 8a |
| Plantillas de exportación de Godot 4.7.2 (gratis) | Crear el `.exe` | Antes de la 9 |

## Riesgos

| Riesgo | Qué haremos |
|---|---|
| El arte llega tarde y no convence | Al cerrar la 4b te muestro un soldado de muestra para validar el estilo |
| Unidades atascadas | Pruebas automáticas con pasos estrechos desde la 2b |
| La IA "ayuda" y desobedece | Contrato de obediencia con pruebas |
| El alcance crece | La campaña espera a que apruebes la base |
| Disco C: con 92 GB libres | Alcanza de sobra; el proyecto será pequeño |

## Bitácora

### 2026-12-25: Entrega 2a
- Selección con clic, caja, doble clic, Mayús y grupos 1 a 9. Mover, encadenar destinos, alto y pausa con órdenes.
- Tres tipos de soldado provisionales, 8 en total, que se distinguen por arma y mochila.
- 40 pruebas; varias juegan mandando clics y teclas reales al juego completo.
- **Límite conocido:** en marcha los soldados se atraviesan entre sí. Al llegar cada uno tiene su lugar. Se resuelve en la 2b.

### 2026-12-25: Entrega 1
- Mapa "Paso de Varn": río con tres puentes, pueblos, bosques, muros altos y bajos.
- Cámara con flechas, bordes, arrastre, zoom hacia el cursor, giro y volver a la base.
- 16 pruebas automáticas. Encontraron que la cámara se movía sola al abrir; corregido.
- `JUGAR.bat` y `PROBAR.bat` comprobados en una copia limpia del proyecto.

### 2026-12-25: Entrega 0
- PC: Ryzen 7 7840HS (8 núcleos), 15.2 GB de RAM, RTX 4060 Laptop de 8 GB, pantalla 1920×1200 a 144 Hz.
- Instalado: Godot 4.7.2, Git 2.49, Python 3.14. Falta Blender.
- Licencias comprobadas (ver CREDITOS.md). Prueba de rendimiento en ARQUITECTURA.md.
