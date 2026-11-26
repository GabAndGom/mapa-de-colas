# Desafío 4: Identificación de mercurio en sitios contaminados
### Dossier de investigación · Equipo Cazadores de Azogue
*Compilado el 8 de noviembre de 2026. Las cifras marcadas con ⚠️ deben confirmarse en la fuente original antes de usarlas en el pitch.*

---

## 0. Lo más importante en 30 segundos

> **En Bolivia casi no hay datos ambientales recientes de mercurio.**
> Una revisión de la UMSA (Valdivieso et al., 2025) recopiló todos los estudios de la cuenca del río Beni entre 1995 y 2024. Encontró que **el último dato de mercurio en sedimentos es de 2004-2005 y el último en agua es de 2006**. Además, ningún sitio tiene una serie de datos continua en el tiempo.
> Mientras tanto, el mercurio en el **cabello de la gente sigue alto** (4 µg/g en 2022-2023, el doble del valor de referencia de 2 µg/g).

**Traducción para el pitch:** sabemos que la gente está contaminada, pero no sabemos *dónde* está el mercurio en el ambiente ni *cuánto* hay. Sin ese mapa no se puede decidir dónde intervenir. Ese es el hueco que llena el desafío 4.

---

## 1. Contexto boliviano

| Dato | Valor | Fuente |
|---|---|---|
| Importación de mercurio | ~200 toneladas/año, uno de los mayores importadores de Sudamérica | IPEN 2025 |
| Cooperativistas mineros | >135.000 | IPEN 2025 |
| Exportación de oro (2021) | USD 2.500 millones, primer producto de exportación | Yale e360 |
| Zona minera principal | Departamento de La Paz: Tipuani, Mapiri, Guanay, Teoponte y el río Kaka, aguas arriba del Beni | Yale e360, Valdivieso 2025 |
| Convenio de Minamata | Bolivia lo ratificó en 2016; el Plan de Acción Nacional para la MAPE está en preparación (GEF-7, USD 500.000, con ONUDI y MEDMIN) | Minamata Convention |
| Registro | Registro Único de Mercurio (RUME), creado por decreto supremo | IPEN 2025 |
| Comunidades afectadas | 39 comunidades bolivianas afectadas y 125 más en riesgo en la cuenca del Beni ⚠️ | Mongabay, sep. 2026 |
| Personas | El 74,5 % de 302 habitantes de 36 comunidades indígenas supera los límites (CPILAP 2023); 9 de cada 10 mujeres indígenas en edad fértil superan los límites seguros | Mongabay |
| Esse Ejja | Promedio de 6,9 a 7,58 ppm en cabello, con un máximo de 32,4 ppm (IPEN 2021) | Pulitzer Center, Trellis |

**Actores clave:** Ministerio de Minería, AJAM, SENARECOM, Ministerio de Medio Ambiente y Agua, Ministerio de Salud, CEDIB, CPILAP, WCS Bolivia, planetGOLD, IRD (Francia), UMSA (Instituto de Ecología, IIQ, SELADIS, IIMETMAT) y la Universidad de Cartagena.

---

## 2. Ciencia básica que el equipo DEBE dominar

### 2.1 Las tres formas del mercurio
| Forma | Dónde aparece | Por qué importa |
|---|---|---|
| **Hg⁰ (elemental)** | Vapor que sale al quemar la amalgama; gotas en relaves | Se inhala. Es la exposición directa del minero |
| **Hg²⁺ (inorgánico)** | Agua, suelos y sedimentos | Es el "stock" del sitio contaminado. Es lo que suelen medir los kits |
| **MeHg (metilmercurio)** | Producido por bacterias en sedimentos y zonas inundadas; se acumula en peces | **Es la forma más tóxica**, se biomagnifica y llega a las personas que comen pescado |

