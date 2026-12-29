# Especificación de la simulación determinista

Este documento es la fuente de verdad para el hito M0. Si una implementación no calza con los vectores de prueba de aquí, la implementación está mal, aunque "se vea bien". Versión de simulación: **1**.

## Unidades y convenciones

- Tick fijo: **15 por segundo**. El tick 0 es el estado inicial; el primer tick que se simula es el 1.
- Posiciones: centímetros enteros. Origen en la esquina suroeste del mapa, `x` hacia el este, `y` hacia el norte. El render mapea `y` al eje `z` de Godot.
- Recursos del jugador: **milésimas enteras** internamente. 250 de comida son `250000`. La interfaz muestra el piso de dividir por 1000. Los costos de los JSON están en unidades y se multiplican por 1000 al cargar.
- Favor y ayni: enteros. Favor máximo 100, ayni entre 0 y 100.
- Porcentajes: enteros. Un bonus de `200` significa daño total x2, no +200 por ciento.
- Tiempos: siempre en ticks en la simulación y en los datos. Nada de segundos con decimales.
- En los JSON de datos **solo puede haber números enteros**. Si un número necesita decimales, se expresa en milésimas o en ticks.
- División entera: siempre truncada hacia cero, también con negativos. En GDScript se implementa un helper `div_trunc(a, b)` y se usa en vez del operador, para que el comportamiento quede explícito y testeado.
- Redondeo de porcentajes: piso. Ejemplo: daño con bonus y armadura es `max(1, piso(dano * bonus_pct * (100 - armadura_pct) / 10000))`.
- Distancias: se comparan al cuadrado. Cuando se necesita la distancia, se usa raíz cuadrada entera (piso), implementada con Newton entero. Prohibido `sqrt` de punto flotante en `game/sim/`.

## Movimiento sin flotantes

La velocidad está en centímetros por segundo y no siempre divide por 15. Cada entidad guarda un `resto_movimiento` entero:

1. `resto += velocidad_cm_s`
2. `paso = resto / 15` (división entera, resto siempre positivo)
3. `resto = resto % 15`
4. Si `paso` es mayor o igual que la distancia al punto destino, la entidad llega y el resto se conserva.
5. Si no, avanza `x += div_trunc(dx * paso, distancia)` e `y += div_trunc(dy * paso, distancia)`.

Así un aldeano a 380 cm/s alterna pasos de 25 y 26 cm y promedia exactamente 380 cm/s, igual en ARM y en x86.

Los modificadores de velocidad (ralentización, Camino de Estrellas, pasiva de Chaska) se aplican a la velocidad antes del acumulador, con piso y mínimo 1: `velocidad_efectiva = max(1, piso(velocidad * pct_total / 100))`, donde `pct_total` combina los modificadores activos multiplicando y dividiendo por 100 en orden fijo: primero pasiva, después poder, después ralentización. Si hay varias ralentizaciones, solo cuenta la más fuerte; no se acumulan, se refresca la duración.

## RNG: xorshift64 exacto

Estado: un entero de 64 bits con signo en GDScript, interpretado como patrón de bits. Algoritmo, en este orden:

```text
x ^= x << 13
x ^= x >> 7    (desplazamiento lógico, ver abajo)
x ^= x << 17
estado = x
retornar x
```

Detalles que no se pueden improvisar:

- El desplazamiento a la derecha es **lógico** (rellena con ceros), no aritmético. En GDScript: `(x >> 7) & ((1 << 57) - 1)`.
- El desplazamiento a la izquierda desborda y envuelve módulo 2^64, que es el comportamiento del `int` de GDScript.
- Semilla 0 está prohibida: se reemplaza por la constante `0x9E3779B97F4A7C15`, que como entero con signo es `-7046029254386353131`.
- `next_range(n)` con `n > 0`: toma los 32 bits altos del siguiente valor, `(valor >> 32) & 0xFFFFFFFF`, y retorna eso módulo `n`. Nunca se usa el valor completo con signo en un módulo.
- El RNG solo se consume dentro de la simulación, en orden de id de entidad. El render y la interfaz jamás lo tocan.

### Vectores de prueba del RNG

Semilla 1, primeros 10 valores retornados como patrón de bits hexadecimal y como entero con signo:

| # | Hex | Entero con signo | next_range(100) |
| --- | --- | --- | --- |
| 1 | 0000000040822041 | 1082269761 | 0 |
| 2 | 100041060C011441 | 1152992998833853505 | 2 |
| 3 | 9B1E842F6E862629 | -7269227409276787159 | 99 |
| 4 | F554F503555D8025 | -768720241707614171 | 67 |
| 5 | 860C1FB090599265 | -8787613929710185883 | 88 |
| 6 | F6B05302E5531801 | -670945072575735807 | 22 |
| 7 | A2460108EBBD9E71 | -6753709453369041295 | 76 |
| 8 | C62C9FC114D9590D | -4166779903597258483 | 49 |
| 9 | 7D3E032E9A7908FF | 9024654201992055039 | 46 |
| 10 | 73A397E1324C252E | 8332670729032836398 | 89 |

