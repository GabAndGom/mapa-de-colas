# 03 · Detectar colas / zonas mineras candidatas con Sentinel-2
# Idea: el satélite NO ve mercurio. Ve suelo removido, montones de material y pozas turbias.
#   1. Suelo desnudo hoy (NDVI bajo, no es agua ni nieve)
#   2. Que haya CAMBIADO desde 2019 (perdió vegetación o cambió mucho su brillo)
#   3. O que tenga pozas de agua turbia al lado (pozas de relave)
#   4. Que no sea una playa de río natural (filtro de cauce, zonas con ríos anchos)
# Uso: desde prototipo/  ->  Rscript R/03_colas.R

source("R/00_config.R")
# Poca RAM (~2-3 GB libres): que terra trabaje por bloques en disco
tmp <- file.path(DATOS, "tmp_terra"); dir.create(tmp, showWarnings = FALSE)
terraOptions(memmax = 1, memfrac = 0.2, todisk = TRUE, tempdir = tmp, progress = 0)

act  <- rast(file.path(DATOS, "s2_actual.tif"))
names(act) <- c("azul", "verde", "rojo", "nir", "swir1", "swir2")
base <- rast(file.path(DATOS, "s2_base.tif"))
names(base) <- names(act)
base <- resample(base, act)

ind <- function(s) {
  ndvi  <- (s$nir - s$rojo) / (s$nir + s$rojo)
  mndwi <- (s$verde - s$swir1) / (s$verde + s$swir1)          # agua y nieve > 0
  bsi   <- ((s$swir1 + s$rojo) - (s$nir + s$azul)) / ((s$swir1 + s$rojo) + (s$nir + s$azul))
  brillo <- (s$azul + s$verde + s$rojo) / 3
  x <- c(ndvi, mndwi, bsi, brillo); names(x) <- c("ndvi", "mndwi", "bsi", "brillo"); x
}
ia <- ind(act); ib <- ind(base)

# 1. Suelo desnudo hoy
desnudo <- ia$ndvi < 0.15 & ia$mndwi < 0 & ia$bsi > 0

# 2. Cambio desde 2019 (sin contar zonas que en 2019 tenían nieve o agua)
cambio <- ((ib$ndvi - ia$ndvi) > 0.08 | abs(ia$brillo - ib$brillo) > 0.06) & ib$mndwi < 0.2

# 3. Pozas turbias: agua (MNDWI > 0.1) que refleja mucho en rojo (agua con sedimento)
agua    <- ia$mndwi > 0.1 & ia$ndvi < 0.1
turbia  <- agua & act$rojo > 0.07 & ia$mndwi < 0.6      # nieve tiene MNDWI muy alto
# Quitar cuerpos de agua turbia muy grandes: lagunas glaciares (harina glaciar) y ríos anchos,
# que son naturales. Las pozas de relave son chicas.
turbia <- writeRaster(turbia, file.path(tmp, "turbia0.tif"), overwrite = TRUE, datatype = "INT1U")
grandes <- sieve(turbia, threshold = Z$poza_max_ha * 100, directions = 8)   # deja solo manchas grandes
turbia <- turbia & !(grandes == 1)
cerca_turbia <- focal(turbia, w = 7, fun = "max", na.rm = TRUE) == 1   # ~30 m alrededor

cand <- if (isTRUE(Z$requiere_cambio)) desnudo & (cambio | cerca_turbia) else desnudo
cand <- writeRaster(cand, file.path(tmp, "cand.tif"), overwrite = TRUE, datatype = "INT1U")

# Limpiar ruido: quedarse con manchas de al menos 0.2 ha (20 píxeles de 10 m)
cand <- sieve(cand, threshold = 20, directions = 8)
cand <- subst(cand, 0, NA)
manchas <- patches(cand, directions = 8, zeroAsNA = TRUE)

pol <- as.polygons(manchas) |> st_as_sf()
names(pol)[1] <- "mancha"
pol <- st_make_valid(pol)
pol$area_m2 <- round(as.numeric(st_area(pol)))

# Indicadores por mancha
ex <- function(r, f = "mean") terra::extract(r, vect(pol), fun = f, na.rm = TRUE)[, 2]
pol$ndvi        <- round(ex(ia$ndvi), 3)
pol$ndvi_2019   <- round(ex(ib$ndvi), 3)
pol$brillo      <- round(ex(ia$brillo), 3)
pol$frac_cambio <- round(ex(cambio), 2)
pol$poza_turbia <- ex(turbia, "max") > 0 | ex(cerca_turbia, "max") > 0

