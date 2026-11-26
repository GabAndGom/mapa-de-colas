# 05 · Prepara los datos livianos que usa la app (carpeta app/datos/)
# La app tiene que ser autocontenida para publicarla en shinyapps.io
# Uso: desde prototipo/  ->  Rscript R/05_datos_app.R

source("R/00_config.R")
APP <- file.path(RAIZ, "app", "datos")
dir.create(APP, showWarnings = FALSE, recursive = TRUE)
file.copy(file.path(RAIZ, "R", "calculadora.R"), file.path(RAIZ, "app", "calculadora.R"), overwrite = TRUE)

sitios_utm <- st_read(file.path(DATOS, "sitios.geojson"), quiet = TRUE) |> st_transform(CRS_UTM)

simplificar <- function(n, tol = 10, salida = n, solo_cerca_de_sitios = FALSE) {
  x <- st_read(file.path(DATOS, n), quiet = TRUE) |> st_transform(CRS_UTM)
  if (solo_cerca_de_sitios) x <- x[lengths(st_is_within_distance(x, sitios_utm, 100)) > 0, ]
  x <- st_simplify(x, dTolerance = tol, preserveTopology = TRUE) |> st_transform(4326)
  f <- file.path(APP, salida); if (file.exists(f)) file.remove(f)
  st_write(x, f, quiet = TRUE)
  message(sprintf("  %-22s %4d  %5.0f KB", salida, nrow(x), file.size(f) / 1024))
}
simplificar("sitios.geojson", 12)
simplificar("pozas_turbias.geojson", 8, solo_cerca_de_sitios = TRUE)
simplificar("minas_osm.geojson", 10)
simplificar("rios.geojson", 15)
simplificar("comunidades.geojson", 0)
file.copy(file.path(DATOS, "sitios_literatura.csv"), APP, overwrite = TRUE)
file.copy(file.path(DATOS, "s2_actual_meta.csv"), APP, overwrite = TRUE)
file.copy(file.path(DATOS, "s2_base_meta.csv"), APP, overwrite = TRUE)

# Imagen Sentinel-2 en color real (PNG + límites) para superponer en el mapa
rgb_png <- function(nombre, res = 30) {
  s <- rast(file.path(DATOS, paste0("s2_", nombre, ".tif")))[[c("rojo", "verde", "azul")]]
  s <- project(s, "EPSG:3857", res = res * 1.03, method = "bilinear")
  s <- clamp(s / 0.3, 0, 1, values = TRUE)          # estirar contraste
  s <- s^(1 / 1.6)                                    # un poco más claro (gamma)
  a <- !is.na(s[[1]])
  s <- ifel(is.na(s), 0, s)
  img <- c(s * 255, a * 255)
  dir.create(file.path(RAIZ, "app", "www"), showWarnings = FALSE)
  f <- file.path(RAIZ, "app", "www", paste0("s2_", nombre, ".png"))
  png::writePNG(as.array(img) / 255, f)
  b <- as.vector(ext(project(rast(ext(s), crs = "EPSG:3857"), "EPSG:4326")))
  write.csv(data.frame(xmin = b[1], xmax = b[2], ymin = b[3], ymax = b[4]),
            file.path(APP, paste0("s2_", nombre, "_bounds.csv")), row.names = FALSE)
  message(sprintf("  s2_%s.png  %.1f MB", nombre, file.size(f) / 1e6))
}
rgb_png("actual")
rgb_png("base")
message("Listo.")
