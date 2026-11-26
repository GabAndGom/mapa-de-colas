# 06 · Exporta TODAS las zonas procesadas para la versión web (carpeta web/)
# R hace el análisis; la web solo muestra. Los parámetros de la calculadora
# salen de calculadora.R para que R y la web usen los mismos números.
# Uso: desde prototipo/  ->  Rscript R/06_exportar_web.R

source("R/00_config.R")
source("R/calculadora.R")
library(jsonlite)
sf_use_s2(FALSE)

WEB <- file.path(RAIZ, "web")
dir.create(file.path(WEB, "img"), showWarnings = FALSE, recursive = TRUE)
utm <- function(x) st_transform(x, CRS_UTM)

lit_todo <- read.csv(file.path(DATOS_COMUN, "sitios_literatura.csv"))
lit_ub <- lit_todo[!is.na(lit_todo$lat), ]

escribir_geo <- function(x, f) {
  if (file.exists(f)) file.remove(f)
  st_write(st_transform(x, 4326), f, quiet = TRUE, layer_options = c("COORDINATE_PRECISION=5", "RFC7946=YES"))
  message(sprintf("    %-24s %5.0f KB", basename(f), file.size(f) / 1024))
}

rgb_webp <- function(tif, destino, res = 30) {
  s <- rast(tif)[[1:3]]; names(s) <- c("azul", "verde", "rojo")
  s <- s[[c("rojo", "verde", "azul")]]
  s <- project(s, "EPSG:3857", res = res * 1.03, method = "bilinear")
  s <- clamp(s / 0.3, 0, 1, values = TRUE)^(1 / 1.6)
  a <- !is.na(s[[1]])
  s <- ifel(is.na(s), 0, s)
  png_tmp <- tempfile(fileext = ".png")
  png::writePNG(as.array(c(s, a)), png_tmp)
  ok <- system2("convert", c(shQuote(png_tmp), "-quality", "78", "-define", "webp:alpha-quality=50", shQuote(destino))) == 0
  if (!ok) stop("Falta ImageMagick (convert) para crear ", destino)
  b <- as.vector(ext(project(rast(ext(s), crs = "EPSG:3857"), "EPSG:4326")))
  message(sprintf("    %-24s %5.0f KB", basename(destino), file.size(destino) / 1024))
  list(xmin = b[1], xmax = b[2], ymin = b[3], ymax = b[4])
}

# historia_mapbiomas() está en R/calculadora.R
FOCO_AIRE_M <- 1000; FOCO_RIO_M <- 100; FOCO_RIO_HA <- 5
mb_res <- if (file.exists(file.path(DATOS_COMUN, "mapbiomas_resumen.json")))
  jsonlite::fromJSON(file.path(DATOS_COMUN, "mapbiomas_resumen.json")) else NULL

