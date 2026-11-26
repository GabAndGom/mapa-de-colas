# Calculadoras de PRIORIDAD (riesgo) y VALOR de una cola / sitio minero
# La usan los scripts y la app Shiny.
# Pesos y límites: propuesta v2 para revisión de Sol (ver investigacion/riesgo_v2.md)

# ---------- Parámetros ----------
# Propuesta v2 (26-nov-2026), para revisión de Sol. Fuentes y razones en investigacion/riesgo_v2.md
PESOS <- c(mercurio = 0.25, tamano = 0.15, rio = 0.15, comunidad = 0.20,
           pendiente = 0.05, historia = 0.10, evidencia = 0.10)

# Umbrales de Hg (mg/kg) por tipo de muestra: verde = valor de fondo / sin efecto, rojo = efecto probable o riesgo
#  sedimento: TEL 0.17 y PEL 0.486 (guías canadienses CCME de sedimento de agua dulce)
#  suelo y cola: 0.3 (valor de referencia de Holanda, usado por Acosta et al. 2021) y 23 (criterio de
#                contacto directo citado por Eckley et al. 2019)
#  vegetación: 0.1 y 1 (provisional, sin fuente: no se usa en los sitios detectados)
HG_UMBRAL <- list(sedimento = c(verde = 0.17, rojo = 0.486), suelo = c(verde = 0.3, rojo = 23),
                  cola = c(verde = 0.3, rojo = 23), vegetacion = c(verde = 0.1, rojo = 1))

LIMITES <- c(media = 50, alta = 65)   # puntaje 0-100: con esto ~1 de cada 4 sitios es "Alta"

acotar <- function(x, a = 0, b = 1) pmin(pmax(x, a), b)

# ---------- Sub-puntajes (0 = nada preocupante, 1 = muy preocupante) ----------
# Mercurio, en escala logarítmica entre los umbrales: verde o menos -> 0 · rojo -> 0.7 · 10×rojo -> 1
#   Sin dato -> 0.5 (no sabemos: justamente hay que ir a medir)
p_mercurio <- function(hg, matriz = "cola") {
  m <- ifelse(matriz %in% names(HG_UMBRAL), matriz, "cola")
  g <- sapply(m, function(k) HG_UMBRAL[[k]][["verde"]]); r <- sapply(m, function(k) HG_UMBRAL[[k]][["rojo"]])
  x <- log10(pmax(hg, 1e-6))
  v <- ifelse(x <= log10(r), 0.7 * (x - log10(g)) / (log10(r) - log10(g)), 0.7 + 0.3 * (x - log10(r)))
  ifelse(is.na(hg), 0.5, acotar(v))
}
p_tamano     <- function(area_m2) acotar(log10(pmax(area_m2, 1) / 100) / 3)   # 100 m² -> 0 · 10 ha -> 1
p_rio        <- function(d_m) acotar(1 - d_m / 1000)       # pegado al río -> 1 · ≥ 1 km -> 0 (la cola drena directo)
p_comunidad  <- function(d_m) acotar(1 - d_m / 3000)       # en la comunidad -> 1 · ≥ 3 km -> 0 (vapor y polvo cercanos)
p_pendiente  <- function(grados) acotar(grados / 30)       # más pendiente, más fácil que la lluvia la lave al río

# Historia minera (MapBiomas 1985-2025): una cola que se reexplota remueve el mercurio guardado;
# un pasivo sigue soltando mercurio por décadas (Eckley et al. 2019).
HISTORIA <- c("Reexplotación" = 1, "Pasivo probable" = 0.7, "Nueva" = 0.6, "Sin minería en MapBiomas" = 0.4)
p_historia <- function(estado) { v <- unname(HISTORIA[estado]); ifelse(is.na(v), 0.5, v) }

# Evidencia en personas o peces RÍO ABAJO (cabello, pescado: datos/evidencia_hg.csv)
#   Distancia (km) a la comunidad con mercurio documentado más cercana EN LA MISMA CUENCA.
#   ≤ 20 km -> 1 · baja en línea recta hasta 0.6 a 200 km o más.
#   Sin dato en la cuenca -> 0.5 (no sabemos; NO es "no hay riesgo").
p_evidencia <- function(d_km) {
  ifelse(is.na(d_km), 0.5, 1 - 0.4 * acotar((d_km - 20) / 180))
}

