# 07 · Validación externa con Amazon Mining Watch (Earth Genome / Earthrise)
# AMW detecta minería con IA en toda la cuenca amazónica (2018–2025). Comparamos:
#   - ¿Qué % de la minería que detecta AMW cae dentro de nuestros sitios?   (sensibilidad)
#   - ¿Qué % de nuestros sitios coincide con AMW?                            (coincidencia)
# Fuente: github.com/earthrise-media/mining-detector, data/outputs/.../cumulative
#   amazon_basin-2018-2025Q4cumulative-clean.geojson (guardado en datos/amw/)
# Uso: desde prototipo/  ->  ZONA=guanay Rscript R/07_validar_amw.R

source("R/00_config.R")
library(jsonlite)
sf_use_s2(FALSE)

f_amw <- file.path(DATOS_COMUN, "amw", "amw_cumulative_2025Q4.geojson")
amw <- st_read(f_amw, quiet = TRUE)
amw <- st_make_valid(amw)
caja <- zona_sf(4326)
amw <- suppressWarnings(st_intersection(amw[st_intersects(amw, caja, sparse = FALSE)[, 1], ], caja))
amw <- st_transform(amw, CRS_UTM)
message("Polígonos AMW en la zona: ", nrow(amw))

s <- st_transform(st_read(file.path(DATOS, "sitios.geojson"), quiet = TRUE), CRS_UTM)
if (nrow(amw) == 0) {
  res <- list(amw_ha = 0, nota = "AMW no detecta minería en esta zona (o está fuera de su cobertura)")
} else {
  ua <- st_union(amw); us <- st_union(st_buffer(s, 0))
  inter <- st_intersection(ua, us)
  a_amw <- as.numeric(st_area(ua)); a_s <- as.numeric(st_area(us)); a_i <- if (length(inter)) as.numeric(sum(st_area(inter))) else 0
  # A nivel de "parches": ¿cuántos polígonos AMW tocan alguno de nuestros sitios?
  amw_p <- st_cast(st_union(amw), "POLYGON") |> st_sf()
  amw_p <- amw_p[as.numeric(st_area(amw_p)) >= 1e4, , drop = FALSE]   # parches ≥ 1 ha
  toca <- lengths(st_intersects(amw_p, s)) > 0
  res <- list(
    amw_ha = round(a_amw / 1e4), nuestro_ha = round(a_s / 1e4), comun_ha = round(a_i / 1e4),
    pct_amw_cubierto = round(100 * a_i / a_amw), pct_nuestro_en_amw = round(100 * a_i / a_s),
    parches_amw = nrow(amw_p), parches_amw_detectados = sum(toca),
    fuente = "Amazon Mining Watch, acumulado 2018–2025 T4"
  )
  f <- file.path(DATOS, "amw.geojson"); if (file.exists(f)) file.remove(f)
  st_write(st_transform(st_simplify(amw, dTolerance = 10), 4326), f, quiet = TRUE)
}
write_json(res, file.path(DATOS, "validacion_amw.json"), auto_unbox = TRUE, pretty = TRUE)
str(res)

# Comparación justa: AMW dibuja áreas amplias (incluye bosque que rebrotó y laderas).
# Medimos qué parte del SUELO PELADO EN EL FONDO DEL VALLE (NDVI < 0,15 y pendiente < pend_max)
# que AMW marca como minería cae dentro de nuestros sitios.
if (nrow(amw) > 0) {
  terraOptions(memmax = 1, todisk = TRUE)
  ind <- rast(file.path(DATOS, "indices.tif")); rel <- rast(file.path(DATOS, "relieve.tif"))
  set.seed(42)
  pts <- spatSample(vect(amw), 8000)
  nd <- terra::extract(ind$ndvi, pts)[, 2]
  pe <- terra::extract(rel$slope, project(pts, crs(rel)))[, 2]
  pelado_valle <- !is.na(nd) & !is.na(pe) & nd < 0.15 & pe < Z$pend_max
  dentro <- lengths(st_intersects(st_as_sf(pts), s)) > 0
  res$pct_amw_pelado_valle <- round(100 * mean(pelado_valle))
  res$pct_pelado_valle_detectado <- round(100 * mean(dentro[pelado_valle]))
  write_json(res, file.path(DATOS, "validacion_amw.json"), auto_unbox = TRUE, pretty = TRUE)
  message(sprintf("Del suelo pelado en el valle que AMW marca como minería, detectamos %d %%",
                  res$pct_pelado_valle_detectado))
}
