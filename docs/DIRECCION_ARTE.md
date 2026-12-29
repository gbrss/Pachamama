# Dirección de arte: diorama andino pictórico

Esta es la biblia visual del juego. Las imágenes de referencia aprobadas están en `docs/referencias/` y son el objetivo de aspecto. Cuando una tarea toque render, modelos, materiales, iluminación o interfaz, se trabaja contra este documento y se entrega una captura comparable con la referencia.

## Referencias oficiales

- `referencias/referencia-base-pc.jpg`: base del jugador, economía, HUD de PC y minimapa.
- `referencias/referencia-combate-huaca.jpg`: isla central, combate, paqo, amaru y botón de poder.
- `referencias/referencia-movil.jpg`: interfaz táctil, grupos de control y menú radial.
- `referencias/referencia-menu-principal.jpg`: pantalla principal, título, fondo del Valle Andino y botones del MVP.
- `referencias/referencia-eleccion-dios-menor.jpg`: avance a la Edad Clásica, tarjetas de Apu y Chaska con poder y pasiva.

### Qué se copia de las referencias

La cámara, la paleta, la luz cálida, la densidad de vegetación y props, las siluetas de edificios de piedra, adobe y paja, los estandartes de color de equipo, el río turquesa, las montañas nevadas de fondo, los anillos de selección luminosos y la interfaz azul noche con bordes dorados y patrones geométricos.

### Qué no se copia

- Los nombres del menú radial móvil: debe decir Huaca, Andén y Colca, no Plaza, Chacra ni Almacén.
- El minimapa circular del combate: el Valle Andino tiene río diagonal, como en la referencia de PC.
- El amaru como dragón: es una serpiente andina del agua, sin patas, con aletas y cresta, más serpiente que dragón.
- El nivel de detalle literal: las referencias son concepto. El juego usa modelos más simples con las mismas siluetas y colores para rendir en Android gama media con 200 unidades.

## Estilo en una frase

Diorama andino pictórico: formas redondeadas y legibles, colores saturados pero naturales, luz de mañana dorada, sombras suaves azul verdosas, nada fotorrealista y nada de low poly plano sin textura. Cada unidad se reconoce por silueta y color de equipo a la distancia normal de cámara.

## Cámara

- Perspectiva con FOV 32, inclinación de 50 grados, norte fijo arriba de la pantalla. Sin rotación libre.
- Zoom por altura de cámara: cerca 26 m, normal 42 m, lejos 68 m. La vista normal es la de las referencias.
- La cámara mira siempre al mismo ángulo en PC y en celular para que el minimapa signifique lo mismo.
- Suavizado de movimiento e interpolación entre ticks de simulación. La cámara nunca afecta la simulación.

## Paleta

| Uso | Color | Hex |
| --- | --- | --- |
| Verde andén | hierba y cultivos | #6FA84F |
| Verde oscuro | bosque de queuña, sombras | #2F6B3A |
| Ocre | tierra, caminos | #C98B4B |
| Terracota | adobe, techos de teja | #B85C38 |
| Piedra | muros, puentes, huacas | #8A7F72 |
| Paja | techos | #D9A85C |
| Turquesa | río | #19B8C4 |
| Dorado Inti | sol, favor, bordes de interfaz | #F2B33D |
| Azul equipo | jugador 1 | #1E6FD9 |
| Rojo equipo | jugador 2 | #C93A32 |
| Azul noche | paneles de interfaz | #10243E |
| Crema | texto de interfaz | #FFF3D6 |

El color de equipo cubre cerca del 40 por ciento de la superficie visible de cada unidad: ropa, escudo y estandarte. En edificios va en estandartes, franjas textiles y trim del techo, nunca tiñendo todo el edificio.

## Iluminación y ambiente

- Sol direccional cálido de mañana, sombras suaves de un solo mapa de sombras de 2048, distancia de sombra ajustada al zoom.
- Luz ambiental celeste y crema: las sombras se ven azul verdosas, nunca negras.
- Niebla ligera azulada solo para el fondo: montañas y bordes del mapa. Nunca tapa unidades jugables.
- Corrección de color: saturación cerca de 1.15, contraste cerca de 1.05, tonemapping suave. Brillo reservado para poderes, selección y botones activos.
- Fondo fuera del área jugable: cordillera nevada, laderas con andenes lejanos y cascadas decorativas. No bloquea ni se puede construir ahí.

## Terreno y agua

- Terreno con variación suave de altura decorativa. La altura no afecta gameplay en el MVP.
- Superficie pintada por zonas: hierba con variación, tierra en caminos y alrededor de edificios, arena y piedra en orillas, roca en cerros de oro. Nada de un solo verde plano.
- Andenes visuales en terrazas con muros de piedra, también como decoración en bordes del mapa.
- Río turquesa con movimiento, espuma en orillas y rocas, puentes de piedra con arco. El agua se lee como obstáculo sin necesidad de explicación.
- Vegetación y props con instancias: queuñas, arbustos de papas con flor, flores, rocas, cercas, canastos, troncos y fogatas. Los props decorativos no bloquean y no se seleccionan.
- Llamas decorativas cerca de las bases, sin colisión ni selección. Si en playtest se confunden con unidades, se retiran.