# 4. Filtro de CAUCE (playas de río naturales). Aplica a cualquier zona con filtro_cauce = TRUE.
#    En ríos anchos el agua se mueve: lo que era río en 2019 hoy puede ser playa de arena y viceversa.
#    Esas playas son suelo pelado natural y se confunden con colas.
#    Cauce activo = agua grande cerca de la línea de un río de OSM, en 2019 O en 2026, más un margen de CAUCE_BUFFER_M.
#    Se descarta la mancha si más de la mitad está en el cauce Y no tiene pozas turbias al lado
#    (una mina en la orilla deja pozas; una playa natural no).
pol$frac_cauce <- 0
if (isTRUE(Z$filtro_cauce)) {
  agua_rio <- (ia$mndwi > 0 & ia$ndvi < 0.2) | (ib$mndwi > 0 & ib$ndvi < 0.2)
  agua_rio <- writeRaster(agua_rio, file.path(tmp, "agua_rio0.tif"), overwrite = TRUE, datatype = "INT1U")
  rio_grande <- sieve(agua_rio, threshold = CAUCE_RIO_MIN_HA * 100, directions = 8) == 1
  # Solo agua cerca de la línea de un RÍO mapeado (OpenStreetMap waterway=river, a menos de CAUCE_DIST_RIO_M):
  # así las pozas mineras grandes tierra adentro no cuentan como cauce, aunque toquen el río.
  # Sin ríos mapeados en la zona, se usa toda el agua grande.
  rios_osm <- st_read(file.path(DATOS, "rios.geojson"), quiet = TRUE)
  rios_osm <- rios_osm[rios_osm$waterway %in% "river", ]
  if (nrow(rios_osm)) {
    franja <- st_union(st_buffer(st_transform(rios_osm, crs(act)), CAUCE_DIST_RIO_M))
    franja <- rasterize(vect(franja), act[[1]], background = 0) == 1
    rio_grande <- rio_grande & franja
    message(sprintf("Cauce: agua grande a menos de %d m de %d ríos de OSM", CAUCE_DIST_RIO_M, nrow(rios_osm)))
  }
  k <- 2 * round(CAUCE_BUFFER_M / 10) + 1
  cauce <- focal(rio_grande, w = k, fun = "max", na.rm = TRUE) == 1
  cauce <- writeRaster(cauce, file.path(tmp, "cauce.tif"), overwrite = TRUE, datatype = "INT1U")
  pol$frac_cauce <- round(ex(cauce), 2)
  pol$frac_cauce[is.na(pol$frac_cauce)] <- 0
  playa <- pol$frac_cauce > CAUCE_FRAC_MAX & !(pol$poza_turbia %in% TRUE)
  f_pl <- file.path(DATOS, "playas_descartadas.geojson"); if (file.exists(f_pl)) file.remove(f_pl)
  if (any(playa)) st_write(st_transform(pol[playa, ], 4326), f_pl, quiet = TRUE)
  message(sprintf("Filtro de cauce: %d manchas (%.0f ha) descartadas como playas de río",
                  sum(playa), sum(pol$area_m2[playa]) / 1e4))
  pol <- pol[!playa, ]
}

# Pozas turbias como capa aparte (útil para el mapa)
pz <- sieve(writeRaster(turbia, file.path(tmp, "turbia.tif"), overwrite = TRUE, datatype = "INT1U"),
            threshold = 3, directions = 8)
pz <- patches(subst(pz, 0, NA), directions = 8, zeroAsNA = TRUE)
pozas <- if (is.na(global(pz, "max", na.rm = TRUE)[1, 1])) NULL else st_as_sf(as.polygons(pz))
if (!is.null(pozas)) { pozas <- st_make_valid(pozas); pozas$area_m2 <- round(as.numeric(st_area(pozas))) }

# Guardar
f <- file.path(DATOS, "colas_candidatas.geojson"); if (file.exists(f)) file.remove(f)
st_write(st_transform(pol, 4326), f, quiet = TRUE)
if (!is.null(pozas)) {
  f2 <- file.path(DATOS, "pozas_turbias.geojson"); if (file.exists(f2)) file.remove(f2)
  st_write(st_transform(pozas, 4326), f2, quiet = TRUE)
}
writeRaster(c(ia, ib$ndvi), file.path(DATOS, "indices.tif"), overwrite = TRUE,
            names = c("ndvi", "mndwi", "bsi", "brillo", "ndvi_2019"),
            gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))

unlink(tmp, recursive = TRUE)
message(sprintf("Candidatas: %d manchas, %.1f ha en total (mediana %.2f ha)",
                nrow(pol), sum(pol$area_m2) / 1e4, median(pol$area_m2) / 1e4))
message(sprintf("Con poza turbia al lado: %d", sum(pol$poza_turbia, na.rm = TRUE)))
message(sprintf("Pozas turbias: %d", if (is.null(pozas)) 0 else nrow(pozas)))
