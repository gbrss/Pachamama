#!/usr/bin/env python3
"""Recalcula duelos y economía desde los JSON de datos.

Uso: python3 tools/balance_check.py
Lee data/ en la raíz o game/data/ si ya se hizo la tarea 1 del M0.
Sin dependencias fuera de la biblioteca estándar.
"""
import json
import math
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
for carpeta in (RAIZ / "game" / "data", RAIZ / "data"):
    if (carpeta / "unidades_mvp.json").exists():
        DATOS = carpeta
        break
else:
    sys.exit("No se encontraron los JSON de datos en game/data/ ni en data/")

unidades = {u["id"]: u for u in json.loads((DATOS / "unidades_mvp.json").read_text(encoding="utf-8"))["unidades"]}
economia = json.loads((DATOS / "economia_mvp.json").read_text(encoding="utf-8"))


def dano(atacante, defensor):
    bonus = atacante.get("bonus_pct", {}).get(
        defensor["id"], atacante.get("bonus_pct", {}).get(defensor["clase"], 100))
    return max(1, atacante["dano"] * bonus * (100 - defensor["armadura_pct"]) // 10000)


def duelo(a_id, d_id):
    a, d = unidades[a_id], unidades[d_id]
    golpes = math.ceil(d["vida"] / dano(a, d))
    return golpes, (golpes - 1) * a["cooldown_ticks"] / 15


print("DUELOS 1v1 (sin contar alcance ni velocidad)")
for a_id, d_id in [("lancero", "boleador"), ("boleador", "lancero"), ("boleador", "hondero"),
                   ("hondero", "boleador"), ("hondero", "lancero"), ("lancero", "hondero"),
                   ("hondero", "champi"), ("champi", "lancero"), ("paqo", "amaru"),
                   ("amaru", "paqo"), ("amaru", "lancero"), ("lancero", "amaru")]:
    golpes, segundos = duelo(a_id, d_id)
    print(f"  {unidades[a_id]['nombre']:10s} mata a {unidades[d_id]['nombre']:10s} "
          f"en {golpes:2d} golpes, {segundos:5.1f} s")

print()
print("OFRENDA por cantidad de aldeanos en una Huaca")
ofrenda = economia["ofrenda"]
for n in range(1, ofrenda["ofrendantes_max_por_huaca"] + 1):
    favor_ciclo = sum(ofrenda["favor_por_aldeano"][:n])
    comida_min = n * ofrenda["costo_comida_por_aldeano"] * 6
    print(f"  {n} aldeano(s): {favor_ciclo * 6:2d} favor/min, cuesta {comida_min} comida/min")

print()
print("AYNI con ofrenda continua")
por_ciclo = ofrenda["ayni_por_ciclo"]
for nivel in ("atenta", "generosa"):
    meta = next(n["desde"] for n in economia["ayni"]["niveles"] if n["id"] == nivel)
    ciclos = math.ceil(meta / por_ciclo)
    print(f"  Tierra {nivel} ({meta}): {ciclos} ciclos, {ciclos * ofrenda['ciclo_ticks'] // 15} s ofrendando")

print()
print("VELOCIDAD: cm/s y paso promedio por tick a 15 tps")
for u in unidades.values():
    print(f"  {u['nombre']:10s} {u['velocidad_cm_s']:4d} cm/s, {u['velocidad_cm_s'] / 15:.2f} cm/tick")