## Escala visual

La escala de las referencias manda. Unidades con proporciones heroicas, cabeza grande, armas exageradas:

| Elemento | Tamaño visual | Huella propuesta |
| --- | --- | --- |
| Aldeano y chasqui | 1.9 m de alto | radio de sim 0.35 m |
| Lancero, hondero, boleador | 2.0 m | radio 0.35 m |
| Champi | 2.3 m, ancho | radio 0.40 m |
| Paqo | 2.1 m, manto y tocado | radio 0.40 m |
| Amaru | 9 m de largo, flota a 1 m | radio 0.60 m |
| Centro del Ayllu | 12 por 10 m, 7 m alto | 10 por 10 celdas |
| Wasi | 6 por 5 m, 4 m alto | 5 por 5 |
| Colca | 6 por 5 m, 4.5 m alto | 5 por 5 |
| Andén | 9 por 9 m en terrazas | 7 por 7 |
| Huaca | 8 por 8 m | 7 por 7 |
| Cuartel | 9 por 7 m, 5 m alto | 8 por 7 |
| Atalaya | 4 por 4 m, 9 m alto | 4 por 4 |
| Huaca neutral | plataforma de 10 m | 8 por 8 |

Atención: las huellas actuales de `data/edificios_mvp.json` son más chicas que esta escala. Antes de cerrar el pathfinding del M1 hay que actualizar las huellas a la columna propuesta y revisar espacio de construcción en la base y distancias a recursos. El techo puede sobresalir un poco de la huella, la base del edificio no.

## Edificios

Lenguaje común: base de piedra, muros de adobe terracota u ocre, techo de paja con borde grueso, madera oscura en vigas y puertas, franja textil geométrica original bajo el techo y estandartes de color de equipo.

- **Centro del Ayllu**: el edificio más grande y reconocible, escalinata frontal, dos estandartes grandes con sol, patio de tierra.
- **Wasi**: casa simple, una puerta, ventana con luz cálida.
- **Colca**: estructura elevada sobre pilares de piedra, sacos y vasijas visibles, como en la referencia.
- **Andén**: terrazas de piedra con cultivos en hileras y un canalito de agua.
- **Huaca**: piedras talladas en círculo, altar con ofrendas, textil de colores, humo suave. Sin calaveras ni sacrificios.
- **Cuartel**: patio de entrenamiento, lanzas y escudos apoyados, estandarte militar.
- **Atalaya**: torre de piedra y madera con techo de paja y estandarte, como en la referencia móvil.

Estados visuales obligatorios: fundación y construcción por etapas con andamios, daño con humo y grietas según vida, destrucción con escombros que se desvanecen, punto de reunión con banderita de color de equipo.

## Unidades

Proporción cercana a 1:5 cabezas. Rostros simples, sin detalle fino: se lee la ropa, el arma y el color.

- **Aldeano**: poncho de color de equipo, canasto o herramienta según tarea.
- **Chasqui**: ropa ligera, quipu o bolsa de mensajes, postura de corredor, estela sutil al moverse rápido.
- **Lancero**: lanza larga, escudo redondo grande con emblema de equipo.
- **Hondero**: huaraca visible girando al atacar, bolsa de piedras.
- **Boleador**: boleadoras en la mano, ropa ligera, el más ágil visualmente.
- **Champi**: el más ancho, maza de cabeza estrellada grande, escudo pesado.
- **Paqo**: manto claro con bordes de colores, tocado con plumas, luz dorada al curar. No se ve como mago europeo.
- **Amaru**: serpiente turquesa y dorada con aletas y cresta, flota bajo, salpicadura al atacar y al moverse cerca del agua.

Animaciones mínimas por unidad: quieto, caminar, atacar, morir. Aldeano además recolectar y construir. La velocidad de animación de caminar calza con la velocidad de simulación para que no patine.

## Efectos

- Anillo de selección luminoso del color del jugador, caja de selección translúcida.
- Barras de vida chicas sobre unidades dañadas o seleccionadas, no sobre todas todo el tiempo.
- Proyectiles con estela corta: piedra de honda, boleadoras girando, chorro de agua del amaru.
- Cura del paqo: luz dorada suave y partículas ascendentes.
- Luz del Amanecer: destello cálido de pantalla y rayos sobre unidades curadas.
- Temblor del Apu: polvo, grietas luminosas en el radio y sacudida breve de cámara solo para quien lo ve de cerca.
- Camino de Estrellas: estelas celestes en los pies y brillo de estrellas.
- Captura de huaca neutral: círculo de radio visible al acercarse, progreso con color del jugador que captura y aviso en pantalla como el de la referencia.

## Interfaz

