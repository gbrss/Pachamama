# PACHAMAMA: instrucciones para el agente

RTS 3D open source estilo Age of Mythology. Godot 4.8, GDScript, Android, Windows y Linux, multijugador lockstep con relay. Panteón MVP: andino. Mecánica propia: el ayni.

## Antes de trabajar

Lee `docs/GDD.md`, `docs/ARQUITECTURA.md` y `docs/BACKLOG_MVP.md`. Para tareas de simulación lee además `docs/ESPECIFICACION_SIM.md` completa: sus vectores de prueba son el criterio de aceptación. Para tareas de mapa, `docs/MAPA_VALLE_ANDINO.md`. Para tareas de render, modelos, materiales, luz o interfaz, `docs/DIRECCION_ARTE.md` completo y las imágenes de `docs/referencias/`. Para balance, `docs/BALANCE_MVP.md` e `docs/INFORME_BALANCE.md`. Las decisiones ya tomadas están en `docs/DECISIONES.md`: no las reviertas sin que el usuario lo pida.

Trabaja una tarea del backlog por sesión. Si una tarea es muy grande, divídela en pasos y completa el primero. No avances al siguiente hito sin cerrar el anterior.

## Reglas de oro de la simulación

La simulación vive en `game/sim/` y debe dar el mismo resultado en ARM y en x86, en Android, Windows y Linux.

1. Nada de punto flotante en `game/sim/`: ni `float`, ni `Vector2`, ni `Vector3`, ni trigonometría, ni `sqrt` flotante. Posiciones en centímetros enteros, recursos en milésimas enteras, porcentajes enteros, tiempos en ticks.
2. Nada de nodos de Godot, física, navegación del motor, señales ni `Time` en `game/sim/`. La simulación es código puro que recibe comandos y avanza ticks.
3. Todo el azar sale del RNG propio xorshift64 especificado en `docs/ESPECIFICACION_SIM.md`, con semilla de la partida. Prohibido `randf`, `randi` y `RandomNumberGenerator` en la simulación.
4. Todo recorrido de entidades va en orden de id ascendente. Nada de iterar diccionarios para decidir comportamiento. Todo ordenamiento desempata por id.
5. La interfaz y el render solo emiten comandos y leen estado. Nunca escriben en la simulación.
6. Los números de balance viven en los JSON de datos, nunca hardcodeados en la simulación. En los JSON solo hay números enteros.
7. Si agregas un campo que afecta el futuro de la partida, entra al hash de estado en el mismo commit.

## Reglas visuales

El aspecto objetivo es el de las referencias de `docs/referencias/`, especificado en `docs/DIRECCION_ARTE.md`: diorama andino pictórico, cámara a 50 grados con norte fijo, paleta y escala del documento.

1. Ninguna tarea de render o interfaz se cierra sin captura de la escena de comparación a 1920 por 1080, comparada contra la referencia correspondiente, con FPS y draw calls reportados.
2. Los placeholders procedurales respetan silueta, escala visual y color de equipo del documento. Un cubo gris no es un placeholder válido.
3. Nombres de interfaz correctos en español: Huaca, Andén, Colca, Wasi, Cuartel, Atalaya. Con tildes y ñ.
4. El amaru es una serpiente andina del agua, no un dragón. La huaca neutral va en la isla central con río diagonal, también en el minimapa.
5. Presupuesto: menos de 100 draw calls en vista normal y 30 fps en Android gama media con 200 unidades. Vegetación y props repetidos con MultiMesh.
6. Lo visual nunca cambia la simulación: si un tamaño visual exige cambiar una huella de edificio, se propone y se registra en `docs/DECISIONES.md` antes de tocar datos.

## Flujo de trabajo

- Antes de codificar, resume en pocas líneas qué vas a hacer y qué criterio de aceptación vas a cumplir.
- Escribe o actualiza los tests en `game/tests/` junto con el cambio, no después.
- Corre los tests headless antes de dar la tarea por terminada y reporta el resultado tal cual, incluyendo fallos.
- Commits pequeños con mensaje en español que diga qué cambia y por qué.
- Si un número de balance no está en los datos ni en los docs, no lo inventes en silencio: agrégalo a los datos, anótalo en `docs/BALANCE_MVP.md` y avísalo en tu resumen.
- Si una decisión de diseño no está en `docs/DECISIONES.md` ni en el GDD, propón la opción más simple compatible con los pilares y déjala registrada.

## Estructura

```text
docs/     diseño, arquitectura, balance, backlog, especificación, mapa, decisiones
data/     JSON de balance, se mueve a game/data/ en la tarea 1 del M0
game/     proyecto Godot: sim/, render/, ui/, data/, assets/, tests/
server/   relay en Go
tools/    scripts de exportación y balance
assets/   branding e íconos del proyecto, fuera del juego
```

## Convenciones

- Código, comentarios y documentación en español. Nombres de variables y funciones en español o inglés, pero consistentes dentro de cada archivo.
- Términos quechuas y aymaras con la ortografía del glosario del GDD: ayni, ayllu, wasi, colca, huaca, paqo, chasqui, apu, chaska, amaru, champi, huaraca, queuña. Con tilde donde el español la exige: andén, ícono.
- La Pachamama no es personaje jugable ni mascota. Nada de sacrificios humanos como mecánica. Patrones textiles originales, sin copiar diseños ceremoniales.

## Qué no hacer

- No agregar dependencias ni addons sin justificarlo en el resumen de la sesión.
- No implementar fuera de alcance del hito actual: otros panteones, campaña, ranked, murallas, reliquias, editor de mapas.
- No cambiar el tick rate, el input delay ni el formato de replay sin actualizar `docs/ESPECIFICACION_SIM.md`, `docs/PROTOCOLO_RED.md` y los vectores de prueba en el mismo commit.
