# Registro de decisiones

Decisiones de diseño y arquitectura con su motivo, para no rediscutirlas sin datos nuevos. Si una decisión se revierte, se agrega una entrada nueva que la reemplaza, no se borra la antigua.

## 2026-12-29

- **D01. Sin militares en la Edad Arcaica.** Cuartel y unidades militares se desbloquean en la Edad Clásica y avanzar exige la Huaca. Motivo: con Cuartel arcaico el primer ataque llega cerca del minuto 2 y rompe el ritmo y el pilar de decisiones sobre APM. Ver `docs/INFORME_BALANCE.md`.
- **D02. Ofrenda más barata y favor con tope.** Ciclo de 10 de comida por aldeano, favor 2/2/1/1, máximo 4 ofrendantes por huaca, favor acumulado máximo 100. Motivo: con los números anteriores el favor se acumulaba sin límite y dejaba de ser una decisión.
- **D03. Ayni con subida máxima cada 10 segundos por jugador.** Motivo: evitar que varias huacas o varios aldeanos disparen Tierra generosa en un minuto.
- **D04. Andén a 0.65 de comida por segundo.** Motivo: a 0.8 sin viaje rendía más que las papas silvestres con depósito, siendo además infinito y seguro.
- **D05. El amaru no vuela en la simulación.** Flota visualmente, ocupa celda, cruza por puentes e isla y recibe cuerpo a cuerpo. Motivo: el vuelo exige sistemas nuevos de bloqueo, objetivos y pathfinding para una sola unidad del MVP.
- **D06. Especificación exacta de determinismo con vectores.** RNG xorshift64 13/7/17 con derecha lógica, FNV-1a con enteros little-endian, movimiento con acumulador de resto, recursos en milésimas. Motivo: que la tarea 2 del M0 se verifique contra números conocidos y no contra la interpretación del agente. Ver `docs/ESPECIFICACION_SIM.md`.
- **D07. Datos y tests dentro del proyecto Godot.** Los JSON se mueven a `game/data/` y los tests viven en `game/tests/`. Motivo: rutas `res://` y ejecución headless sin copias duplicadas.
- **D08. Mapa con simetría rotacional y tres rutas.** Río diagonal, isla central con huaca neutral y dos puentes. Motivo: simetría justa con un centro peleado y flancos raideables. Ver `docs/MAPA_VALLE_ANDINO.md`.
- **D09. Licencias separadas.** Código GPL-3.0, arte y documentos CC BY-SA 4.0. El archivo `LICENSE` se agrega desde la plantilla de GitHub; el alcance del arte está en `ASSETS_LICENSE.md`.
- **D10. La elección de dios menor viaja en el comando de avance.** No existe comando separado de elección. Motivo: la elección se hace al iniciar el avance y cancelar el avance la deshace.
- **D11. Dirección visual: diorama andino pictórico.** Las tres imágenes de `docs/referencias/` son el aspecto objetivo, especificado en `docs/DIRECCION_ARTE.md` con cámara, paleta, luz, escala, interfaz y presupuesto de rendimiento. Motivo: que el agente construya contra una referencia medible con capturas, no contra gustos sueltos. El detalle literal de las referencias se simplifica para Android gama media.
- **D12. Escala visual manda sobre huellas.** Edificios del tamaño de las referencias, con huellas propuestas en `docs/DIRECCION_ARTE.md` más grandes que las actuales de los datos. Motivo: con huellas de 2 a 4 celdas los edificios se verían como chozas contra las unidades. Las huellas de datos se actualizan antes de cerrar el pathfinding del M1.