### 2.2 Ideas clave
- **Metilación:** en sedimentos con poco oxígeno, lagunas y zonas inundadas, las bacterias convierten el Hg inorgánico en MeHg. Por eso un sitio con poco mercurio total puede ser muy peligroso.
- **Biomagnificación:** los peces carnívoros (por ejemplo surubí, chuncuina o dorado) acumulan más que los herbívoros (pacú, tambaquí, sábalo). El estudio UMSA/WCS de 2024 en Rurrenabaque lo confirma.
- **Temporada:** en la cuenca del Beni las concentraciones en agua son más altas en **época húmeda (nov-mar)**, por la removilización de sedimentos (Valdivieso 2025).
- **Mercurio "en partículas":** en ríos amazónicos muy turbios, gran parte del Hg viaja pegado al sedimento en suspensión. Por eso **la turbidez es un indicador indirecto útil** y puede verse desde satélite.
- **Otras fuentes:** los suelos amazónicos tienen Hg natural, y la deforestación y la quema lo liberan. Hay que distinguir el mercurio de la minería del mercurio natural.

### 2.3 Matrices que se pueden medir
Suelo · sedimento de río · agua (disuelta o particulada) · aire (vapor Hg⁰) · peces · biota (bioindicadores) · personas (cabello, orina, sangre).
El desafío 4 se centra en **sitios**, es decir en el ambiente, pero el objetivo final es "orientar acciones de salud". Vincular la medición ambiental con el riesgo para las personas suma puntos.

---

## 3. Valores de referencia (para colorear mapas como "seguro / alerta / peligro")

| Matriz | Valor | Referencia |
|---|---|---|
| Cabello humano | 1 µg/g (EPA) · 2 µg/g (referencia de vigilancia citada por la OMS) | Valdivieso 2025, Mongabay |
| Pescado | 0,5 mg/kg (no depredadores) · 1,0 mg/kg (depredadores) | Codex/OMS ⚠️ |
| Agua potable | 6 µg/L (Hg inorgánico) | Guías de la OMS ⚠️ |
| Sedimento | 0,17 mg/kg (nivel sin efecto, ISQG) · 0,486 mg/kg (efecto probable, PEL) | Guías canadienses CCME ⚠️ |
| Aire laboral | Límite de exposición personal OSHA; los mineros en Burkina Faso lo superaron | Santos et al. 2017 |
| Agua (Bolivia) | DS 24176, Reglamento en Materia de Contaminación Hídrica (Ley 1333), con clases A-D | Lexivox ⚠️ revisar el anexo de límites |

---

## 4. Cómo se mide el mercurio hoy: métodos

### 4.1 Laboratorio (referencia, caro)
| Método | Qué es | Pros y contras |
|---|---|---|
| **CVAAS** (absorción atómica de vapor frío, EPA 7471/245) | Se digiere la muestra, el Hg se reduce a vapor y se mide | Estándar y confiable · requiere digestión ácida y laboratorio |
| **DMA / EPA 7473** (descomposición térmica + amalgamación) | Se quema la muestra sólida directamente | Sin químicos ni digestión, rápido · equipo caro |
| **ICP-MS** | Espectrometría de masas | Muy sensible y multielemento · muy caro |
| **Especiación de MeHg** (GC-CVAFS) | Separa el MeHg del Hg total | Lo más relevante para la salud · lo más difícil y caro |

### 4.2 Campo (portátil, miles de dólares)
- **Lumex RA-915+ / analizadores Jerome:** miden vapor de Hg en tiempo real. Con el accesorio pirolítico (RP-91C) también miden suelo. La EPA (2003) los evaluó y concluyó que pueden rendir como el método de laboratorio. La EPA y Argonne los usaron en tiendas de oro de La Rinconada (Perú).
- **XRF portátil:** mide muchos metales en suelo al instante, pero **su límite de detección para Hg es alto**. Sirve para encontrar "puntos calientes" muy contaminados, no para niveles bajos.

