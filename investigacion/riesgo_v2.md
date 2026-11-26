# Riesgo v2: umbrales, pesos y niveles del puntaje

*Propuesta del 26 de noviembre de 2026 (revisión: Miriam Soledad Rodriguez Arazola). Ya está aplicada en la herramienta (`prototipo/R/calculadora.R` y `prototipo/web/calculadora.js`). Si se cambia un número, basta con editar esos dos archivos y volver a correr `R/04_sitios.R` y `R/06_exportar_web.R`.*

## 1. Umbrales de mercurio (verde / amarillo / rojo)

| Tipo de muestra | Verde (hasta) | Rojo (desde) | Fuente |
|---|---|---|---|
| Sedimento | 0,17 mg/kg | 0,486 mg/kg | Guías canadienses de calidad de sedimento (CCME): nivel sin efecto (TEL) y nivel de efecto probable (PEL) |
| Suelo | 0,3 mg/kg | 23 mg/kg | Verde: valor de referencia de Holanda, usado por Acosta et al. 2021 (Boletín Geológico y Minero 132(4)). Rojo: criterio de contacto directo citado por Eckley et al. 2019 (Sci. Total Environ. 707) |
| Cola | 0,3 mg/kg | 23 mg/kg | Igual que el suelo: no hay una guía específica para colas |
| Vegetación | 0,1 mg/kg | 1 mg/kg | **Sin fuente, provisional.** No se usa en los sitios detectados |

Entre los dos valores es amarillo.

**Cómo entra al puntaje:** en escala logarítmica, verde o menos da 0, el umbral rojo da 0,7 y diez veces el rojo da 1. Sin dato da 0,5, porque no sabemos y justamente hay que medir.

**Regla nueva:** si el mercurio **medido** supera el umbral rojo, el sitio es **Alta** aunque su puntaje sea menor. Ejemplo: Sunchully, con colas de 210–255 mg/kg, estaba en "Media" o "Baja" solo por estar lejos del río y del pueblo.

## 2. Factores y pesos

| Factor | Peso v1 | Peso v2 | Cómo se calcula (0 a 1) | Por qué |
|---|---|---|---|---|
| Mercurio medido | 25 % | 25 % | Umbrales de arriba | Es la prueba directa |
| Cercanía a la comunidad | 20 % | 20 % | En la comunidad = 1; a **3 km** o más = 0 (antes 5 km) | El vapor de la quema y el polvo de las colas afectan sobre todo a quien vive cerca (tutores del hackatón, 25-nov) |
| Cercanía al río | 20 % | **15 %** | Pegado al río = 1; a **1 km** o más = 0 (antes 2 km) | El agua que se toma no es el riesgo principal (tutores del hackatón). El río importa porque lleva la cola al fondo y a los peces, sobre todo con las crecidas (Eckley et al. 2019) |
| Tamaño | 15 % | 15 % | 100 m² = 0; 10 ha o más = 1 | Más cola, más mercurio guardado |
| Mercurio en gente o peces río abajo | 10 % | 10 % | A 20 km o menos = 1; a 200 km = 0,6; sin dato en la cuenca = 0,5 | Es la prueba de daño en la cuenca (Mongabay Latam / CINCIA 2026) |
| **Historia minera (nuevo)** | – | **10 %** | Reexplotación = 1; pasivo probable = 0,7; nueva = 0,6; sin minería en MapBiomas = 0,4; sin dato = 0,5 | Reexplotar una cola remueve el mercurio guardado (tutores del hackatón). Un pasivo sigue soltando mercurio por décadas (Eckley et al. 2019). Un sitio que MapBiomas nunca vio como minería puede ser un falso positivo |
| Pendiente | 5 % | 5 % | 0° = 0; 30° o más = 1 | Con más pendiente, la lluvia la lava al río |
| Antigüedad del dato | 5 % | **se quita** | – | Casi ningún sitio tiene dato, así que sumaba lo mismo a todos y no ayudaba a ordenar |

## 3. Niveles

| Nivel | v1 | v2 |
|---|---|---|
| Alta | 60 o más | **65 o más**, o mercurio medido sobre el umbral rojo |
| Media | 45 a 59 | **50 a 64** |
| Baja | menos de 45 | **menos de 50** |

**Por qué:** con v1, 186 de 240 sitios de Guanay y 147 de 172 de Kaka eran "Alta", así que la lista no servía para decidir dónde medir. Con v2:

| Zona | Alta | Media | Baja |
|---|---|---|---|
| Apolobamba | 19 (5 por puntaje + 14 por mercurio medido) | 21 | 240 |
| Guanay – Tipuani | 81 | 115 | 44 |
| Teoponte – río Kaka | 83 | 71 | 18 |

Los primeros del ranking ahora son colas que se reexplotan o pasivos grandes junto al río. Por ejemplo, en Guanay el número 1 es "Cerca de Tipuani": 66 ha, reexplotada, a 17 m del pueblo.

## 4. Decisiones abiertas

1. Si acepta los umbrales de suelo y cola (0,3 y 23 mg/kg) o prefiere otra guía.
2. Las distancias de 1 km (río) y 3 km (comunidad): son criterio del equipo, no salen de un estudio.
3. Los valores de la historia minera (1 / 0,7 / 0,6 / 0,4).
4. Si "Alta" debe quedar en cerca de 1 de cada 4 sitios, o ser más estricta.