indice <- list()
for (zid in names(ZONAS)) {
  zd <- file.path(DATOS_COMUN, zid)
  if (!file.exists(file.path(zd, "sitios.geojson"))) { message("Zona ", zid, ": sin procesar, se omite"); next }
  zz <- ZONAS[[zid]]
  message("Zona ", zz$nombre)
  out <- file.path(WEB, "datos", zid); dir.create(out, showWarnings = FALSE, recursive = TRUE)
  rd <- function(n) st_read(file.path(zd, n), quiet = TRUE)

  s <- rd("sitios.geojson")
  mbz <- historia_mapbiomas(file.path(zd, "mapbiomas.csv"))
  if (!is.null(mbz)) {
    s <- merge(s, mbz, by = "id", all.x = TRUE, sort = FALSE)
    s <- s[order(s$ranking), ]
  }
  # Focos probables de emisión de mercurio HOY (lo que dijeron los especialistas, 25-nov-2026):
  #   aire: minería activa (nueva o reexplotada según MapBiomas) a 1 km o menos de una comunidad,
  #         donde es probable que se queme amalgama y el vapor llegue a la gente;
  #   río:  cola vieja (pasivo o reexplotada) de 5 ha o más pegada al río (≤ 100 m), que la lluvia lava.
  s$foco <- NA_character_
  if (!is.null(mbz)) {
    aire <- s$mb_estado %in% c("Nueva", "Reexplotación") & s$dist_comunidad_m <= FOCO_AIRE_M
    rio  <- s$mb_estado %in% c("Pasivo probable", "Reexplotación") & s$area_m2 >= FOCO_RIO_HA * 1e4 & s$dist_rio_m <= FOCO_RIO_M
    s$foco[aire & rio] <- "aire y río"; s$foco[aire & !rio] <- "aire"; s$foco[!aire & rio] <- "río"
  }
  cols <- c("id", "ranking", "nombre", "nivel", "puntaje", "area_m2", "dist_rio_m", "dist_comunidad_m",
            "comunidad_cercana", "n_pozas_turbias", "frac_cambio", "pendiente", "altura_m", "hg_publicado",
            "matriz_hg", "fuente_hg", "anio_dato", "en_mina_osm", "dist_evidencia_km", "evidencia",
            "mb_desde", "mb_estado", "mb_clase", "mb_frac_2025", "sobre_rojo", "foco")
  s_utm <- utm(s)
  escribir_geo(st_transform(st_simplify(s_utm, dTolerance = 12, preserveTopology = TRUE), 4326)[, intersect(cols, names(s))],
               file.path(out, "sitios.geojson"))

  pz <- utm(rd("pozas_turbias.geojson"))
  pz <- pz[lengths(st_is_within_distance(pz, s_utm, 100)) > 0, ]
  escribir_geo(st_simplify(pz, dTolerance = 8, preserveTopology = TRUE)[, "area_m2"], file.path(out, "pozas_turbias.geojson"))
  m <- rd("minas_osm.geojson"); escribir_geo(m[, "name"], file.path(out, "minas_osm.geojson"))
  r <- utm(rd("rios.geojson")); escribir_geo(st_simplify(r, dTolerance = 15)[, "name"], file.path(out, "rios.geojson"))
  com <- rd("comunidades.geojson"); escribir_geo(com[, "name"], file.path(out, "comunidades.geojson"))
  f_amw_geo <- file.path(out, "amw.geojson")
  if (file.exists(file.path(zd, "amw.geojson"))) {
    a <- utm(rd("amw.geojson")); a$fuente <- "AMW"
    escribir_geo(st_simplify(a, dTolerance = 15)[, "fuente"], f_amw_geo)
  } else if (file.exists(f_amw_geo)) file.remove(f_amw_geo)

  # Evidencia en personas o peces de la misma cuenca (puede estar fuera del recuadro: río abajo)
  ev <- read.csv(file.path(DATOS_COMUN, "evidencia_hg.csv"))
  ev <- ev[!is.na(ev$lat) & !is.na(zz$cuenca) & ev$cuenca == zz$cuenca, ]
  write_json(ev, file.path(out, "evidencia.json"), digits = 6, na = "null")
  # Umbrales de lluvia (R/09_lluvia_umbrales.py) para la alerta
  if (file.exists(file.path(zd, "lluvia.json"))) file.copy(file.path(zd, "lluvia.json"), file.path(out, "lluvia.json"), overwrite = TRUE)

  # Playas de río descartadas por el filtro de cauce
  f_pl <- file.path(zd, "playas_descartadas.geojson"); playas <- NULL
  if (isTRUE(zz$filtro_cauce) && file.exists(f_pl)) {
    pl <- utm(rd("playas_descartadas.geojson"))
    playas <- list(n = nrow(pl), ha = round(sum(pl$area_m2) / 1e4))
    escribir_geo(st_simplify(pl, dTolerance = 12, preserveTopology = TRUE)[, "area_m2"], file.path(out, "playas.geojson"))
  }

  # Mercurio publicado dentro de la zona
  bb <- zz$bbox
  lit_z <- lit_ub[lit_ub$lon >= bb[["xmin"]] & lit_ub$lon <= bb[["xmax"]] & lit_ub$lat >= bb[["ymin"]] & lit_ub$lat <= bb[["ymax"]], ]
  write_json(lit_z, file.path(out, "literatura.json"), digits = 6, na = "null")

  # Validación
  val <- list(minas_detectadas = sum(lengths(st_intersects(utm(m), s_utm)) > 0), minas_total = nrow(m))
  if (nrow(lit_z)) {
    lsf <- utm(st_as_sf(lit_z, coords = c("lon", "lat"), crs = 4326))
    val$lit_detectadas <- sum(lengths(st_is_within_distance(lsf, s_utm, 3000)) > 0); val$lit_total <- nrow(lit_z)
  }
  f_amw <- file.path(zd, "validacion_amw.json")
  if (file.exists(f_amw)) val$amw <- fromJSON(f_amw)

  # Imágenes
  ma <- read.csv(file.path(zd, "s2_actual_meta.csv")); mb <- read.csv(file.path(zd, "s2_base_meta.csv"))
  ba <- rgb_webp(file.path(zd, "s2_actual.tif"), file.path(WEB, "img", paste0(zid, "_s2_actual.webp")))
  bb2 <- rgb_webp(file.path(zd, "s2_base.tif"), file.path(WEB, "img", paste0(zid, "_s2_base.webp")))

  indice[[zid]] <- list(
    id = zid, nombre = zz$nombre, sub = zz$sub, paisaje = zz$paisaje, bbox = as.list(zz$bbox),
    imagen_actual = list(fecha = ma$fecha, fecha_min = if (is.null(ma$fecha_min)) ma$fecha else ma$fecha_min,
                         n_fechas = if (is.null(ma$n_fechas)) 1 else ma$n_fechas, id = ma$id),
    imagen_base = list(fecha = mb$fecha, fecha_min = if (is.null(mb$fecha_min)) mb$fecha else mb$fecha_min,
                       n_fechas = if (is.null(mb$n_fechas)) 1 else mb$n_fechas, id = mb$id),
    bounds_actual = ba, bounds_base = bb2,
    tiene_amw = file.exists(file.path(out, "amw.geojson")),
    requiere_cambio = isTRUE(zz$requiere_cambio), pend_max = zz$pend_max,
    filtro_cauce = isTRUE(zz$filtro_cauce), cuenca = if (is.null(zz$cuenca) || is.na(zz$cuenca)) NULL else zz$cuenca,
    playas_descartadas = playas,
    tiene_lluvia = file.exists(file.path(zd, "lluvia.json")),
    resumen = list(sitios = nrow(s), ha = round(sum(s$area_m2) / 1e4), alta = sum(s$nivel == "Alta"),
                   focos = sum(!is.na(s$foco)), comunidades_cerca_alta = length(unique(s$comunidad_cercana[s$nivel == "Alta" & s$dist_comunidad_m <= 3000]))),
    mapbiomas = if (is.null(mbz) || is.null(mb_res$zonas[[zid]])) NULL else c(
      mb_res$zonas[[zid]],
      list(coinciden = sum(s$mb_estado != "Sin minería en MapBiomas", na.rm = TRUE),
           estados = as.list(table(s$mb_estado)))),
    validacion = val
  )
}

cfg <- list(pesos = as.list(PESOS), hg_umbral = lapply(HG_UMBRAL, as.list), historia = as.list(HISTORIA), limites = as.list(LIMITES),
            colores = as.list(COLORES_NIVEL), zonas = unname(indice), cauce_buffer_m = CAUCE_BUFFER_M,
            generado = format(Sys.time(), "%Y-%m-%d %H:%M"))
write_json(cfg, file.path(WEB, "datos", "config.json"), auto_unbox = TRUE, digits = 8, pretty = TRUE)

# Limpiar archivos de la versión de una sola zona
viejos <- file.path(WEB, c(file.path("datos", c("sitios.geojson", "pozas_turbias.geojson", "minas_osm.geojson",
                                                 "rios.geojson", "comunidades.geojson", "literatura.json")),
                           file.path("img", c("s2_actual.webp", "s2_base.webp"))))
file.remove(viejos[file.exists(viejos)])
message("Listo: ", WEB, " (", length(indice), " zonas)")
