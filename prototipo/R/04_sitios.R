# 04 · De manchas detectadas a SITIOS MINEROS con sus indicadores y prioridad
#   - Filtra laderas empinadas (pedreras naturales): en las minas conocidas la pendiente
#     mediana es ~5°, en los falsos positivos ~30°. Límite: 15°.
#   - Junta manchas a menos de 60 m en un mismo sitio.
#   - Calcula distancia a río y comunidad, pozas turbias, cambio desde 2019,
#     datos de mercurio publicados cerca, y la prioridad.
# Uso: desde prototipo/  ->  Rscript R/04_sitios.R

source("R/00_config.R")
source("R/calculadora.R")
library(dplyr)

PEND_MAX <- Z$pend_max
UNIR_M <- 60

leer <- function(n) st_transform(st_read(file.path(DATOS, n), quiet = TRUE), CRS_UTM)
cand  <- leer("colas_candidatas.geojson")
pozas <- leer("pozas_turbias.geojson")
rios  <- leer("rios.geojson")
com   <- leer("comunidades.geojson")
com$name[is.na(com$name) | com$name == ""] <- "una comunidad sin nombre"
minas <- leer("minas_osm.geojson")
rel   <- rast(file.path(DATOS, "relieve.tif"))
meta  <- read.csv(file.path(DATOS, "s2_actual_meta.csv"))

# 1. Filtro de pendiente
cand$pendiente <- terra::extract(rel$slope, vect(cand), fun = mean, na.rm = TRUE)[, 2]
cand <- cand[!is.na(cand$pendiente) & cand$pendiente < PEND_MAX, ]
message("Manchas tras filtro de pendiente: ", nrow(cand))

# 2. Agrupar en sitios
grupos <- st_buffer(cand, UNIR_M / 2) |> st_union() |> st_cast("POLYGON") |> st_sf()
grupos$sitio <- seq_len(nrow(grupos))
cand$sitio <- st_intersects(st_centroid(cand), grupos) |> sapply(`[`, 1)

s <- cand |>
  group_by(sitio) |>
  summarise(n_manchas = n(),
            frac_cambio = round(weighted.mean(frac_cambio, area_m2, na.rm = TRUE), 2),
            ndvi_2019 = round(weighted.mean(ndvi_2019, area_m2, na.rm = TRUE), 2),
            ndvi = round(weighted.mean(ndvi, area_m2, na.rm = TRUE), 2),
            pendiente = round(weighted.mean(pendiente, area_m2, na.rm = TRUE), 1),
            area_m2 = sum(area_m2),
            .groups = "drop")
s <- s[s$area_m2 >= 3000, ]          # sitios de al menos 0.3 ha
s$id <- sprintf("S%03d", seq_len(nrow(s)))

# 3. Indicadores
s$altura_m <- round(terra::extract(rel$altura, vect(st_centroid(s)))[, 2])
s$n_pozas_turbias <- lengths(st_intersects(st_buffer(s, 50), pozas))
s$dist_rio_m <- round(apply(st_distance(s, rios), 1, min))
dc <- st_distance(s, com)
s$dist_comunidad_m <- round(apply(dc, 1, min))
s$comunidad_cercana <- com$name[apply(dc, 1, which.min)]
im <- st_nearest_feature(s, minas)
s$en_mina_osm <- lengths(st_intersects(s, minas)) > 0
s$nombre <- ifelse(s$en_mina_osm & !is.na(minas$name[im]), minas$name[im],
                   paste("Cerca de", s$comunidad_cercana))

# 4. Mercurio publicado a menos de 3 km (solo sitios con coordenadas)
lit <- read.csv(file.path(DATOS_COMUN, "sitios_literatura.csv"))
lit <- lit[!is.na(lit$lat) & !is.na(lit$hg_mg_kg), ]
lit_sf <- st_transform(st_as_sf(lit, coords = c("lon", "lat"), crs = 4326), CRS_UTM)
cerca <- if (nrow(lit_sf)) st_is_within_distance(s, lit_sf, 3000) else replicate(nrow(s), integer(0), simplify = FALSE)
s$hg_publicado <- sapply(cerca, function(i) if (length(i)) max(lit$hg_mg_kg[i]) else NA)
s$matriz_hg <- sapply(cerca, function(i) if (length(i)) lit$matriz[i][which.max(lit$hg_mg_kg[i])] else NA)
s$fuente_hg <- sapply(cerca, function(i) if (length(i)) paste(unique(lit$paper[i]), collapse = "; ") else NA)
s$anio_dato <- ifelse(grepl("Acosta", s$fuente_hg), 2011,
               ifelse(grepl("Villegas", s$fuente_hg), 2012, NA))

