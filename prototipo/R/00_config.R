# Configuración común del prototipo
# Varias zonas piloto. Elegir con la variable de entorno ZONA:
#   ZONA=apolobamba Rscript R/01_satelite.R      (por defecto)
#   ZONA=guanay     Rscript R/01_satelite.R

suppressPackageStartupMessages({
  library(sf)
  library(terra)
})

ZONAS <- list(
  apolobamba = list(
    nombre = "Apolobamba",
    sub = "Suches · Pelechuco · Hilo Hilo · Sunchully",
    paisaje = "Puna altoandina (4.000–5.000 m)",
    bbox = c(xmin = -69.36, ymin = -15.05, xmax = -68.92, ymax = -14.68),
    pend_max = 15,        # ° · laderas más empinadas = pedreras naturales
    poza_max_ha = 5,      # pozas turbias más grandes = lagunas glaciares o ríos, no pozas de relave
    requiere_cambio = TRUE, # en la puna hay mucha roca pelada natural: exigir que haya cambiado desde 2019
    filtro_cauce = FALSE,   # ríos angostos; las orillas de lagunas (Suches) no son playas de río
    cuenca = NA             # Suches va al Titicaca; Pelechuco y Sunchullí al Beni (por el Tuichi)
  ),
  guanay = list(
    nombre = "Guanay – Tipuani",
    sub = "Guanay · Tipuani · Mapiri · Teoponte",
    paisaje = "Yungas con bosque (400–2.500 m)",
    bbox = c(xmin = -68.25, ymin = -15.62, xmax = -67.80, ymax = -15.28),
    pend_max = 15,
    poza_max_ha = 5,
    requiere_cambio = FALSE, # en los Yungas lo natural es bosque: suelo pelado en el valle = minería, aunque sea antigua
    filtro_cauce = TRUE,     # quitar playas de río naturales (ver 03_colas.R)
    cuenca = "Beni"
  ),
  kaka = list(
    nombre = "Teoponte – río Kaka",
    sub = "Mayaya · río Kaka hasta la entrada al Beni",
    paisaje = "Llanura y pie de monte amazónico (300–800 m)",
    bbox = c(xmin = -67.80, ymin = -15.55, xmax = -67.45, ymax = -15.20),
    pend_max = 15,
    poza_max_ha = 5,
    requiere_cambio = FALSE,
    filtro_cauce = TRUE,
    cuenca = "Beni"
  ),
  ananea = list(
    nombre = "Perú · Ananea – La Rinconada",
    sub = "Puno · cuenca del Ramis, que desemboca en el lago Titicaca (como el Coata)",
    paisaje = "Puna altoandina con glaciares (4.300–5.200 m)",
    bbox = c(xmin = -69.70, ymin = -14.85, xmax = -69.37, ymax = -14.50),
    pend_max = 15,
    poza_max_ha = 5,
    requiere_cambio = TRUE,   # puna con roca pelada natural, como Apolobamba
    filtro_cauce = FALSE,
    cuenca = "Titicaca"
  )
)
# Filtro de cauce (playas de río): ver 03_colas.R. Se activa por zona con filtro_cauce = TRUE.
CAUCE_BUFFER_M <- 40     # margen alrededor del agua del río (2019 o 2026) que cuenta como cauce activo
CAUCE_DIST_RIO_M <- 250  # el agua del cauce tiene que estar a menos de esto de la línea del río (OSM)
CAUCE_RIO_MIN_HA <- 5    # solo cuerpos de agua grandes (ríos); las pozas chicas no forman cauce
CAUCE_FRAC_MAX <- 0.5    # mancha con más de la mitad dentro del cauce y sin poza turbia = playa natural

ZONA_ID <- Sys.getenv("ZONA", "apolobamba")
if (!ZONA_ID %in% names(ZONAS)) stop("ZONA desconocida: ", ZONA_ID)
Z <- ZONAS[[ZONA_ID]]
ZONA <- Z$bbox

# Raíz del prototipo: correr los scripts desde la carpeta prototipo/
RAIZ <- getwd()
if (basename(RAIZ) %in% c("R", "app", "web")) RAIZ <- dirname(RAIZ)
DATOS_COMUN <- file.path(RAIZ, "datos")                 # datos compartidos (sitios de los papers)
DATOS <- file.path(DATOS_COMUN, ZONA_ID)                # datos de la zona
dir.create(DATOS, showWarnings = FALSE, recursive = TRUE)

CRS_UTM <- "EPSG:32719"  # UTM 19 Sur: cubre las dos zonas

zona_sf <- function(crs = 4326) {
  st_as_sfc(st_bbox(ZONA, crs = st_crs(4326))) |> st_transform(crs)
}

STAC_URL <- "https://earth-search.aws.element84.com/v1"
message("Zona: ", Z$nombre, " (", ZONA_ID, ")")
