"""Umbrales de lluvia para la alerta (CHIRPS diario, 1991-2025, vía Earth Engine).

Divide cada zona en celdas de 0.1° (~11 km) que contienen sitios. Para cada celda calcula, con 35 años
de lluvia diaria, qué lluvia acumulada en 3 días es "fuera de lo normal" (percentiles 95 y 99) y la de 1 día (p99).
También guarda el evento de 3 días más fuerte del registro en la zona, para mostrar un ejemplo en la web.

Uso (desde prototipo/):  python R/09_lluvia_umbrales.py <proyecto-earth-engine> [zona ...]
Escribe datos/<zona>/lluvia.json; 06_exportar_web.R lo copia a la web.
"""
import ee, json, sys, math
import numpy as np
PROY = sys.argv[1]
ee.Initialize(project=PROY)
CEL = 0.1
A0, A1 = 1991, 2025
chirps = ee.ImageCollection("UCSB-CHG/CHIRPS/DAILY").select("precipitation")

def centro(geom):
    pts = []
    def rec(c):
        if isinstance(c[0], (int, float)): pts.append(c)
        else:
            for x in c: rec(x)
    rec(geom["coordinates"])
    a = np.array(pts); return a[:, 0].mean(), a[:, 1].mean()

for z in (sys.argv[2:] or ["apolobamba", "guanay", "kaka", "ananea"]):
    gj = json.load(open(f"datos/{z}/sitios.geojson"))
    sit_cel, celdas = {}, {}
    for f in gj["features"]:
        lon, lat = centro(f["geometry"])
        i, j = math.floor(lat / CEL), math.floor(lon / CEL)
        cid = f"{i}_{j}"
        sit_cel[f["properties"]["id"]] = cid
        celdas.setdefault(cid, {"id": cid, "lat": round((i + 0.5) * CEL, 3), "lon": round((j + 0.5) * CEL, 3), "n_sitios": 0})
        celdas[cid]["n_sitios"] += 1
    ids = list(celdas)
    fc = ee.FeatureCollection([ee.Feature(ee.Geometry.Point([celdas[c]["lon"], celdas[c]["lat"]]), {"cid": c}) for c in ids])
    # serie diaria por celda: promedio de CHIRPS en la celda de 0.1°
    serie = {c: {} for c in ids}
    for a in range(A0, A1 + 1, 3):
        col = chirps.filterDate(f"{a}-01-01", f"{min(a + 3, A1 + 1)}-01-01")
        def por_dia(img):
            r = img.reduceRegions(fc.map(lambda f: f.buffer(CEL * 111000 / 2).bounds()), ee.Reducer.mean(), 5566)
            return r.map(lambda f: f.set("d", img.date().format("YYYY-MM-dd")))
        res = col.map(por_dia).flatten().reduceColumns(ee.Reducer.toList(3), ["cid", "d", "mean"]).get("list").getInfo()
        for c, d, v in res: serie[c][d] = v if v is not None else 0.0
        print(z, a, len(res), flush=True)
    dias = sorted(serie[ids[0]])
    M = np.array([[serie[c].get(d, 0.0) for d in dias] for c in ids])  # celdas x días
    S3 = M[:, :-2] + M[:, 1:-1] + M[:, 2:]                           # lluvia acumulada en 3 días
    for k, c in enumerate(ids):
        celdas[c].update(p95_72h=round(float(np.percentile(S3[k], 95)), 1), p99_72h=round(float(np.percentile(S3[k], 99)), 1),
                         p99_24h=round(float(np.percentile(M[k], 99)), 1), media_anual=round(float(M[k].sum() / (A1 - A0 + 1))))
    # ejemplo: el evento de 3 días más fuerte (promedio de la zona) del registro
    t = int(np.argmax(S3.mean(axis=0)))
    ini, fin = max(t - 4, 0), min(t + 6, len(dias))
    ejemplo = {"fecha": dias[t + 2], "dias": dias[ini:fin], "lluvia": {c: [round(float(x), 1) for x in M[k, ini:fin]] for k, c in enumerate(ids)}}
    out = {"fuente": f"CHIRPS diario {A0}-{A1} (UCSB-CHG), celdas de {CEL}°", "celdas": [celdas[c] for c in ids],
           "sitio_celda": sit_cel, "ejemplo": ejemplo}
    json.dump(out, open(f"datos/{z}/lluvia.json", "w"), ensure_ascii=False)
    print(z, "celdas", len(ids), "ejemplo", ejemplo["fecha"], [ (celdas[c]["p95_72h"], celdas[c]["p99_72h"]) for c in ids[:4]], flush=True)
print("OK")