Paneles azul noche semitransparentes, bordes dorados y de bronce, esquinas con patrón geométrico andino original, íconos pintados con contorno consistente, texto crema. Tipografías según `docs/IDENTIDAD_VISUAL.md`, siempre con tildes y ñ correctas.

### PC, a 1920 por 1080

- Barra superior de 56 px: comida, madera, oro, favor, población, ayni con ícono y nombre de estado, edad y menú.
- Minimapa de 280 por 280 px abajo a la izquierda, con río diagonal, bases, huaca neutral y rectángulo de cámara.
- Panel inferior de selección de 180 px de alto: retrato, nombre, vida, grupo seleccionado y botones de acción o producción con costo y hotkey.
- Botón de poder divino grande y redondo a la derecha, con cooldown visible, como en la referencia de combate.
- Texto mínimo 14 px. Todo botón muestra costo y tecla al pasar el mouse.

### Celular, horizontal

- Minimapa arriba a la izquierda, recursos arriba al centro en una fila, ayni arriba a la derecha con barra de progreso.
- Grupos de control 1 a 4 a la izquierda, botones de acción grandes a la derecha, mínimo 64 px de toque con separación.
- Menú radial de construcción al centro inferior, con nombres correctos: Wasi, Colca, Andén, Huaca, Cuartel, Atalaya.
- Panel de selección compacto abajo a la izquierda con cantidad por tipo, como en la referencia.
- Respetar zonas seguras de pantalla y no tapar el centro con paneles permanentes.

### Pantalla principal

Fondo vivo del Valle Andino al amanecer con la misma escena del juego, no una ilustración separada: andenes, río turquesa, huaca central, montañas nevadas, sol Inti y el amaru serpiente emergiendo del agua. Título PACHAMAMA en letras de piedra dorada con cruz escalonada y sol, subtítulo "La tierra observa". Panel vertical a la izquierda con botones grandes: Escaramuza contra la IA, Crear sala, Unirse con código, Opciones y Créditos. Botón seleccionado en dorado, resto azul noche. Versión y licencia en letra chica abajo a la derecha. En celular los botones ocupan el ancho útil con mínimo 64 px de alto y el título se achica sin tapar el fondo.

### Elección de dios menor

Overlay sobre la partida con fondo desenfocado. Título "Avanzar a la Edad Clásica", subtítulo "Elige un dios menor" y barra de costo con 400 comida, 60 s y Requiere Huaca. Dos tarjetas grandes lado a lado: Apu en terracota y dorado con Temblor del Apu y pasiva de edificios, Chaska en turquesa y plateado con Camino de Estrellas y pasiva de velocidad. Cada tarjeta muestra arte, nombre, título, ícono y descripción del poder, pasiva y botón de elección de su color. Botón Cancelar abajo al centro. La tarjeta bajo el cursor o el toque se ilumina y crece levemente. En celular las tarjetas se apilan o se achican manteniendo texto legible y botones de mínimo 64 px. Los textos de poder y pasiva salen de los datos de balance, nunca escritos a mano en la escena.

## Presupuesto de rendimiento

La referencia es el objetivo de aspecto, no de conteo de polígonos:

- Menos de 100 draw calls en vista normal. Vegetación, rocas y props repetidos van con MultiMesh.
- Unidades entre 800 y 2000 triángulos, edificios entre 3000 y 8000, con LOD simple por distancia.
- Texturas en atlas de 1024, materiales compartidos por paleta. Nada de una textura única por unidad.
- 30 fps estables en Android gama media con 200 unidades y sombras activas. Si no se cumple, se baja detalle de props y sombras antes que legibilidad de unidades.

## Cómo se producen los assets

Claude Code programa la escena, la luz, los materiales, los shaders, la interfaz y la integración. No es un modelador 3D: los modelos detallados salen de Blender, hechos a mano, encargados o adaptados de assets con licencia compatible, y se exportan en glTF con escala en metros, origen en el suelo y materiales de la paleta.

Mientras no existan los modelos finales, Claude construye versiones procedurales con primitivas y materiales de la paleta que respeten silueta, escala y color de equipo. Cada modelo final reemplaza a su placeholder sin tocar la simulación.

Convención de archivos: `game/assets/modelos/unidad_lancero.glb`, `edificio_huaca.glb`, `prop_queuna.glb`. Animaciones dentro del mismo glTF con nombres quieto, caminar, atacar, morir, recolectar, construir.

## Aceptación visual de cada tarea

Ninguna tarea de render o interfaz se cierra sin captura. El procedimiento está en `docs/PROMPTS_VISUALES_CLAUDE_CODE.md`: escena fija de comparación, captura a 1920 por 1080, comparación lado a lado con la referencia y lista de diferencias. Criterios mínimos:

- Se distingue cada tipo de unidad y edificio a zoom normal sin leer texto.
- Se sabe de qué jugador es cada unidad por color en menos de un segundo.
- La interfaz se lee completa, con nombres correctos en español.
- La captura se parece a la referencia en cámara, paleta y luz, aunque el detalle sea menor.
- FPS y draw calls reportados en la misma entrega.
