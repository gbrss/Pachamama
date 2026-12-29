# Primer mensaje para Claude Code

Copia y pega esto en tu primera sesión, con el repo ya creado y estos documentos dentro:

```text
Estamos construyendo PACHAMAMA, un RTS mitológico open source en Godot 4.8
con multijugador lockstep y crossplay Android, Windows y Linux.

Antes de tocar código, lee CLAUDE.md, docs/GDD.md, docs/ARQUITECTURA.md
y docs/BACKLOG_MVP.md, en ese orden. Las reglas de determinismo de
CLAUDE.md son no negociables.

Tu tarea de esta sesión es solo el hito M0 del backlog, tareas 1 a 3:
crear la estructura del proyecto, el RNG con semilla y el hash de estado
en game/sim/, y el bucle de ticks fijos con comandos y replay en memoria,
con sus tests.

Antes de codear, resume en 5 líneas qué vas a hacer y qué archivos vas a
crear. No implementes gameplay, render ni red todavía. Al terminar, corre
los tests y repórtame el resultado real.
```