### 4.3 Bajo costo (la oportunidad para el hackathon) 💡
| Tecnología | Cómo funciona | Estado | Fuente |
|---|---|---|---|
| **Papel colorimétrico (µPAD) para suelo** | Extracción + papel que cambia de color; se lee con la cámara del celular | Probado en suelos mineros y validado contra ICP-MS. Rango de 50-350 mg/L, solo para contaminación alta | Molecules 2021 |
| **Papel de yoduro cuproso (CuI)** | Semicuantitativo por intensidad de color | Detecta desde 100 ng/g en suelo, sedimento y relaves mineros. Pensado para tamizaje | OSTI 2008 |
| **Nanopartículas de oro + smartphone** | El Hg cambia el color de las AuNP y el celular lo cuantifica | Muchos prototipos para agua; existe una revisión de 2021 | Sensors 2021, Wei 2014 (UCLA) |
| **Muestreador pasivo de vapor (vidrio poroso + oro)** | El Hg forma amalgama, el material cambia de color y se lee con el celular | Prueba de concepto en mineros artesanales de Burkina Faso | Santos et al., Sci. Rep. 2017 |
| **Biosensores de células enteras (Mer-Blue)** | Bacterias modificadas que cambian de color ante el Hg; se leen con una cámara barata | Probado con muestras de minas artesanales de **Perú** | Biosensors 2024 |

**Lectura estratégica:** ninguna de estas tecnologías está validada y desplegada a escala en sitios mineros de Sudamérica. Hay espacio para innovar en la **integración**: kit barato + protocolo + app + mapa + validación con laboratorio.

---

## 5. Detección remota y modelos (ideal para un equipo de software)

- **MAAP #178** ("Gold Mining Deforestation Across the Amazon") cubre Bolivia y usa datos de **Amazon Mining Watch**, un mapa de minería detectada con IA sobre imágenes satelitales.
- **MAAP #140:** detecta dragas en ríos con satélites especializados y menciona a Bolivia. Advierte que las dragas pequeñas son difíciles de ver con resolución media.
- **Sentinel-2 + deep learning** para detectar cambios por minería aluvial en la Amazonía (Remote Sensing, 2022).
- **Pluma de sedimento por satélite:** se usan imágenes para monitorear la turbidez que genera la minería en ríos amazónicos, incluido Bolivia. Recordar que el Hg viaja pegado a las partículas.
- **Machine learning para predecir Hg en suelo:** Random Forest, XGBoost y redes neuronales con variables de satélite y relieve (Ufa, Rusia, 2023), hiperespectral (China) y UAV en sitios mineros (Environ. Pollution 2023). **No encontramos estudios que lo apliquen a minería aurífera en Bolivia: es un espacio libre.**
- Herramienta práctica: **Google Earth Engine** (gratis), con Sentinel-2 (10 m) y Landsat para series históricas.

---

## 6. Marco normativo y guías internacionales

1. **Convenio de Minamata, Art. 12 (sitios contaminados):** la COP-3 (2019) adoptó la **Guía para la gestión de sitios contaminados (decisión MC-3/6)**. Incluye un árbol de decisión: identificar sitio → investigación preliminar → investigación detallada → evaluación de riesgo → gestión o remediación. **Conviene alinear la solución con este árbol: a los jurados de autoridades les va a sonar.**
2. **UNEP Mercury Inventory Toolkit** (v1.7, 2023), sección 5.11 "Potential hot-spots (contaminated sites)".
3. **Guía de IPEN** sobre identificación, manejo y remediación de sitios contaminados con mercurio (sociedad civil, 2016).
4. **Bolivia:** Ley 1333 de Medio Ambiente y DS 24176 (contaminación hídrica). También el Informe Defensorial sobre el cumplimiento de Minamata 2017-2022 (Defensoría del Pueblo) y el estudio del Ministerio de Minería sobre el mercurio.

---

## 7. Ideas de proyecto para el desafío 4

