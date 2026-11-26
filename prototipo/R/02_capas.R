# 02 · Capas de contexto para la zona piloto
# - Ríos y quebradas, lagunas, comunidades, minas mapeadas: OpenStreetMap (Overpass)
# - Relieve y pendiente: Copernicus DEM GLO-30 (30 m, AWS Open Data)
# Uso: desde prototipo/  ->  Rscript R/02_capas.R

source("R/00_config.R")
library(osmdata)

bb <- unname(ZONA)
# Una sola consulta a Overpass (descarga directa con reintentos), luego se lee con osmdata
f_osm <- file.path(DATOS, "zona.osm")
if (!file.exists(f_osm) || file.size(f_osm) < 1000) {
  caja <- sprintf("(%f,%f,%f,%f)", bb[2], bb[1], bb[4], bb[3])
  q <- paste0('[out:xml][timeout:300];(',
              'way["waterway"~"^(river|stream)$"]', caja, ';',
              'nwr["natural"="water"]', caja, ';',
              'node["place"~"^(town|village|hamlet|isolated_dwelling)$"]', caja, ';',
              'nwr["landuse"="quarry"]', caja, ';',
              'nwr["industrial"="mine"]', caja, ';',
              ');(._;>;);out body;')
  for (srv in c("https://overpass-api.de/api/interpreter",
                "https://overpass.kumi.systems/api/interpreter")) {
    ok <- system2("curl", c("-s", "-f", "--retry", "3", "-A", "hackathon-prototype/1.0",
                            "--data-urlencode", shQuote(paste0("data=", q)), srv,
                            "-o", shQuote(f_osm))) == 0
    if (ok && file.size(f_osm) > 1000) break
  }
}
message("OSM: ", round(file.size(f_osm) / 1e6, 1), " MB")

todo <- osmdata_sf(opq(bbox = bb), doc = f_osm)
col <- function(x, k) if (!is.null(x) && k %in% names(x)) x[[k]] else rep(NA, if (is.null(x)) 0 else nrow(x))

# Deja solo las columnas pedidas (crea las que falten) para poder unir capas
sel <- function(x, cols = c("osm_id", "name")) {
  if (is.null(x) || !nrow(x)) return(NULL)
  for (c in setdiff(cols, names(x))) x[[c]] <- NA_character_
  x <- x[, cols]
  st_geometry(x) <- "geometry"
  x
}

guardar <- function(x, nombre) {
  f <- file.path(DATOS, paste0(nombre, ".geojson"))
  if (file.exists(f)) file.remove(f)
  st_write(x, f, quiet = TRUE)
  message(sprintf("  %-12s %4d elementos -> %s", nombre, nrow(x), basename(f)))
}

L <- todo$osm_lines; P <- todo$osm_polygons; M <- todo$osm_multipolygons; N <- todo$osm_points

message("Ríos y quebradas...")
rios <- sel(L[col(L, "waterway") %in% c("river", "stream"), ], c("osm_id", "name", "waterway"))
guardar(rios, "rios")

message("Lagunas...")
mp <- sel(M[col(M, "natural") %in% "water", ])
lag <- rbind(sel(P[col(P, "natural") %in% "water", ]),
             if (!is.null(mp)) suppressWarnings(st_cast(mp, "POLYGON")))
guardar(st_make_valid(lag), "lagunas")

message("Comunidades...")
com <- sel(N[col(N, "place") %in% c("town", "village", "hamlet", "isolated_dwelling"), ],
           c("osm_id", "name", "place"))
guardar(com, "comunidades")

message("Minas mapeadas...")
es_mina <- function(x) col(x, "landuse") %in% "quarry" | col(x, "industrial") %in% "mine"
minas <- sel(P[es_mina(P), ], c("osm_id", "name"))
minas <- st_make_valid(minas[!duplicated(minas$osm_id), ])
minas$area_m2 <- round(as.numeric(st_area(minas)))
guardar(minas, "minas_osm")

message("Relieve (Copernicus DEM 30 m)...")
# Tiles Copernicus de 1°×1° que tocan la zona (nombre = esquina sur-oeste; S16 = de -16 a -15)
lats <- seq(floor(ZONA[["ymin"]]), floor(ZONA[["ymax"]] - 1e-9))
lons <- seq(floor(ZONA[["xmin"]]), floor(ZONA[["xmax"]] - 1e-9))
g <- expand.grid(la = lats, lo = lons)
tiles <- sprintf("S%02d_00_W%03d_00", -g$la, -g$lo)
message("  tiles DEM: ", paste(tiles, collapse = ", "))
url <- sprintf("/vsicurl/https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_%s_DEM/Copernicus_DSM_COG_10_%s_DEM.tif", tiles, tiles)
z <- vect(zona_sf(4326))
dem <- lapply(url, function(u) tryCatch(crop(rast(u), z), error = function(e) NULL))
dem <- Filter(Negate(is.null), dem)
dem <- if (length(dem) > 1) do.call(merge, dem) else dem[[1]]   # una zona puede caer en un solo tile
dem <- project(dem, CRS_UTM, res = 30, method = "bilinear")
names(dem) <- "altura"
pend <- terrain(dem, "slope", unit = "degrees")
writeRaster(c(dem, pend), file.path(DATOS, "relieve.tif"), overwrite = TRUE,
            gdal = c("COMPRESS=DEFLATE", "PREDICTOR=3"))
message("  relieve.tif  altura ", paste(round(global(dem, range, na.rm = TRUE)), collapse = "–"), " m")
message("Listo.")
