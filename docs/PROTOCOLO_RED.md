# Protocolo de red: lockstep con relay

## Modelo

Cada cliente simula la partida completa. Por la red solo viajan comandos. Un servidor relay ordena los comandos por tick y los reenvía a todos: no simula, no valida gameplay, solo garantiza que todos reciban lo mismo en el mismo orden.

Fases: primero red local con ENet para desarrollar, después relay en línea con código de sala. El formato de comandos es el mismo en ambas.

## Comando

```json
{
  "tick": 1042,
  "player": 1,
  "seq": 37,
  "type": "MOVE",
  "units": [12, 15, 19],
  "x": 9600,
  "y": 8400
}
```

Las coordenadas van en centímetros enteros. Las unidades van ordenadas por id ascendente y sin duplicados. La validación y el orden de aplicación están en `docs/ESPECIFICACION_SIM.md`: un comando inválido se ignora completo, igual en todos los clientes.

Tipos del MVP, con código numérico estable para el replay:

| Código | Tipo | Campos además de tick, player y seq |
| --- | --- | --- |
| 1 | MOVE | units, x, y |
| 2 | ATTACK_MOVE | units, x, y |
| 3 | ATTACK_TARGET | units, target |
| 4 | GATHER | units, target (nodo o andén) |
| 5 | BUILD | units, building (código de tipo), x, y |
| 6 | TRAIN | building (id de entidad), unit (código de tipo) |
| 7 | RESEARCH_AGE | god (1 Apu, 2 Chaska) |
| 8 | CAST_POWER | power (código de game/data/poderes_mvp.json: 201 Luz del Amanecer, 202 Temblor del Apu, 203 Camino de Estrellas), x, y si el poder es de punto (202) |
| 9 | SET_RALLY | building, x, y |
| 10 | STOP | units |
| 11 | SURRENDER | sin campos |
| 12 | CANCEL_QUEUE | building, index de la cola |
| 13 | CANCEL_AGE | sin campos |
| 14 | REPAIR | units, target |
| 15 | OFFER | units, target (huaca propia) |

`CHOOSE_MINOR_GOD` no existe como comando separado: la elección viaja en `RESEARCH_AGE`, porque se hace al iniciar el avance.

## Flujo de un tick

1. Cada cliente emite sus comandos para el tick T+3.
2. El relay espera los paquetes de todos los jugadores para ese tick, aunque vengan vacíos.
3. El relay reenvía el paquete completo del tick a todos.
4. Cada cliente aplica los comandos ordenados por jugador y secuencia, y avanza la simulación.
5. Cada 15 ticks, cada cliente envía su hash de estado. Si difiere, la partida se marca desincronizada y se guarda el replay para depurar.

## Lobby y versiones

Al crear la sala se acuerdan semilla, mapa, panteones y dioses mayores. Cada cliente envía versión del juego, versión de simulación y hash de datos: si alguno difiere, no se puede partir. Código de sala de 6 caracteres para invitar sin cuentas en el MVP.

## Desconexión

Si un jugador se cae, la partida se pausa hasta 60 segundos esperando reconexión con el replay parcial para resincronizar simulando desde el inicio. Pasado ese tiempo, el jugador pierde. Sin reemplazo por IA en el MVP.

## Trampas

El lockstep expone el estado completo a cada cliente: revelar el mapa es posible. Se acepta en el MVP open source. La ruta futura para ranked es simular también en el servidor y comparar hashes, reutilizando la misma simulación headless.