prioridad <- function(hg = NA, matriz = "cola", area_m2, dist_rio_m, dist_comunidad_m,
                      pendiente = 5, mb_estado = NA, dist_evidencia_km = NA, pesos = PESOS) {
  sub <- cbind(
    mercurio   = p_mercurio(hg, matriz),
    tamano     = p_tamano(area_m2),
    rio        = p_rio(dist_rio_m),
    comunidad  = p_comunidad(dist_comunidad_m),
    pendiente  = p_pendiente(pendiente),
    historia   = p_historia(mb_estado),
    evidencia  = p_evidencia(dist_evidencia_km)
  )
  pesos <- pesos[colnames(sub)] / sum(pesos)
  puntaje <- round(100 * as.vector(sub %*% pesos))
  nivel <- as.character(cut(puntaje, c(-Inf, LIMITES["media"], LIMITES["alta"], Inf),
                            labels = c("Baja", "Media", "Alta"), right = FALSE))
  # Regla: mercurio MEDIDO sobre el umbral rojo -> Alta, aunque el sitio esté lejos del río o del pueblo
  m <- ifelse(matriz %in% names(HG_UMBRAL), matriz, "cola")
  rojo <- sapply(rep_len(m, length(puntaje)), function(k) HG_UMBRAL[[k]][["rojo"]])
  sobre_rojo <- !is.na(hg) & hg >= rojo
  nivel[sobre_rojo] <- "Alta"
  data.frame(puntaje = puntaje, nivel = nivel, sobre_rojo = sobre_rojo, round(sub, 2))
}

# ---------- Historia minera según MapBiomas Bolivia (colección 4, 1985-2025) ----------
# mapbiomas.csv lo escribe R/08_mapbiomas.py: fracción del sitio marcada Minería (clase 30) cada año.
#   mb_desde  = primer año con al menos 10 % del sitio en Minería
#   Nueva            = minería que empieza en 2019 o después
#   Reexplotación    = minería anterior a 2019 que vuelve a crecer (≥ 10 % del sitio más que su máximo antes de 2019)
#   Pasivo probable  = minería anterior a 2019 que no volvió a crecer (abandonada o estable)
#   Sin minería en MapBiomas = MapBiomas nunca lo marca como minería (minería chica o un falso positivo)
MB_UMBRAL <- 0.1; MB_CORTE <- 2019
historia_mapbiomas <- function(f) {
  if (!file.exists(f)) return(NULL)
  m <- read.csv(f)
  yc <- grep("^m[0-9]{4}$", names(m), value = TRUE); anios <- as.integer(sub("m", "", yc))
  ult <- yc[length(yc)]
  est <- t(apply(as.matrix(m[, yc]), 1, function(v) {
    p <- which(v >= MB_UMBRAL)[1]
    if (is.na(p)) return(c(NA, "Sin minería en MapBiomas"))
    desde <- anios[p]
    if (desde >= MB_CORTE) return(c(desde, "Nueva"))
    antes <- max(v[p:which(anios == MB_CORTE - 1)])
    c(desde, if (v[length(v)] - antes >= MB_UMBRAL) "Reexplotación" else "Pasivo probable")
  }))
  data.frame(id = m$id, mb_desde = as.integer(est[, 1]), mb_estado = est[, 2],
             mb_clase = suppressWarnings(as.integer(m$clase_ult)), mb_frac_2025 = round(m[[ult]], 2))
}

# ---------- Valor: cuánto material, oro y mercurio guarda la cola ----------
# toneladas = área × espesor × densidad
# oro recuperable (g) = toneladas × ley (g/t) × recuperación
# mercurio contenido (kg) = toneladas × Hg (mg/kg) / 1000
valor <- function(area_m2, espesor_m = 2, densidad_t_m3 = 1.6, ley_au_g_t = 5,
                  recuperacion = 0.5, hg_mg_kg = NA, precio_usd_oz = 4000) {
  t <- area_m2 * espesor_m * densidad_t_m3
  oro_g <- t * ley_au_g_t * recuperacion
  data.frame(
    toneladas = round(t),
    oro_recuperable_kg = round(oro_g / 1000, 2),
    valor_oro_usd = round(oro_g / 31.1035 * precio_usd_oz),
    mercurio_kg = ifelse(is.na(hg_mg_kg), NA, round(t * hg_mg_kg / 1000, 1))
  )
}

# Paleta apta para daltonismo (ColorBrewer RdYlBu): se distinguen por tono Y por claridad
COLORES_NIVEL <- c(Baja = "#4575b4", Media = "#f6a04d", Alta = "#c62f2f")
