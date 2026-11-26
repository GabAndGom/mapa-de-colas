# Prototipo: Mapa de Colas (guía técnica)

Inventario y priorización de colas mineras con posible mercurio (subdesafío 4.2).
**El satélite no ve mercurio:** detecta suelo removido, colas y pozas turbias, y la calculadora dice **dónde muestrear primero** y **cuánto oro y mercurio guarda una cola**.

## Zonas piloto
| Zona | Paisaje | Por qué |
|---|---|---|
| `apolobamba` · Suches, Pelechuco, Hilo Hilo, Sunchully | Puna altoandina (4.000–5.000 m) | Datos de mercurio medidos (Acosta 2011, Villegas 2012). Fuera de la cobertura de Amazon Mining Watch |
| `guanay` · Guanay, Tipuani, Mapiri, Teoponte | Yungas con bosque (400–2.500 m) | Principal zona de cooperativas auríferas de La Paz. Validación con Amazon Mining Watch |
| `kaka` · Teoponte, Mayaya, río Kaka | Pie de monte amazónico (300–800 m) | Minería que llega al río Beni; comunidades con mercurio medido río abajo |
| `ananea` · Ananea, La Rinconada (Puno, Perú) | Puna con glaciares (4.300–5.200 m) | Piloto en Perú: cuenca del Ramis, que desemboca en el lago Titicaca como el río Coata |

Las zonas se definen en `R/00_config.R` (agregar una zona = agregar su caja y correr los scripts).

## App pública (versión web)
🌐 **https://mapa-colas.cazadores-de-azogue.workers.dev**

Es una página estática (HTML + JavaScript + Leaflet) en Cloudflare: abre en 1–2 s, nunca se duerme y funciona en el celular.
R hace todo el análisis y exporta los resultados a `web/datos/`; la calculadora web usa los mismos parámetros que `R/calculadora.R` (vienen en `web/datos/config.json`).

Para actualizarla después de cambiar el análisis (desde `prototipo/`):
```bash
ZONA=guanay Rscript R/04_sitios.R && ZONA=guanay Rscript R/07_validar_amw.R && Rscript R/06_exportar_web.R
```
y desde la raíz del repo:
```bash
npx wrangler deploy --assets prototipo/web --name mapa-colas --compatibility-date 2026-11-01
```

Accesibilidad: colores aptos para daltonismo (rojo, naranja y azul, distinguibles también por claridad), prioridad indicada además con texto, símbolo y tipo de borde, todo usable con teclado (lista «Muestrear primero» y Ranking), etiquetas en todos los campos, `lang="es"`, paneles plegables en celular.

Paquetes de R para los scripts: `sf terra rstac osmdata dplyr png jsonlite`. Python (MapBiomas y lluvia): `earthengine-api numpy`.

## Cómo regenerar los datos (desde `prototipo/`)
Cada script usa la zona de la variable `ZONA` (por defecto `apolobamba`), por ejemplo `ZONA=guanay Rscript R/01_satelite.R`.

| Script | Qué hace | Tiempo |
|---|---|---|
| `R/01_satelite.R` | Mosaico Sentinel-2 sin nubes: une tiles y rellena nubes con fechas anteriores (2026 y 2019) | 15–40 min |
| `R/02_capas.R` | Ríos, lagunas, comunidades y minas (OpenStreetMap) + relieve (Copernicus DEM 30 m) | ~2 min |
| `R/03_colas.R` | Detecta manchas de suelo removido que cambiaron desde 2019 o tienen pozas turbias | ~8 min |
| `R/04_sitios.R` | Filtra laderas (>15°), junta manchas en sitios, calcula indicadores y prioridad | <1 min |
| `R/05_datos_app.R` | Copia datos livianos e imágenes a `app/` | <1 min |
| `R/06_exportar_web.R` | Exporta todas las zonas, parámetros e imágenes (WebP) a `web/` | ~1 min |
| `R/07_validar_amw.R` | Compara los sitios con Amazon Mining Watch (2018–2025) | <1 min |
| `R/calculadora.R` | Fórmulas de prioridad y valor (las usa la app) | |

Los `.tif` pesan cientos de MB y no se suben al repo: se regeneran con los scripts.

## Resultado actual (imagen del 17 oct 2026, comparada con 29 sep 2019)
- 282 sitios con suelo removido (1.878 ha); 33 de prioridad alta.
- Validación: 8 de 11 minas mapeadas en OpenStreetMap quedan dentro de un sitio detectado.

## Pendiente
- [ ] Pesos y límites de la calculadora (Sol): hoy son provisionales.
- [ ] Coordenadas exactas de los sitios de los papers (Josué): `datos/sitios_literatura.csv`.
- [ ] Las pozas turbias junto a glaciares (agua con "harina glaciar") pueden ser naturales: falta filtrarlas.
- [x] Publicar: versión web en Cloudflare.
