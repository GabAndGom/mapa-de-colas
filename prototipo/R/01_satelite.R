# 01 · Imágenes Sentinel-2 SIN NUBES de la zona piloto
# - Une los cuadros (tiles) de Sentinel-2 que tocan la zona en una misma fecha.
# - Tapa nubes y sombras con la banda SCL.
# - Rellena los huecos con la siguiente fecha más reciente, hasta cubrir ~todo.
#   ("primer píxel limpio": lo más reciente posible en cada lugar)
# - "actual": época seca más reciente (2026) · "base": época seca 2019, para ver cambios.
# Gratis y sin cuenta (Earth Search / AWS Open Data).
# Uso: desde prototipo/  ->  ZONA=guanay Rscript R/01_satelite.R

source("R/00_config.R")
library(rstac)
tmp <- file.path(DATOS, "tmp_s2"); dir.create(tmp, showWarnings = FALSE)
# Memoria: la compu tiene 7,5 GB y comparte con la app, el navegador y RStudio.
# terra trabaja por bloques en disco y nunca usa más de ~1 GB de RAM.
terraOptions(memmax = 1, memfrac = 0.2, todisk = TRUE, tempdir = tmp, progress = 0)
file.remove(list.files(tmp, pattern = "^spat_", full.names = TRUE))   # restos de corridas cortadas

BANDAS <- c(azul = "blue", verde = "green", rojo = "red", nir = "nir", swir1 = "swir16", swir2 = "swir22")
MALOS <- c(0, 1, 3, 8, 9, 10)   # sin dato, saturado, sombra de nube, nubes, cirros

# Plantilla de 10 m en UTM 19S que cubre la zona (todas las fechas se llevan aquí)
z_utm <- zona_sf(CRS_UTM)
e <- ext(vect(z_utm))
plantilla <- rast(ext(floor(e[1] / 10) * 10, ceiling(e[2] / 10) * 10, floor(e[3] / 10) * 10, ceiling(e[4] / 10) * 10),
                  res = 10, crs = CRS_UTM)
message(sprintf("Zona %d × %d píxeles de 10 m", ncol(plantilla), nrow(plantilla)))

buscar <- function(desde, hasta, max_nubes = 60) {
  for (intento in 1:5) {   # el servidor a veces responde 502: reintentar
    r <- tryCatch(buscar1(desde, hasta, max_nubes), error = function(e) { message("  reintento (", conditionMessage(e), ")"); NULL })
    if (!is.null(r)) return(r)
    Sys.sleep(10 * intento)
  }
  stop("El catálogo de imágenes no responde")
}
buscar1 <- function(desde, hasta, max_nubes) {
  stac(STAC_URL) |>
    stac_search(collections = "sentinel-2-l2a", bbox = unname(ZONA),
                datetime = paste0(desde, "T00:00:00Z/", hasta, "T23:59:59Z"), limit = 100) |>   # 500 por página da error 502
    ext_query(`eo:cloud_cover` < max_nubes) |>
    post_request() |> items_fetch()
}

# Lee un asset recortado a la zona y llevado a la plantilla (10 m, UTM 19S)
leer <- function(url, metodo = "bilinear", res_pl = plantilla) {
  r <- rast(paste0("/vsicurl/", url))
  zz <- vect(zona_sf(crs(r)))
  r <- crop(r, zz)
  if (!same.crs(r, res_pl)) r <- project(r, res_pl, method = metodo) else r <- resample(r, res_pl, method = metodo)
  r
}

# Máscara de píxeles limpios para una fecha (mosaico de los tiles de esa fecha), a 60 m para que sea rápido
pl60 <- aggregate(plantilla, 6)
limpio_fecha <- function(items) {
  m <- lapply(items, function(it) leer(it$assets$scl$href, "near", pl60))
  scl <- if (length(m) > 1) do.call(mosaic, c(m, fun = "first")) else m[[1]]
  !(scl %in% MALOS) & !is.na(scl)
}

offset_de <- function(it) {
  pb <- suppressWarnings(as.numeric(it$properties$`s2:processing_baseline`))
  if (!is.na(pb) && pb >= 4) -1000 else 0
}

# Bandas de una fecha: mosaico de tiles, reflectancia 0–1, nubes en NA
bandas_fecha <- function(items) {
  por_tile <- lapply(items, function(it) {
    off <- offset_de(it)
    capas <- lapply(names(BANDAS), function(b) {
      r <- (leer(it$assets[[BANDAS[[b]]]]$href) + off) / 10000
      names(r) <- b; r
    })
    s <- clamp(rast(capas), 0, 1, values = TRUE)
    scl <- leer(it$assets$scl$href, "near")
    mask(s, scl, maskvalues = MALOS)
  })
  if (length(por_tile) > 1) do.call(mosaic, c(por_tile, fun = "first")) else por_tile[[1]]
}