Semilla 12345, primer valor: `00000C163A391E19` (13289605635609), y los primeros cinco `next_range(100)` son 94, 44, 46, 66, 40.

Ojo: `next_range` consume un valor completo del RNG por llamada. La columna de la tabla es lo que retorna `next_range(100)` si se llama diez veces seguidas desde la semilla, no un cálculo sobre los valores listados por separado. En este caso coincide porque cada llamada consume exactamente un valor.

## Hash de estado: FNV-1a de 64 bits exacto

- Base: `0xCBF29CE484222325`, como entero con signo `-3750763034362895579`.
- Primo: `1099511628211` (`0x100000001B3`).
- Por cada byte: `h ^= byte`, después `h *= primo` con envoltura módulo 2^64.
- Un entero se alimenta como **8 bytes little-endian** de su patrón de bits: byte `i` es `(valor >> (8 * i)) & 0xFF` para `i` de 0 a 7.

Vectores de prueba sobre bytes crudos:

| Entrada | Hash hex | Entero con signo |
| --- | --- | --- |
| vacío | CBF29CE484222325 | -3750763034362895579 |
| `a` | AF63DC4C8601EC8C | -5808556873153909620 |
| `foobar` | 85944171F73967E8 | -8821353812377114648 |
| `PACHAMAMA` | 559E512DB2936EFC | 6169457796255543036 |

Vector de prueba alimentando enteros: la secuencia `[900, 1082269761, 1, 9600, 8400, 110]`, cada uno como int64 little-endian, da hash `50FAF03D9C99232F` (5835240414622851887).

### Qué entra al hash y en qué orden

Cada 15 ticks, después del sistema de victoria, se alimenta en este orden exacto:

1. Versión de simulación, tick actual, estado del RNG, próximo id de entidad.
2. Por jugador, en orden de id: comida, madera y oro en milésimas, favor, ayni, edad, dios menor elegido (0 ninguno, 1 Apu, 2 Chaska), población usada, población máxima, cooldown y primer uso gratis de cada poder en orden de código, muertes del paqo.
3. Huaca neutral: dueño (-1, 0 o 1), progreso de captura con signo, temporizadores de favor y ayni.
4. Entidades vivas en orden de id ascendente. Por entidad, en este orden: id, código de tipo, dueño, x, y, vida, estado, objetivo id, x destino, y destino, cooldown, resto de movimiento, tipo de carga, carga en milésimas, progreso de construcción o entrenamiento, temporizador de efecto.
5. Proyectiles en orden de id: id, dueño, objetivo id, x, y, daño, área.
6. Nodos de recursos en orden de id: id, código de tipo, cantidad restante en milésimas.
7. Versión de obstáculos.

Si un campo nuevo afecta el futuro de la partida, entra al hash en el mismo commit que lo crea. Un hash que no cubre un campo es un desync que nadie detecta.

## Comandos canónicos

Un comando es válido solo si pasa la validación de la simulación; un comando inválido se ignora completo, igual en todos los clientes. Reglas:

- Las unidades de un comando van ordenadas por id ascendente y sin duplicados. Al aplicar, se descartan las que no existen, no son del jugador o están muertas.
- Coordenadas fuera del mapa se recortan al borde válido, no se rechaza el comando.
- `TRAIN` y `BUILD` verifican recursos, edad, población y requisitos al aplicarse en su tick, no al emitirse. Si no alcanza, se ignora sin cobrar.
- Orden de aplicación dentro del tick: por id de jugador ascendente, después por secuencia ascendente.
- Los tipos de comando y sus campos están en `docs/PROTOCOLO_RED.md`. Cada tipo tiene un código numérico estable para el replay.

## Replay

Encabezado: magia `PACHAMAMA_REPLAY`, versión de simulación, hash de datos, id de mapa, semilla, lista de jugadores con panteón y dios mayor. Después, por tick, la lista de comandos de cada jugador, incluyendo ticks vacíos. Nada más: ni posiciones ni hashes intermedios, porque se recalculan.

## Hash de datos

Para el lobby y el replay: se toman los archivos JSON de datos ordenados por ruta, y por cada uno se alimenta al FNV-1a la ruta en UTF-8, un byte 0, y el contenido canónico: claves ordenadas alfabéticamente, sin espacios, enteros sin decimales, texto en UTF-8. Si dos clientes difieren en un solo número, el hash difiere y la partida no parte.

## Prohibiciones concretas en game/sim/

Además de las reglas de `CLAUDE.md`: nada de iterar diccionarios para decidir, nada de `sort` sin criterio total (siempre desempatar por id), nada de leer la hora, nada de depender del orden en que Godot entrega nodos o señales. Toda lista que la simulación recorra va ordenada por id o por una clave total documentada.