# 5. Evidencia de mercurio en personas o peces río abajo (misma cuenca)
ev <- read.csv(file.path(DATOS_COMUN, "evidencia_hg.csv"))
ev <- ev[!is.na(ev$lat) & !is.na(Z$cuenca) & ev$cuenca == Z$cuenca, ]
if (nrow(ev)) {
  ev_sf <- st_transform(st_as_sf(ev, coords = c("lon", "lat"), crs = 4326), CRS_UTM)
  de <- st_distance(st_centroid(s), ev_sf)
  ie <- apply(de, 1, which.min)
  s$dist_evidencia_km <- round(apply(de, 1, min) / 1000)
  # La fila con valor medido más alto entre las más cercanas (a ±10 km de la más cercana)
  s$evidencia <- sapply(seq_len(nrow(s)), function(i) {
    cerca <- which(as.numeric(de[i, ]) <= min(as.numeric(de[i, ])) + 1e4)
    j <- cerca[order(-ifelse(is.na(ev$hg_max[cerca]), -1, ev$hg_max[cerca]))[1]]
    paste0(ev$comunidad[j], if (ev$pueblo[j] != "") paste0(" (", ev$pueblo[j], ")") else "",
           ": ", ev$tipo[j], if (!is.na(ev$hg_max[j])) paste0(" hasta ", ev$hg_max[j], " ", ev$unidad[j]) else " con mercurio",
           " · ", ev$fuente[j])
  })
} else {
  s$dist_evidencia_km <- NA; s$evidencia <- NA
}
message("Evidencia río abajo: ", if (nrow(ev)) sprintf("%d registros en la cuenca %s, a %d–%d km", nrow(ev), Z$cuenca,
        min(s$dist_evidencia_km), max(s$dist_evidencia_km)) else "sin datos para esta zona")

# 6. Prioridad (calculadora). La historia minera sale de MapBiomas (R/08_mapbiomas.py)
mbz <- historia_mapbiomas(file.path(DATOS, "mapbiomas.csv"))
s$mb_estado_calc <- if (is.null(mbz)) NA else mbz$mb_estado[match(s$id, mbz$id)]
pr <- prioridad(hg = s$hg_publicado, matriz = ifelse(is.na(s$matriz_hg), "cola", s$matriz_hg),
                area_m2 = s$area_m2, dist_rio_m = s$dist_rio_m,
                dist_comunidad_m = s$dist_comunidad_m, pendiente = s$pendiente,
                mb_estado = s$mb_estado_calc, dist_evidencia_km = s$dist_evidencia_km)
s <- cbind(s, pr[, c("puntaje", "nivel", "sobre_rojo")])
s <- s[order(-s$puntaje), ]
s$ranking <- seq_len(nrow(s))
s$fecha_imagen <- meta$fecha
s$zona <- ZONA_ID

f <- file.path(DATOS, "sitios.geojson"); if (file.exists(f)) file.remove(f)
st_write(st_transform(s, 4326), f, quiet = TRUE)
write.csv(st_drop_geometry(s), file.path(DATOS, "sitios.csv"), row.names = FALSE)

message(sprintf("Sitios: %d · %.0f ha · prioridad alta %d, media %d, baja %d",
                nrow(s), sum(s$area_m2) / 1e4, sum(s$nivel == "Alta"),
                sum(s$nivel == "Media"), sum(s$nivel == "Baja")))
print(head(st_drop_geometry(s)[, c("ranking", "id", "nombre", "area_m2", "dist_rio_m",
                                   "dist_comunidad_m", "n_pozas_turbias", "hg_publicado", "puntaje", "nivel")], 15))
