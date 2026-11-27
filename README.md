# Mapa de Colas · Cazadores de Azogue

**Qué pasivos mineros con mercurio revisar primero.** Inventario y priorización de colas mineras con posible mercurio en el norte de La Paz (Bolivia), con un piloto en Puno (Perú).

Subdesafío **ORO-4.2 · Colas con mercurio** · Gold4Good Hackathon · Oro Responsable Bolivia 2026.

🗺️ **Herramienta en línea:** https://mapa-colas.cazadores-de-azogue.workers.dev (abre en el celular, sin instalar nada)

---

## El problema
En el norte de La Paz hay cientos de minas de oro. Sus colas sueltan mercurio durante décadas: al aire y, con la lluvia, a los ríos y al pescado. El 74,5 % de 302 indígenas de comunidades del Beni ya supera el límite seguro de mercurio (CPILAP 2023). Pero no existe un inventario público de colas de oro, el último dato de mercurio en sedimentos del Beni es de 2004–2005 (Valdivieso et al. 2025) y medir un solo sitio cuesta unos 2.300 Bs. Nadie sabe cuáles revisar primero.

## Qué hace
| | Qué | Cómo |
|---|---|---|
| **1 · Encontrar** | Detecta colas y pozas de relave | Imágenes Sentinel-2 (10 m, gratis) de 2019 contra 2026, con reglas simples y públicas |
| **2 · Priorizar** | Puntaje de 0 a 100 por sitio | Mercurio medido (con umbrales con fuente), cercanía al río y a la gente, tamaño, historia minera, mercurio en personas o peces río abajo y pendiente |
| **3 · Fechar** | Pasivo, reexplotación o minería nueva | 41 años de MapBiomas (Bolivia 1985–2025, Perú 1985–2024) |
| **4 · Vigilar** | Alerta de lluvia y focos probables de mercurio | Lluvia de hoy y pronóstico (Open-Meteo) contra 35 años de lluvia local (CHIRPS). Focos: minería activa junto a pueblos o colas viejas grandes pegadas al río |
| **5 · Valorar** | Cuánto oro y cuánto mercurio guarda una cola | Calculadora: base para remediar con apoyo, **no para castigar** |

**El satélite no ve mercurio:** ve la huella de la minería de oro, que en Bolivia casi siempre usa mercurio. La herramienta dice **dónde medir primero**. Para medir, ver el [protocolo de muestreo](docs/protocolo_muestreo.md).

## Resultados
| Zona | Paisaje | Sitios | Prioridad alta | Focos probables |
|---|---|---|---|---|
| Apolobamba | Puna (4.000–5.000 m) | 280 | 19 | 7 |
| Guanay – Tipuani | Yungas (400–2.500 m) | 240 | 81 | 39 |
| Teoponte – río Kaka | Pie de monte amazónico | 172 | 83 | 62 |
| **Total Bolivia** | | **692 sitios · 4.083 ha** | **183** | **108** |

Además: 68 comunidades a menos de 3 km de un sitio de prioridad alta, 69 pasivos probables y 14 colas reexplotadas.

**Piloto en Perú (Ananea – La Rinconada, Puno):** 227 sitios y 2.636 ha, 6 de prioridad alta y 11 focos probables. Detecta las 9 minas mapeadas en OpenStreetMap y MapBiomas Perú confirma minería en 94 sitios (42 pasivos, 31 reexplotaciones y 21 nuevos). Está en la cuenca del río Ramis, que desemboca en el lago Titicaca, igual que el río Coata, donde en 2020 se encontró arsénico y mercurio en la orina de la población (Actualidad Ambiental).

## Validación
- **Amazon Mining Watch:** el 89 % (Guanay) y el 73 % (Kaka) de lo detectado coincide con su minería.
- **Estudios publicados:** las 17 muestras con mercurio publicado de Apolobamba tienen un sitio detectado a menos de 3 km.
- **MapBiomas:** el 79 % del área minera de MapBiomas en Apolobamba cae en nuestros sitios.
- **Tutores del hackatón:** cambiamos el usuario (de laboratorios a la gobernación), sumamos pasivos y reexplotación, y quitamos el agua como riesgo principal.

## Costo
Medir los 692 sitios costaría ~1,6 millones de Bs. Un piloto con los 10 primeros cuesta ~23.000 Bs. La herramienta cuesta casi cero: datos y alojamiento gratis. Una zona nueva toma una semana.

## Escalar
De 3 zonas piloto a todo el país (2027–2028) y al Perú: el lago Suches y el río Madre de Dios son compartidos, y el equipo es binacional.

---

## Estructura del repositorio
```
prototipo/
  R/          Análisis: 01 satélite · 02 capas · 03 colas · 04 sitios y puntaje · 06 exportar a la web
              07 validación con Amazon Mining Watch · 08 MapBiomas · 09 umbrales de lluvia
              calculadora.R: umbrales, pesos y niveles del puntaje
  web/        Herramienta web estática (HTML + JavaScript + Leaflet)
  datos/      Sitios detectados por zona, historia de MapBiomas, umbrales de lluvia y datos de mercurio publicados
investigacion/
  desafio-4-mercurio.md   Dossier del problema y fuentes
  riesgo_v2.md            Umbrales, pesos y niveles del puntaje, con sus fuentes
  base_mercurio/          Base de 125 registros de mercurio y oro de 5 estudios (Excel) y su resumen
docs/
  protocolo_muestreo.md   Cómo se mide un sitio de la lista
```
La guía técnica para correr el análisis está en [prototipo/README.md](prototipo/README.md).

## Datos y fuentes
Sentinel-2 (ESA Copernicus) · Copernicus DEM GLO-30 · OpenStreetMap (© colaboradores de OSM) · MapBiomas Bolivia y Perú (CC BY 4.0) · CHIRPS (UCSB-CHG) · Open-Meteo · Amazon Mining Watch (Earth Genome) · Acosta et al. 2011 y 2021 · Villegas et al. 2012 · Valdivieso, Bravo y Yapu 2025 · Mongabay Latam / CINCIA 2026 · Eckley et al. 2019 · guías de sedimento CCME.

## Equipo Cazadores de Azogue
| Integrante | Rol |
|---|---|
| Gabriel Andres Gomez Calla | Datos satelitales, análisis y web |
| Josue Ivan Poma Chavez | Datos de mercurio y antecedentes |
| Joseline Belen Llanco Rivas | Método de campo y costos |
| Miriam Soledad Rodriguez Arazola | Riesgo y valor |

## Licencia
Código bajo licencia [MIT](LICENSE). Los datos de terceros conservan sus licencias.
