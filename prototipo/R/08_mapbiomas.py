"""MapBiomas: fracción de cada sitio marcada como Minería (clase 30) cada año.

  Bolivia: MapBiomas Bolivia colección 4 (1985-2025)
  Perú:    MapBiomas Perú colección 3 (1985-2024)

Uso (desde prototipo/):  python R/08_mapbiomas.py <proyecto-earth-engine> datos datos [zona ...]
  Sin zonas: procesa todas las de BBOX. Con zonas: solo esas, y actualiza su entrada del resumen.
Requiere: pip install earthengine-api  y  una cuenta de Earth Engine no comercial (ee.Authenticate()).
Escribe datos/<zona>/mapbiomas.csv y datos/mapbiomas_resumen.json; 04_sitios.R y 06_exportar_web.R los leen.
"""
import ee, json, sys, csv, os
PROY = sys.argv[1]; WEB = sys.argv[2]; OUT = sys.argv[3]; PEDIDAS = sys.argv[4:]
ee.Initialize(project=PROY)

BBOX = {"apolobamba": [-69.36, -15.05, -68.92, -14.68], "guanay": [-68.25, -15.62, -67.80, -15.28],
        "kaka": [-67.80, -15.55, -67.45, -15.20], "ananea": [-69.70, -14.85, -69.37, -14.50]}
PAIS = {"ananea": "peru"}


def fuente(pais):
    """Devuelve (años, {año: imagen de clases}, nombre del asset)."""
    if pais == "peru":
        a = "projects/mapbiomas-public/assets/peru/collection3/mapbiomas_peru_collection3_integration_v1"
        img = ee.Image(a)
        anios = sorted(int(b.split("_")[-1]) for b in img.bandNames().getInfo() if b.startswith("classification_"))
        return anios, {y: img.select(f"classification_{y}") for y in anios}, a
    col = ee.ImageCollection("projects/mapbiomas-public/assets/bolivia/lulc/v1").filter(ee.Filter.eq("collection_id", 4))
    anios = sorted(col.aggregate_array("year").getInfo())
    return anios, {y: col.filter(ee.Filter.eq("year", y)).first().select(0) for y in anios}, \
        "projects/mapbiomas-public/assets/bolivia/lulc/v1 (collection_id 4)"


f_res = f"{OUT}/mapbiomas_resumen.json"
res = json.load(open(f_res)) if os.path.exists(f_res) else {"zonas": {}}
cache = {}
for z in (PEDIDAS or list(BBOX)):
    pais = PAIS.get(z, "bolivia")
    if pais not in cache: cache[pais] = fuente(pais)
    anios, cls, asset = cache[pais]
    print(z, pais, "años:", anios[0], "-", anios[-1], flush=True)
    mina = ee.Image.cat([cls[a].eq(30).rename(f"m{a}") for a in anios])
    ultimo = cls[anios[-1]].rename("clase_ult")
    gj = json.load(open(f"{WEB}/{z}/sitios.geojson"))
    fc = ee.FeatureCollection([ee.Feature(ee.Geometry(f["geometry"]), {"id": f["properties"]["id"]}) for f in gj["features"]])
    st = mina.reduceRegions(fc, ee.Reducer.mean(), 30).getInfo()
    md = ultimo.reduceRegions(fc, ee.Reducer.mode(), 30).getInfo()
    moda = {f["properties"]["id"]: f["properties"].get("mode") for f in md["features"]}
    with open(f"{OUT}/{z}/mapbiomas.csv", "w", newline="") as fh:
        w = csv.writer(fh); w.writerow(["id", "clase_ult"] + [f"m{a}" for a in anios])
        for f in st["features"]:
            p = f["properties"]; w.writerow([p["id"], moda.get(p["id"])] + [round(p.get(f"m{a}") or 0, 3) for a in anios])
    # validación: área minera MapBiomas en la zona y cuánto cae dentro de nuestros sitios (+60 m)
    reg = ee.Geometry.Rectangle(BBOX[z])
    m_ult = mina.select(f"m{anios[-1]}")
    area = lambda im, g: im.multiply(ee.Image.pixelArea()).reduceRegion(ee.Reducer.sum(), g, 30, maxPixels=1e10).getInfo()
    tot = list(area(m_ult, reg).values())[0]
    den = list(area(m_ult.clip(fc.geometry().buffer(60, 10)), reg).values())[0]
    res["zonas"][z] = {"n_sitios": len(gj["features"]), "mb_mineria_ha": round(tot / 1e4, 1),
                       "mb_en_sitios_ha": round(den / 1e4, 1), "asset": asset, "anios": [anios[0], anios[-1]]}
    print(z, res["zonas"][z], flush=True)
json.dump(res, open(f_res, "w"), indent=1, ensure_ascii=False)
print("OK")