### 🥇 Idea A, recomendada: "MERCURIO MAP"
**Sistema de priorización y vigilancia de sitios contaminados con mercurio.**
1. **Capa satelital:** detecta frentes mineros y turbidez en ríos (Sentinel-2 / Amazon Mining Watch) y calcula aguas abajo qué comunidades reciben ese sedimento.
2. **Índice de riesgo:** combina intensidad minera, distancia río abajo, zonas inundables (metilación), población y consumo de pescado. Responde *dónde muestrear primero*.
3. **Protocolo + app de muestreo comunitario:** guía paso a paso para tomar muestras de sedimento, agua y peces con GPS y foto, alineada con la guía MC-3/6. Si hay kit colorimétrico, registra la lectura con el celular.
4. **Base de datos abierta:** reúne los estudios existentes (1995-2026) y las nuevas mediciones, y genera alertas para las autoridades de salud.

**Por qué gana:** ataca el hueco de 20 años sin datos, es realizable en una semana con software, es escalable y barata, conecta con salud (desafío 3) y habla el idioma de las autoridades (Minamata).

### Idea B: Kit de tamizaje de bajo costo + lector con el celular
Papel colorimétrico o AuNP + app que convierte la foto en concentración. **Riesgo:** hay que tener química de laboratorio funcionando en 7 días. Solo conviene si alguien del equipo tiene acceso a laboratorio y reactivos.

### Idea C: Monitor de vapor de mercurio en tiendas de oro y quemas
Muestreador pasivo o sensor + mapa de exposición en zonas mineras. Es más de salud ocupacional y menos de "sitio contaminado".

### Idea D: Modelo predictivo de Hg (ML)
Entrenar un modelo con los datos históricos + variables satelitales para estimar concentraciones donde no se ha medido. **Riesgo:** hay muy pocos datos para entrenar. Mejor como módulo futuro de la idea A.

---

## 8. Preguntas para los mentores (llevarlas anotadas)

- **Laboratorio de Calidad Ambiental (UMSA):** ¿qué matriz es la más costo-efectiva para tamizaje: sedimento, peces o biota? ¿Cuánto cuesta y cuánto demora un análisis de Hg total y de MeHg en su laboratorio? ¿Nos darían datos para validar?
- **IRD / Eleonore Resongles:** ¿hay datos de sedimentos posteriores a 2006 sin publicar? ¿Qué protocolo de muestreo recomiendan?
- **WCS:** ¿qué especies de peces sirven como bioindicadores? ¿Hay datos georreferenciados?
- **Ministerio de Minería / AJAM / SENARECOM:** ¿qué datos de concesiones o cooperativas son públicos? ¿Qué formato de reporte les serviría?
- **OPS (Daniel Cruz):** ¿qué umbral usarían para activar una acción de salud?
- **planetGOLD (Gabriela Urquidi):** ¿las cooperativas aceptarían monitoreo? ¿Qué incentivo tendrían?

---

## 9. Bibliografía y enlaces