# Elige las fechas MÁS DESPEJADAS (no solo las más recientes) hasta cubrir la zona.
# Así se usan pocas fechas, de época seca, y se gasta menos memoria y tiempo.
# Se puede retomar: cada fecha ya bajada queda guardada en tmp_s2/.
componer <- function(desde, hasta, nombre, objetivo = 0.97, max_fechas = 5, max_nubes_tile = 50) {
  if (file.exists(file.path(DATOS, paste0("s2_", nombre, ".tif"))) && Sys.getenv("REHACER") == "") {
    message(nombre, ": ya existe (REHACER=1 para volver a bajar)"); return(invisible())
  }
  it <- buscar(desde, hasta, max_nubes_tile)$features
  fechas <- substr(sapply(it, function(x) x$properties$datetime), 1, 10)
  clave <- paste(fechas, sapply(it, function(x) x$properties$`grid:code`))
  it <- it[!duplicated(clave)]; fechas <- fechas[!duplicated(clave)]
  uf <- sort(unique(fechas), decreasing = TRUE)
  message(sprintf("%s: %d escenas en %d fechas. Midiendo nubes en la zona...", nombre, length(it), length(uf)))

  # 1. Máscara de píxeles limpios de cada fecha (a 60 m: liviano), guardada para retomar
  f_masc <- file.path(tmp, paste0(nombre, "_mascaras.rds"))
  masc <- if (file.exists(f_masc)) readRDS(f_masc) else list()
  for (f in uf) {
    if (!is.null(masc[[f]])) next
    m <- tryCatch(limpio_fecha(it[fechas == f]), error = function(e) NULL)
    masc[[f]] <- if (is.null(m)) NA else wrap(m)
    saveRDS(masc, f_masc)
  }
  masc <- masc[!sapply(masc, function(x) identical(x, NA))]
  frac <- sapply(names(masc), function(f) global(unwrap(masc[[f]]), "mean", na.rm = TRUE)[1, 1])
  orden <- names(sort(frac, decreasing = TRUE))
  message("  más despejadas: ", paste(sprintf("%s (%.0f%%)", head(orden, 6), 100 * frac[head(orden, 6)]), collapse = ", "))

  # 2. Elegir fechas: la más despejada primero; luego las que más huecos llenan
  usadas <- character(0); cubierto <- NULL
  while (length(usadas) < max_fechas) {
    cand <- setdiff(orden, usadas)
    if (!length(cand)) break
    ganan <- sapply(cand, function(f) {
      m <- unwrap(masc[[f]]); if (!is.null(cubierto)) m <- m & !cubierto
      global(m, "mean", na.rm = TRUE)[1, 1] })
    if (max(ganan, na.rm = TRUE) < 0.02) break
    f <- cand[which.max(ganan)]
    usadas <- c(usadas, f)
    cubierto <- if (is.null(cubierto)) unwrap(masc[[f]]) else (cubierto | unwrap(masc[[f]]))
    cob <- global(cubierto, "mean", na.rm = TRUE)[1, 1]
    message(sprintf("  + %s  aporta %.1f %% · cobertura %.1f %%", f, 100 * max(ganan, na.rm = TRUE), 100 * cob))
    if (cob >= objetivo) break
  }

  # 3. Bajar bandas de esas fechas (o reutilizarlas) y combinar: gana la fecha más despejada
  res <- NULL
  for (f in usadas) {
    ft <- file.path(tmp, paste0(nombre, "_", f, ".tif"))
    if (!file.exists(ft)) {
      message("  bajando bandas ", f, "...")
      parcial <- paste0(ft, ".part.tif")
      writeRaster(bandas_fecha(it[fechas == f]), parcial, overwrite = TRUE)
      file.rename(parcial, ft)
      file.remove(list.files(tmp, pattern = "^spat_", full.names = TRUE))
    } else message("  reutilizo ", basename(ft))
    b <- rast(ft)
    res <- if (is.null(res)) b else writeRaster(cover(res, b), file.path(tmp, paste0(nombre, "_acum_", f, ".tif")), overwrite = TRUE)
  }
  destino <- file.path(DATOS, paste0("s2_", nombre, ".tif"))
  writeRaster(res, destino, overwrite = TRUE, datatype = "FLT4S", names = names(BANDAS),
              gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))
  meta <- data.frame(nombre = nombre, fecha = max(usadas), fecha_min = min(usadas), n_fechas = length(usadas),
                     fechas = paste(sort(usadas, decreasing = TRUE), collapse = " "), cobertura = round(100 * cob, 1),
                     id = paste(unique(sapply(it[fechas %in% usadas], `[[`, "id")), collapse = " "))
  write.csv(meta, file.path(DATOS, paste0("s2_", nombre, "_meta.csv")), row.names = FALSE)
  print(meta[, 1:6])
  file.remove(list.files(tmp, pattern = paste0("^", nombre, "_acum_"), full.names = TRUE))
}

hoy <- format(Sys.Date(), "%Y-%m-%d")
componer("2026-05-01", hoy, "actual")      # temporada 2026 (la seca da las más despejadas)
componer("2019-05-01", "2019-10-31", "base")
unlink(tmp, recursive = TRUE)   # solo si todo salió bien
message("Listo.")
