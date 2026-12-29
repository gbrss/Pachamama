# Prompts visuales para Claude Code

Cómo pedirle a Claude Code que el juego se vea como las referencias de `docs/referencias/`. La regla es una escena por sesión, con captura de aceptación. Nada de pedir todo el arte en una sesión.

Antes de la primera sesión visual tiene que existir el proyecto Godot, tarea 1 del M0. Las sesiones visuales no tocan `game/sim/` ni cambian reglas: solo render, materiales, luz e interfaz.

## Preparación, una sola vez

Pega esto en una sesión:

---

Lee `CLAUDE.md` y `docs/DIRECCION_ARTE.md` completos, y mira las tres imágenes de `docs/referencias/`. Crea la herramienta de captura de comparación: una escena fija en `game/render/escena_comparacion.tscn` con tres cámaras guardadas que repliquen los encuadres de las referencias, base en PC, combate en la huaca y vista móvil, y un script en `tools/` que renderice cada cámara a 1920 por 1080 y guarde las capturas en `build/capturas/`. La escena parte vacía, solo con cámara, luz y fondo de la paleta. No toques la simulación. Al terminar, corre la captura y dime dónde quedaron los archivos y qué diferencias ves contra las referencias.

---

Con eso, cada sesión visual termina con la misma captura y se puede comparar avance real.

## Sesión V1: terreno, río y luz

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-base-pc.jpg`. En la escena de comparación, construye el entorno del Valle Andino según `docs/MAPA_VALLE_ANDINO.md`: terreno con variación de color por zonas, río turquesa diagonal con espuma en orillas, isla central, dos puentes de piedra, andenes decorativos, bosque de queuñas y rocas con instancias, montañas nevadas de fondo, sol cálido, sombras suaves, niebla de fondo y corrección de color de la paleta. Sin edificios ni unidades todavía. Al terminar, genera la captura de la cámara base y compárala con la referencia: dime qué calza, qué no, y los FPS y draw calls.

---

## Sesión V2: la base

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-base-pc.jpg`. Agrega a la escena de comparación la base azul con modelos procedurales placeholder que respeten silueta, escala y materiales del documento: Centro del Ayllu, dos Wasi, Colca elevada, andenes con cultivos, Huaca con piedras y ofrendas, estandartes azules, cercas, canastos y dos llamas decorativas. Aldeanos placeholder con anillos de selección recolectando papas y un chasqui corriendo. Al terminar, captura de la cámara base, comparación contra la referencia y reporte de rendimiento.

---

## Sesión V3: HUD de PC

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-base-pc.jpg`. Implementa el HUD de PC según la especificación de interfaz del documento: barra superior con recursos, población, ayni y edad, minimapa con río diagonal, panel inferior de selección con retrato y botones, y botón redondo de poder con cooldown. Datos de ejemplo fijos por ahora, sin conectar a la simulación, pero con la estructura lista para leer estado. Nombres correctos en español con tildes. Al terminar, captura y comparación contra la referencia.

---

## Sesión V4: combate en la huaca

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-combate-huaca.jpg`. En la cámara de combate de la escena de comparación, monta la isla central con la huaca neutral de piedra tallada, círculo de captura, lanceros azules contra honderos y boleadores rojos, un champi, un paqo curando con luz dorada, un amaru serpiente turquesa flotando bajo junto al río, barras de vida, proyectiles con estela y aviso de huaca neutral en disputa. El amaru es serpiente andina, no dragón. Al terminar, captura, comparación y rendimiento.

---

## Sesión V5: interfaz móvil

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-movil.jpg`. Implementa la interfaz táctil horizontal según la especificación: minimapa arriba a la izquierda, recursos arriba, ayni arriba a la derecha, grupos de control a la izquierda, botones grandes de acción a la derecha, caja de selección y menú radial de construcción con los nombres correctos Wasi, Colca, Andén, Huaca, Cuartel y Atalaya. Al terminar, captura a 1920 por 1080 y comparación contra la referencia, revisando que ningún botón sea menor a 64 px.

---

## Sesión V6: pantalla principal

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-menu-principal.jpg`. Implementa la pantalla principal reutilizando la escena del Valle Andino como fondo vivo con cámara lenta, título PACHAMAMA con cruz escalonada y sol, subtítulo "La tierra observa" y panel de botones Escaramuza contra la IA, Crear sala, Unirse con código, Opciones y Créditos, con estados normal, seleccionado y presionado. Los botones navegan a pantallas placeholder sin lógica de red todavía. Al terminar, captura a 1920 por 1080 y comparación contra la referencia.

---

## Sesión V7: elección de dios menor

---

Lee `docs/DIRECCION_ARTE.md` y mira `docs/referencias/referencia-eleccion-dios-menor.jpg`. Implementa el overlay de avance a la Edad Clásica con fondo de partida desenfocado, título, barra de costo y tarjetas de Apu y Chaska con arte placeholder, poder, pasiva y botón de elección, más botón Cancelar. Los textos y números se leen de los datos de balance. Elegir emite el comando de avance con el dios elegido según el protocolo, sin tocar la simulación. Al terminar, captura a 1920 por 1080 y comparación contra la referencia.

---

## Cómo iterar cuando no se parece

No digas solo "no me gusta". Pide diferencias concretas contra la referencia, una por una:

- "La cámara está muy alta: baja la inclinación a 50 grados y acerca el zoom a la vista normal del documento."
- "El verde está plano: agrega variación de color al terreno y caminos de tierra como en la referencia."
- "Los edificios se ven chicos contra las unidades: aplica la tabla de escala visual."
- "La luz está fría: sol más cálido, sombras azul verdosas, saturación 1.15."
- "El HUD tapa mucho: barra superior de 56 px y panel inferior de 180 px, como dice la especificación."

Cada corrección termina con captura nueva de la misma cámara. Si una sesión no entrega captura, no está terminada.

## Qué no pedirle a Claude

No le pidas que modele personajes detallados desde cero ni que copie la referencia pixel a pixel: no puede. Su trabajo es escena, luz, materiales, shaders, interfaz, placeholders con la silueta correcta e integración de modelos glTF. Los modelos finales salen de Blender o de assets con licencia compatible, y reemplazan a los placeholders sin tocar la simulación. El detalle está en la sección de producción de assets de `docs/DIRECCION_ARTE.md`.