### Bolivia: estudios y datos
- Valdivieso, Bravo y Yapu (2025). *Meta-analysis of mercury pollution studies in the Beni River basin, Bolivia.* Revista Boliviana de Química 42(2):97-113. https://doi.org/10.53287/txwi4260fn20c · [PDF](https://bolivianchemistryjournaliiq.umsa.bo/wp-content/uploads/2025/12/6.-nMercuryBeniRiver-Valdivieso2025.pdf) ⭐ **leer completo**
- Villegas, Alfonso, Higueras et al. (2012). *Environmental pollution produced by gold artisanal mining in the Mapiri river basin, Apolobamba, Bolivia.* Póster EMC2012. [UPCommons](https://upcommons.upc.edu/entities/publication/5e86440f-ab8a-4eca-b62a-857d475bdc51) · copia local `13-Apolobamba fin_copia.pdf` ⭐ **clave para 4.2**: colas con **Hg 149–1027 ppm** y **todavía con oro: 1.75–10.35 ppm Au** (la amalgamación no recupera todo). As hasta 18 540 ppm. Sitios: Viscachani, Flor de Mayo, Chojlaya y cabeceras del Mapiri y del Tuichi. Muestran tablas por muestra pero sin coordenadas.
- Acosta, Martínez-Martínez, Faz et al. (2011). *Characterization of the Potential Mercury Contamination in the Apolobamba Gold Mining Area, Bolivia.* Spanish J. Soil Science 1(1). https://doi.org/10.3232/SJSS.2011.V1.N1.06 ⭐ Sedimentos de río Sunchullí-Viscachani: **102 mg/kg** (de los más altos del mundo); lagos Sunchullí y Viscachani: 12.3 y 11.7 mg/kg; suelo hasta 203 mg/kg. Hg en agua bajo el límite de detección: **el Hg está en el barro, no en el agua**. Usaron el analizador AMA-254 (sin digestión), con mapa de muestreo.
- *Environmental Pollution* (2012), [S0269749112004472](https://www.sciencedirect.com/science/article/abs/pii/S0269749112004472): ⚠️ no se pudo leer (bloqueado). Hay que conseguir el PDF.
- UMSA/WCS (2025). Composición nutricional y mercurio en 10 especies de peces del río Beni (Rurrenabaque). *J. Food Composition and Analysis.* https://doi.org/10.1016/j.jfca.2025.108840 ⭐
- [Boletín UMSA DIPGIS sobre el estudio de peces](https://dipgis.umsa.bo/wp-content/uploads/2026/04/Boletin-CC-3-Certificacion-entrega.pdf)
- [IISEC-UCB (2024). Desafíos ambientales y regulatorios en la minería aurífera boliviana: el impacto del uso de mercurio](https://iisec.ucb.edu.bo/assets_iisec/publicacion/DESAFIOS_AMBIENTALES_Y_REGULATORIOS_EN_LA_MINERIA_AURIFERA_BOLIVIANA_EL_IMPACTO_DEL_USO_DE_MERCURIO_1.pdf)
- [REDESMA (2010). Implicancia ambiental del mercurio en ecosistemas acuáticos de la Amazonía: situación en Bolivia](http://www.revistasbolivianas.ciencia.bo/scielo.php?pid=S1995-10782010000300005&script=sci_arttext)
- [IPEN (2025). Resumen ejecutivo MAPE Bolivia (EN)](https://ipen.org/sites/default/files/documents/asgm_bolivia_exec_summary_eng_2025.pdf) · [versión en español](https://ipen.org/sites/default/files/documents/bolivia_asgm_span_2025.pdf)
- [Ministerio de Minería, estudio sobre el mercurio](https://mineria.gob.bo/documentos/est_mercurio.pdf)
- [Defensoría del Pueblo, Informe sobre la implementación del Convenio de Minamata 2017-2022](https://www.defensoria.gob.bo/uploads/files/informe-defensorial-estado-de-implementacion-y-cumplimiento-del-convenio-de-minamata-sobre-el-mercurio2017-2022-.pdf)
- [Gaia Amazonas / RAISG (2018). El mercurio en la minería ilegal de oro en el Bioma Amazónico (con mapas)](https://gaiaamazonas.org/wp-content/uploads/2024/04/Informe_Hg_FGA_RAISG_-_con_mapas.pdf)
- [The Nature Conservancy, Policy Review: Gold Mining and Mercury in the Amazon](https://www.conservationgateway.org/content/dam/tnc/conservation/cg-documents/freshwater-fisheries-assets/Policy-Review--Gold-Mining-and-Mercury-in-the-Amazon_FINAL.pdf)
- Documentos IRD (archivo Horizon): [1](https://horizon.documentation.ird.fr/exl-doc/pleins_textes/2022-12/010075360.pdf) · [2](https://horizon.documentation.ird.fr/exl-doc/pleins_textes/divers19-12/010050532.pdf) · [3](https://horizon.documentation.ird.fr/exl-doc/pleins_textes/divers13-07/010059654.pdf)

### Periodismo (contexto y cifras para el pitch)
- [Mongabay (ago. 2026). Oro tóxico: el mercurio amenaza a más de 160 comunidades del Beni](https://es.mongabay.com/2026/08/oro-toxico-mercurio-mineria-amenaza-comunidades-cuenca-rio-beni-bolivia/) · [versión en inglés](https://news.mongabay.com/2026/09/mercury-threatens-over-160-communities-in-bolivias-beni-river-basin/)
- [Mongabay (mar. 2026). Clasifican niveles de mercurio en peces](https://es.mongabay.com/2026/03/bolivia-clasifican-niveles-mercurio-peces-consumidos-pueblos-indigenas-amazonia/)
- [Mongabay (2023). Seis pueblos indígenas con altos índices de mercurio](https://es.mongabay.com/2023/07/pueblos-indigenas-presentan-altos-indices-de-mercurio-en-su-cuerpo-bolivia/)
- [Mongabay (2025). Pueblos indígenas reclaman exclusión del plan de control de mercurio](https://es.mongabay.com/2025/07/bolivia-pueblos-indigenas-reclaman-exclusion-plan-control-mercurio/)
- [Yale e360. In Bolivia, Mercury Pollution Spreads Amid a Surge in Gold Mining](https://e360.yale.edu/features/bolivia-mercury-gold-mining)
- [Pulitzer Center. How Bolivia's gold rush is poisoning Indigenous communities](https://pulitzercenter.org/stories/how-bolivias-gold-rush-poisoning-indigenous-communities)
- [OPS/OMS (oct. 2026). "No todos los peces son iguales", Foro en Rurrenabaque](https://www.paho.org/es/noticias/12-10-2026-no-todos-peces-son-iguales-ciencia-salud-gastronomia-se-unen-amazonia-0)
- [IUCN NL. Lessons from Bolivia's fight against mercury](https://www.iucn.nl/en/story/lessons-from-bolivias-fight-against-mercury-gold-mining-and-water-contamination/)

### Tecnologías de detección
- [Paper-based device for Hg in contaminated soil (Molecules, 2021)](https://doi.org/10.3390/molecules26072004)
- [Paper-Based Analytical Devices for Hg in Waters: An Overview (Sensors, 2021)](https://www2.mdpi.com/1424-8220/21/22/7571) ⭐ revisión
- [Progress in portable colorimetric sensing devices (Nanoscale, 2023)](https://pubs.rsc.org/en/content/articlehtml/2023/nr/d3nr03803c)
- [Wei et al. (2014). Detection and Spatial Mapping of Hg in Water with a Smartphone](https://economia.uniandes.edu.co/sites/default/files/webproyectos/santurban/Wei2014.Detection-and-Spatial-Mapping-of-Hg-Contamination-in-Water-Smart-Phone.pdf) ⭐ muy afín a la idea A
- [Paper-based colorimetric Hg sensor with smartphone (JMMM)](https://www.jmmm.material.chula.ac.th/index.php/jmmm/article/view/1653)
- [Miniature Hg sensor for point-of-care testing (PMC)](https://pmc.ncbi.nlm.nih.gov/articles/PMC11185419/)
- [Santos et al. (2017). Passive sampler for gaseous Hg in artisanal gold mining (Sci. Rep.)](https://www.nature.com/articles/s41598-017-16713-7)
- [Whole-Cell Mercury Biosensors (Biosensors, 2024)](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11117708/)
- [Semi-quantitative Hg method for soils, sediments and gold mining residues (OSTI)](https://www.osti.gov/etdeweb/biblio/21053485)
- [EPA: evaluación de XRF de campo (EPA/540/R-06/008)](https://webarchive.library.unt.edu/eot2008/20081024110155/http:/www.epa.gov/nrmrl/pubs/540r06008/540r06008.pdf) · [EPA Method 6200 (XRF)](https://www.epa.gov/sites/production/files/2015-12/documents/6200.pdf)
- [EPA: reducción de mercurio en la MAPE (tiendas de oro en Perú)](https://19january2017snapshot.epa.gov/international-cooperation/reducing-mercury-pollution-artisanal-and-small-scale-gold-mining_.html)

### Satélite y modelos
- [MAAP #178: Gold Mining Deforestation Across the Amazon](https://www.maaproject.org/?p=11513)
- [MAAP #140: Detecting illegal gold mining in rivers with satellites](https://www.maapprogram.org/2021/mineria_dragas_satelites/)
- [Deep learning + Sentinel-2 para minería aluvial en la Amazonía (Remote Sensing, 2022)](https://mdpi.com/2072-4292/14/7/1746)
- [Sentinel-2 + Google Earth Engine, minería en el río Nangaritza, Ecuador (ISPRS 2026)](https://isprs-archives.copernicus.org/articles/XLIX-B3-2026/573/2026/isprs-archives-XLIX-B3-2026-573-2026.pdf)
- [Mercury Prediction in Soils by Remote Sensing + ML (Remote Sensing, 2023)](https://mdpi.com/2072-4292/15/12/3158)
- [Soil Hg from hyperspectral data + ML (J. Appl. Remote Sensing)](https://electronicimaging.spiedigitallibrary.org/journals/journal-of-applied-remote-sensing/volume-16/issue-02/024518/Monitoring-soil-mercury-content-based-on-hyperspectral-data-and-machine/10.1117/1.JRS.16.024518.full)
- [AGU: Illegal gold mining continues to harm Amazon ecosystem](https://news.agu.org/press-release/illegal-gold-mining-continues-to-harm-amazon-ecosystem/)

### Normas y guías
- [Minamata: Guidance on the Management of Contaminated Sites (MC-3/6)](https://wedocs.unep.org/20.500.11822/36398) ⭐ **base del protocolo**
- [Versión PDF de la guía (COP-3)](https://mase.gov.it/sites/default/files/archivio/allegati/inquinamento_mercurio/unep-mc-cop-3-8-guidance_contaminatedsites_en.pdf)
- [Proyecto del Plan de Acción Nacional MAPE de Bolivia (Minamata)](https://minamataconvention.org/en/projects/national-action-plan-artisanal-and-small-scale-gold-mining-sector-plurinational-state)
- [UNEP Mercury Inventory Toolkit](https://www.unep.org/explore-topics/chemicals-waste/what-we-do/mercury/mercury-inventory-toolkit)
- [IPEN: Guía sobre sitios contaminados con mercurio (2016)](https://ipen.org/sites/default/files/documents/IPEN%20Guidance%20on%20Mercury%20Contaminated%20Sites%20INC%207%202016.pdf)
- [DS 24176, Reglamento de Contaminación Hídrica (Ley 1333)](https://www.lexivox.org/norms/BO-RE-DS24176D.html) · [Ley 1333](https://www.oas.org/dsd/fida/laws/legislation/bolivia/bolivia_1333.doc)
- [Defensoría: cartilla del protocolo de agua](https://www.defensoria.gob.bo/uploads/files/cartilla-protocolo-de-agua-final.pdf)

---

## 10. Próximos pasos sugeridos (antes del 21 de noviembre)
1. **Postular antes del 16 de noviembre.** ✅
2. Leer completos los 3 documentos marcados con ⭐ (Valdivieso 2025, guía MC-3/6 y Wei 2014).
3. Ir a las sesiones del **10 de noviembre** (planetGOLD, presencial), el **16 de noviembre** (capacitación de pitch) y el **20 de noviembre** (trazabilidad).
4. Decidir entre la idea A y la B según el perfil del equipo (¿alguien tiene acceso a un laboratorio de química?).
5. Probar Google Earth Engine con Sentinel-2 sobre Guanay, Mapiri y Tipuani para tener la primera capa del mapa antes del hackathon.
