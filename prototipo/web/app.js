// Mapa de Colas · Apolobamba: versión web estática
// Los datos los genera R (prototipo/R/01..06). Esta página solo los muestra.
"use strict";

const $ = (s, el = document) => el.querySelector(s);
const $$ = (s, el = document) => [...el.querySelectorAll(s)];
const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
const fmt = (x, d = 0) => (x === null || x === undefined || Number.isNaN(x)) ? "–"
  : Number(x).toLocaleString("de-DE", { minimumFractionDigits: d, maximumFractionDigits: d });
const ha = (m2, d = 1) => fmt(m2 / 1e4, d);
const MESES = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"];
const fechaEs = (f) => { const [y, m, d] = String(f).split("-").map(Number); return `${d} ${MESES[m - 1]} ${y}`; };
const movReducido = matchMedia("(prefers-reduced-motion: reduce)").matches;
const esCelular = () => matchMedia("(max-width: 760px)").matches;

const NOMBRES_F = {
  mercurio: "Mercurio", tamano: "Tamaño del sitio", rio: "Cercanía al río",
  comunidad: "Cercanía a la comunidad", pendiente: "Pendiente", historia: "Historia minera (MapBiomas)",
  evidencia: "Mercurio en gente o peces río abajo",
};
const TRAZO = { Alta: null, Media: "7 4", Baja: "2 4" }; // forma además del color

let CFG, ZC, SITIOS, POR_ID = {}, mapa, capaSitios, capaSel, controlCapas, capasZona = [];
const estado = { niveles: new Set(["Alta", "Media", "Baja"]), areaMin: 0, sel: null, historia: "" };
// MapBiomas Bolivia, colección 4: nombres de las clases que aparecen en nuestras zonas
const MB_CLASE = { 3: "Bosque", 4: "Bosque abierto", 6: "Bosque inundable", 11: "Herbazal inundable", 12: "Herbazal/arbustal",
  13: "Otra formación natural", 15: "Pastura", 21: "Mosaico de usos", 23: "Playa o banco de arena", 24: "Infraestructura urbana",
  25: "Otra área antrópica sin vegetación", 29: "Afloramiento rocoso", 30: "Minería", 33: "Río, lago", 34: "Glaciar",
  66: "Matorral", 68: "Otra área natural sin vegetación", 72: "Otros cultivos", 81: "Pajonal y arbustal andino",
  82: "Pajonal andino inundable" };
const MB_REVISAR = new Set([15, 21, 24, 72]); // agrícola o urbano: posible falso positivo
function historiaTxt(s) {
  if (!s.mb_estado) return "–";
  if (s.mb_estado === "Sin minería en MapBiomas")
    return `MapBiomas no lo marca como minería${s.mb_clase ? ` (lo ve como ${MB_CLASE[s.mb_clase] || "clase " + s.mb_clase})` : ""}`;
  const desde = s.mb_desde <= 1985 ? "1985 o antes" : s.mb_desde;
  const d = { "Nueva": `minería nueva, desde ${desde}`, "Reexplotación": `minado desde ${desde} y volvió a crecer después de 2019`,
    "Pasivo probable": `minado desde ${desde}, sin crecimiento después de 2019` }[s.mb_estado];
  return `<b>${esc(s.mb_estado)}</b>: ${d}`;
}

// ---------------------------------------------------------------- utilidades de UI
function badge(nivel) {
  return `<span class="nivel nivel-${nivel.toLowerCase()}">${nivel}</span>`;
}
function anillo(p, nivel, tam) {
  const col = CFG.colores[nivel];
  return `<div class="anillo" role="img" aria-label="Puntaje ${p} de 100, prioridad ${nivel}"
    style="width:${tam}px;height:${tam}px;background:conic-gradient(${col} ${p}%, #e8ebef 0)">
    <div class="anillo-in"><span class="anillo-num" style="color:${nivel === "Media" ? "#9a5a00" : col};font-size:${tam * 0.3}px">${p}</span>
    <span class="anillo-sub">de 100</span></div></div>`;
}
function barras(r) {
  const total = Object.values(r.pesos).reduce((a, b) => a + b, 0) || 1;
  return Object.keys(NOMBRES_F).map((k) => {
    const w = r.pesos[k] / total, aporte = 100 * r.sub[k] * w;
    return `<div class="fac"><div class="fac-l"><span>${NOMBRES_F[k]}</span>
      <span class="fac-v">${fmt(aporte)} de ${fmt(100 * w)} pts</span></div>
      <div class="fac-bg" aria-hidden="true"><div class="fac-bar" style="width:${(100 * r.sub[k]).toFixed(0)}%"></div></div></div>`;
  }).join("");
}
function prioridadSitio(s) {
  return Calc.prioridad({
    hg: s.hg_publicado, matriz: s.matriz_hg || "cola", area: s.area_m2, rio: s.dist_rio_m,
    comunidad: s.dist_comunidad_m, pendiente: s.pendiente, historia: s.mb_estado, ev: s.dist_evidencia_km,
  });
}
function swatch(nivel) {
  const d = TRAZO[nivel] ? `stroke-dasharray="${TRAZO[nivel]}"` : "";
  return `<svg width="26" height="14" aria-hidden="true"><rect x="1.5" y="1.5" width="23" height="11" rx="2"
    fill="${CFG.colores[nivel]}" fill-opacity=".45" stroke="${CFG.colores[nivel]}" stroke-width="2.2" ${d}/></svg>`;
}

// ---------------------------------------------------------------- navegación
const VISTAS = ["mapa", "ranking", "calculadora", "metodo"];
function mostrarVista() {
  const v = VISTAS.includes(location.hash.slice(1)) ? location.hash.slice(1) : "mapa";
  VISTAS.forEach((n) => { $(`#v-${n}`).hidden = n !== v; });
  $$(".pestanas a").forEach((a) => { if (a.dataset.vista === v) a.setAttribute("aria-current", "page"); else a.removeAttribute("aria-current"); });
  document.title = { mapa: "Mapa", ranking: "Ranking", calculadora: "Calculadora", metodo: "Método" }[v] + " · Mapa de Colas";
  if (v === "mapa" && mapa) setTimeout(() => { mapa.invalidateSize(); if (mapa.getZoom() === undefined || mapa.getZoom() > 17) encuadrar(); }, 0);
}
window.addEventListener("hashchange", () => { mostrarVista(); $("#principal").focus({ preventScroll: true }); });

// ---------------------------------------------------------------- mapa
function estiloSitio(f) {
  const n = f.properties.nivel, sel = f.properties.id === estado.sel;
  return { color: sel ? "#ffffff" : CFG.colores[n], weight: sel ? 3.5 : 2, opacity: 1, fillColor: CFG.colores[n],
           fillOpacity: sel ? 0.55 : 0.35, dashArray: sel ? null : TRAZO[n] };
}
function filtrados() {
  return SITIOS.features.filter((f) => estado.niveles.has(f.properties.nivel) && f.properties.area_m2 >= estado.areaMin * 1e4 &&
    (!estado.historia || f.properties.mb_estado === estado.historia) && (!estado.soloFocos || f.properties.foco));
}
function dibujarSitios() {
  const fs = filtrados();
  capaSitios.clearLayers();
  capaSitios.addData({ type: "FeatureCollection", features: fs });
  const p = fs.map((f) => f.properties);
  $("#k-sitios").textContent = fmt(p.length);
  $("#k-ha").textContent = ha(p.reduce((a, s) => a + s.area_m2, 0), 0);
  $("#k-alta").textContent = fmt(p.filter((s) => s.nivel === "Alta").length);
  $("#k-focos").textContent = fmt(p.filter((s) => s.foco).length);
  $("#k-com").textContent = fmt(new Set(p.filter((s) => s.nivel === "Alta" && s.dist_comunidad_m <= 3000).map((s) => s.comunidad_cercana)).size);
  const top = [...p].sort((a, b) => a.ranking - b.ranking).slice(0, 5);
  $("#top5").innerHTML = top.map((s) => `<li><button type="button" data-id="${s.id}"
      aria-label="Sitio ${s.ranking}: ${esc(s.nombre)}, prioridad ${s.nivel}, puntaje ${s.puntaje}">
      <span class="top-n" aria-hidden="true">${s.ranking}</span>
      <span class="top-t" aria-hidden="true">${esc(s.nombre)}<br><small>${ha(s.area_m2)} ha · río a ${fmt(s.dist_rio_m)} m</small></span>
      <span aria-hidden="true">${badge(s.nivel)}</span></button></li>`).join("") || `<li class="nota">Ningún sitio con estos filtros.</li>`;
}

function crearMapa() {
  // maxZoom 18: más allá no hay detalle útil en estas zonas
  mapa = L.map("mapa", { zoomControl: false, preferCanvas: true, keyboard: true, attributionControl: true, maxZoom: 18 });
  window._base = {
    "Satélite": L.tileLayer("https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
      // En zonas remotas Esri solo tiene fotos hasta z17; desde ahí agranda la última en vez de mostrar "Map data not yet available"
      { maxZoom: 18, maxNativeZoom: 17, attribution: "Imágenes © Esri, Maxar, Earthstar Geographics" }),
    "Claro": L.tileLayer("https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
      { maxZoom: 18, attribution: "© OpenStreetMap © CARTO" }),
    "Relieve": L.tileLayer("https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png",
      { maxZoom: 18, maxNativeZoom: 17, attribution: "© OpenStreetMap, SRTM · © OpenTopoMap (CC-BY-SA)" }),
  };
  window._base["Satélite"].addTo(mapa);

  capaSitios = L.geoJSON(null, {
    style: estiloSitio,
    onEachFeature: (f, l) => {
      const p = f.properties;
      l.bindTooltip(`#${p.ranking} · ${esc(p.nombre)}<br>Prioridad ${p.nivel} · ${p.puntaje}/100`, { sticky: true });
      l.on("click", () => seleccionar(p.id, false));
    },
  }).addTo(mapa);

  const leyenda = L.control({ position: esCelular() ? "topleft" : "bottomright" });
  leyenda.onAdd = () => {
    const d = L.DomUtil.create("div", "leyenda");
    d.innerHTML = `<b>Prioridad de muestreo</b>` + ["Alta", "Media", "Baja"].map((n) =>
      `<div class="fila">${swatch(n)} ${n}</div>`).join("") +
      `<div class="fila"><svg width="26" height="14" aria-hidden="true"><rect x="2" y="2" width="22" height="10" fill="#22d3ee" fill-opacity=".6" stroke="#22d3ee"/></svg> Poza turbia</div>` +
      `<div class="fila"><svg width="26" height="14" aria-hidden="true"><circle cx="13" cy="7" r="5" fill="#a855f7" fill-opacity=".35" stroke="#7c3aed" stroke-width="2"/></svg> Hg publicado</div>` +
      `<div class="fila amw-ley"><svg width="26" height="14" aria-hidden="true"><rect x="2" y="2" width="22" height="10" fill="none" stroke="#ff7a00" stroke-width="2"/></svg> Amazon Mining Watch</div>` +
      `<div class="fila ev-ley"><span class="ev-icono" aria-hidden="true"><span style="width:16px;height:16px;font-size:10px">!</span></span> Hg en gente o peces</div>` +
      `<div class="fila"><span class="foco-icono" aria-hidden="true"><span style="width:16px;height:16px;font-size:8px">Hg</span></span> Foco probable de mercurio</div>`;
    return d;
  };
  leyenda.addTo(mapa);
  window._leyenda = leyenda;
  L.control.zoom({ position: "bottomright", zoomInTitle: "Acercar", zoomOutTitle: "Alejar" }).addTo(mapa);
  L.control.scale({ imperial: false, position: "bottomleft" }).addTo(mapa);
  capaSel = L.layerGroup().addTo(mapa);

  // Si el usuario no movió el mapa, se reencuadra al cambiar el tamaño de la ventana
  let cel = esCelular();
  window._tocado = false;
  mapa.getContainer().addEventListener("pointerdown", () => (window._tocado = true));
  window.addEventListener("resize", () => {
    mapa.invalidateSize();
    if (cel !== esCelular()) {          // cruzó el punto de quiebre celular/escritorio
      cel = esCelular();
      leyenda.remove(); leyenda.options.position = cel ? "topleft" : "bottomright"; leyenda.addTo(mapa);
      $$(".amw-ley").forEach((e) => (e.style.display = window._hayAmw ? "" : "none"));
      $("#panel-inv").classList.toggle("plegado", cel); $("#plegar-inv").setAttribute("aria-expanded", String(!cel));
    }
    if (!window._tocado) encuadrar();
  });
}

// Capas propias de cada zona (se rehacen al cambiar de zona)
function capasDeZona(capas) {
  capasZona.forEach((l) => mapa.removeLayer(l));
  if (controlCapas) controlCapas.remove();
  const ba = ZC.bounds_actual, bb = ZC.bounds_base;
  const s2act = L.imageOverlay(`img/${ZC.id}_s2_actual.webp`, [[ba.ymin, ba.xmin], [ba.ymax, ba.xmax]], { alt: "Imagen Sentinel-2 reciente" });
  const s2base = L.imageOverlay(`img/${ZC.id}_s2_base.webp`, [[bb.ymin, bb.xmin], [bb.ymax, bb.xmax]], { alt: "Imagen Sentinel-2 de 2019" });
  const rios = L.geoJSON(capas.rios, { style: { color: "#4aa3ff", weight: 1.5, opacity: .9 },
    onEachFeature: (f, l) => f.properties.name && l.bindTooltip(esc(f.properties.name), { sticky: true }) });
  const pozas = L.geoJSON(capas.pozas, { style: { color: "#22d3ee", weight: 1, fillOpacity: .55 } });
  const minas = L.geoJSON(capas.minas, { style: { color: "#ffffff", weight: 2, dashArray: "6 5", fill: false },
    onEachFeature: (f, l) => l.bindTooltip(esc(f.properties.name || "Mina (OpenStreetMap)"), { sticky: true }) });
  const comun = L.geoJSON(capas.comunidades, {
    pointToLayer: (f, ll) => L.circleMarker(ll, { radius: 4.5, color: "#1b2430", weight: 1.5, fillColor: "#fff", fillOpacity: 1 }),
    onEachFeature: (f, l) => l.bindTooltip(esc(f.properties.name)) });
  const lit = L.layerGroup(capas.literatura.map((r) =>
    L.circleMarker([r.lat, r.lon], { radius: 7, color: "#7c3aed", weight: 2, fillColor: "#a855f7", fillOpacity: .35 })
      .bindTooltip(`${esc(r.sitio)}: <b>${fmt(r.hg_mg_kg, 2)} mg/kg</b> (${esc(r.matriz)}, ${esc(r.paper)})`)));
  const evid = L.layerGroup((capas.evidencia || []).map((r) =>
    L.marker([r.lat, r.lon], { icon: L.divIcon({ className: "ev-icono", html: "<span>!</span>", iconSize: [22, 22] }), keyboard: false })
      .bindTooltip(`<b>${esc(r.comunidad)}</b>${r.pueblo ? ` (${esc(r.pueblo)})` : ""}<br>${esc(r.tipo)}: ${r.hg_max != null ? `<b>hasta ${fmt(r.hg_max, 1)} ${esc(r.unidad)}</b>` : "mercurio detectado"}${r.n_muestras ? ` · ${r.n_muestras} personas` : ""}<br><span style="font-size:11px">${esc(r.fuente)} · ubicación ${esc(r.precision)}</span>`)));
  const playas = capas.playas ? L.geoJSON(capas.playas, { style: { color: "#e9d8a6", weight: 1.2, dashArray: "3 3", fillOpacity: .15 },
    onEachFeature: (f, l) => l.bindTooltip("Playa de río natural: descartada por el filtro de cauce", { sticky: true }) }) : null;
  const amw = capas.amw ? L.geoJSON(capas.amw, { style: { color: "#ff7a00", weight: 1.8, fill: false },
    onEachFeature: (f, l) => l.bindTooltip("Minería detectada por Amazon Mining Watch (2018–2025)", { sticky: true }) }) : null;

  pozas.addTo(mapa); comun.addTo(mapa); lit.addTo(mapa); evid.addTo(mapa);
  const focos = L.layerGroup(SITIOS.features.filter((f) => f.properties.foco).map((f) => {
    const p = f.properties, c = L.geoJSON(f).getBounds().getCenter();
    const txt = { "aire": "minería activa cerca del pueblo: probable quema de amalgama", "río": "cola vieja grande pegada al río: la lluvia la lava",
      "aire y río": "minería activa cerca del pueblo y cola grande pegada al río" }[p.foco];
    return L.marker(c, { icon: L.divIcon({ className: "foco-icono", html: "<span>Hg</span>", iconSize: [26, 26] }), keyboard: false })
      .bindTooltip(`<b>Foco probable (${esc(p.foco)})</b><br>#${p.ranking} ${esc(p.nombre)}: ${txt}`)
      .on("click", () => seleccionar(p.id));
  }));
  focos.addTo(mapa);
  capasZona = [s2act, s2base, rios, pozas, minas, comun, lit, evid, focos].concat(playas ? [playas] : [], amw ? [amw] : []);
  const f1 = fechaEs(ZC.imagen_actual.fecha), f0 = fechaEs(ZC.imagen_base.fecha);
  const over = {
    "Sitios detectados": capaSitios,
    "Pozas turbias": pozas,
    "Minas conocidas (OSM)": minas,
    "Ríos": rios,
    "Comunidades": comun,
    "Mercurio publicado": lit,
    "Focos probables de mercurio": focos,
  };
  if ((capas.evidencia || []).length) over["Mercurio en gente o peces (río abajo)"] = evid;
  if (playas) over["Playas de río descartadas"] = playas;
  if (amw) over["Amazon Mining Watch (validación)"] = amw;
  over[`Sentinel-2 · ${f1}`] = s2act;
  over[`Sentinel-2 · ${f0}`] = s2base;
  controlCapas = L.control.layers(window._base, over, { position: "topright", collapsed: true }).addTo(mapa);
  window._hayAmw = !!amw;
  $$(".amw-ley").forEach((e) => (e.style.display = amw ? "" : "none"));
}

function encuadrar() {
  const z = ZC.bbox, t = mapa.getSize();
  if (t.x < 50 || t.y < 50) {           // contenedor todavía sin tamaño (pestaña oculta)
    if (!mapa._loaded) mapa.setView([(z.ymin + z.ymax) / 2, (z.xmin + z.xmax) / 2], 11);
    return;
  }
  const izq = esCelular() || t.x < 700 ? 0 : 330;
  mapa.fitBounds([[z.ymin, z.xmin], [z.ymax, z.xmax]],
    esCelular() ? { paddingBottomRight: [0, 70] } : { paddingTopLeft: [izq, 10], paddingBottomRight: [10, 10] });
}

// ---------------------------------------------------------------- selección y ficha
function seleccionar(id, volar = true) {
  const f = POR_ID[id]; if (!f) return;
  estado.sel = id;
  capaSitios.setStyle(estiloSitio);
  if (volar) {
    const b = L.geoJSON(f).getBounds();
    const opc = esCelular() ? { paddingBottomRight: [0, window.innerHeight * 0.55], maxZoom: 14 }
      : { paddingTopLeft: [340, 40], paddingBottomRight: [420, 40], maxZoom: 14 };
    movReducido ? mapa.fitBounds(b, opc) : mapa.flyToBounds(b, { ...opc, duration: 1.1 });
  }
  if (esCelular()) $("#panel-inv").classList.add("plegado"), $("#plegar-inv").setAttribute("aria-expanded", "false");
  mostrarFicha(f.properties);
}
function cerrarFicha() {
  const prev = estado.sel;
  estado.sel = null; capaSitios.setStyle(estiloSitio);
  $("#ficha").hidden = true;
  const b = $(`#top5 button[data-id="${prev}"]`); (b || $("#plegar-inv")).focus();
}
function mostrarFicha(s) {
  const r = prioridadSitio(s);
  const hg = s.hg_publicado == null ? `<span style="color:var(--oro)">sin dato: medir</span>` : `${fmt(s.hg_publicado, 1)} mg/kg`;
  const el = $("#ficha");
  el.innerHTML = `
    <div class="ficha-cab">
      <p class="p-sub">${esc(ZC.nombre)} · sitio #${s.ranking} de ${SITIOS.features.length} · ${s.id}</p>
      <h2 id="ficha-titulo" tabindex="-1">${esc(s.nombre)}</h2>
      <button class="btn-icono" id="cerrar-ficha" title="Cerrar ficha"><span aria-hidden="true">✕</span><span class="sr">Cerrar ficha</span></button>
    </div>
    <div class="ficha-cuerpo">
      <div class="ficha-top">${anillo(s.puntaje, s.nivel, 96)}
        <div>${badge(s.nivel)}<p class="p-sub" style="margin-top:6px">Prioridad de muestreo</p></div></div>
      <h3 class="sec">Indicadores</h3>
      <dl class="dl">
        <dt>Área removida</dt><dd>${ha(s.area_m2, 2)} ha</dd>
        <dt>Distancia al río</dt><dd>${fmt(s.dist_rio_m)} m</dd>
        <dt>Comunidad más cercana</dt><dd>${esc(s.comunidad_cercana)}</dd>
        <dt>Distancia a la comunidad</dt><dd>${fmt(s.dist_comunidad_m)} m</dd>
        <dt>Pozas turbias</dt><dd>${s.n_pozas_turbias}</dd>
        <dt>Cambio desde 2019</dt><dd>${s.frac_cambio == null ? "–" : fmt(100 * s.frac_cambio) + " %"}</dd>
        <dt>Pendiente · altura</dt><dd>${fmt(s.pendiente, 1)}° · ${fmt(s.altura_m)} m</dd>
        <dt>Hg publicado (≤ 3 km)</dt><dd>${hg}</dd>
        <dt>Hg en gente o peces río abajo</dt><dd>${s.dist_evidencia_km == null ? "sin dato en la cuenca" : `a ${fmt(s.dist_evidencia_km)} km`}</dd>
        <dt>Historia (MapBiomas 1985–2025)</dt><dd>${historiaTxt(s)}</dd>
        <dt>Foco probable de mercurio</dt><dd>${s.foco ? `<b>Sí (${esc(s.foco)})</b>: ${{ "aire": "minería activa a ≤ 1 km de la comunidad, donde es probable que se queme amalgama", "río": "cola vieja de 5 ha o más pegada al río, que la lluvia lava", "aire y río": "minería activa junto a la comunidad y cola grande pegada al río" }[s.foco]}` : "no"}</dd>
      </dl>
      ${MB_REVISAR.has(s.mb_clase) && s.mb_estado === "Sin minería en MapBiomas" ? `<p class="nota">Revisar en campo o en la foto: MapBiomas ve aquí ${esc(MB_CLASE[s.mb_clase])}, podría no ser minería.</p>` : ""}
      ${s.hg_publicado != null ? `<p class="nota">${esc(s.matriz_hg)} · ${esc(s.fuente_hg)}</p>` : ""}
      ${s.evidencia ? `<p class="nota">Río abajo: ${esc(s.evidencia)}</p>` : ""}
      ${s.sobre_rojo ? `<p class="nota"><b>Alta por mercurio medido:</b> ${fmt(s.hg_publicado, 1)} mg/kg supera el umbral rojo (${s.matriz_hg === "sedimento" ? "0,486" : "23"} mg/kg), aunque su puntaje sea menor.</p>` : ""}
      <h3 class="sec">Qué pesa en la prioridad</h3>
      ${barras(r)}
      <button class="btn btn-oro btn-ancho" id="abrir-calc">Abrir en la calculadora</button>
    </div>`;
  el.hidden = false;
  $("#cerrar-ficha").onclick = cerrarFicha;
  $("#abrir-calc").onclick = () => { cargarSitioCalc(s.id); location.hash = "calculadora"; };
  $("#ficha-titulo").focus({ preventScroll: true });
}

// ---------------------------------------------------------------- ranking
const tabla = { orden: "ranking", asc: true, pag: 0, porPag: 20, filas: [] };
function filasTabla() {
  const q = $("#buscar").value.trim().toLowerCase(), n = $("#f-nivel").value;
  let fs = SITIOS.features.map((f) => f.properties).filter((s) =>
    (!n || s.nivel === n) && (!q || `${s.nombre} ${s.comunidad_cercana} ${s.id}`.toLowerCase().includes(q)));
  const k = tabla.orden, dir = tabla.asc ? 1 : -1;
  fs.sort((a, b) => {
    const x = a[k], y = b[k];
    if (x == null && y == null) return 0; if (x == null) return 1; if (y == null) return -1;
    return (typeof x === "string" ? x.localeCompare(y, "es") : x - y) * dir;
  });
  return fs;
}
function pintarTabla() {
  tabla.filas = filasTabla();
  const tot = tabla.filas.length, pags = Math.max(1, Math.ceil(tot / tabla.porPag));
  tabla.pag = Math.min(tabla.pag, pags - 1);
  const ini = tabla.pag * tabla.porPag, vis = tabla.filas.slice(ini, ini + tabla.porPag);
  $("#tabla tbody").innerHTML = vis.map((s) => `<tr>
    <td>${s.ranking}</td><td>${esc(s.nombre)}</td>
    <td>${badge(s.nivel)} <b style="margin-left:4px">${s.puntaje}</b></td>
    <td class="num">${fmt(s.area_m2 / 1e4, 2)}</td><td class="num">${fmt(s.dist_rio_m)}</td>
    <td>${esc(s.comunidad_cercana)}</td><td class="num">${fmt(s.dist_comunidad_m)}</td>
    <td class="num">${s.n_pozas_turbias}</td><td class="num">${s.hg_publicado == null ? "–" : fmt(s.hg_publicado, 1)}</td>
    <td><button class="btn" data-ver="${s.id}" aria-label="Ver sitio ${s.ranking}, ${esc(s.nombre)}, en el mapa">Ver</button></td></tr>`).join("");
  $("#conteo").textContent = `${fmt(tot)} sitios`;
  $("#pag-info").textContent = `Página ${tabla.pag + 1} de ${pags}`;
  $("#pag-ant").disabled = tabla.pag === 0;
  $("#pag-sig").disabled = tabla.pag >= pags - 1;
  $$("#tabla th[data-col]").forEach((th) => {
    if (th.dataset.col === tabla.orden) th.setAttribute("aria-sort", tabla.asc ? "ascending" : "descending");
    else th.removeAttribute("aria-sort");
  });
}
function descargarCSV() {
  const cols = ["ranking", "id", "nombre", "nivel", "puntaje", "area_m2", "dist_rio_m", "comunidad_cercana",
    "dist_comunidad_m", "n_pozas_turbias", "frac_cambio", "pendiente", "altura_m", "hg_publicado", "matriz_hg", "fuente_hg",
    "dist_evidencia_km", "mb_estado", "mb_desde", "mb_clase", "foco", "sobre_rojo"];
  const filas = SITIOS.features.map((f) => f.properties).sort((a, b) => a.ranking - b.ranking);
  const q = (v) => v == null ? "" : /[",\n;]/.test(String(v)) ? `"${String(v).replace(/"/g, '""')}"` : String(v);
  const csv = "﻿" + [cols.join(","), ...filas.map((s) => cols.map((c) => q(s[c])).join(","))].join("\n");
  const a = Object.assign(document.createElement("a"), {
    href: URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" })),
    download: `inventario_colas_${ZC.id}_${ZC.imagen_actual.fecha}.csv`,
  });
  a.click(); URL.revokeObjectURL(a.href);
}

// ---------------------------------------------------------------- calculadora
const numV = (id) => { const v = $(id).value; return v === "" ? null : Number(v); };
let pesos = {};
function cargarSitioCalc(id) {
  const s = POR_ID[id]?.properties; if (!s) return;
  $("#c-sitio").value = id;
  $("#c-hg").value = s.hg_publicado ?? "";
  $("#c-matriz").value = s.matriz_hg || "cola";
  $("#c-area").value = s.area_m2;
  $("#c-pend").value = s.pendiente;
  $("#c-rio").value = s.dist_rio_m;
  $("#c-com").value = s.dist_comunidad_m;
  $("#c-hist").value = s.mb_estado ?? "";
  $("#c-ev").value = s.dist_evidencia_km ?? "";
  calcular();
}
function pintarPesos() {
  $("#pesos").innerHTML = Object.keys(NOMBRES_F).map((k) => `<div class="campo peso">
    <label for="w-${k}">${NOMBRES_F[k]}: <output id="w-${k}-v">${pesos[k].toFixed(2)}</output></label>
    <input type="range" id="w-${k}" data-k="${k}" min="0" max="1" step="0.05" value="${pesos[k]}"></div>`).join("");
}
function calcular() {
  const r = Calc.prioridad({
    hg: numV("#c-hg"), matriz: $("#c-matriz").value, area: numV("#c-area") ?? 1, rio: numV("#c-rio") ?? 0,
    comunidad: numV("#c-com") ?? 0, pendiente: numV("#c-pend") ?? 0, historia: $("#c-hist").value || null,
    ev: numV("#c-ev"),
  }, pesos);
  const L_ = Calc.cfg.limites;
  $("#res-prio").innerHTML = Object.values(pesos).some((w) => w > 0) ? `
    <div class="res-prio">
      <div class="res-prio-izq">${anillo(r.puntaje, r.nivel, 150)}${badge(r.nivel)}
        <p class="nota" style="margin:0;text-align:center">Baja &lt; ${L_.media} ≤ Media &lt; ${L_.alta} ≤ Alta</p></div>
      <div><h3 class="sec" style="margin-top:0">Aporte de cada factor</h3>${barras(r)}</div>
    </div>` : `<p>Al menos un peso tiene que ser mayor que cero.</p>`;

  const area = numV("#v-area") ?? 0, esp = numV("#v-esp") ?? 0;
  const v = Calc.valor({ area, espesor: esp, densidad: numV("#v-dens") ?? 1.6, ley: numV("#v-ley") ?? 0,
    recuperacion: Number($("#v-rec").value) / 100, hg: numV("#v-hg"), precio: numV("#v-precio") ?? 0 });
  $("#res-valor").innerHTML = `
    <div class="cifras">
      <div class="cifra"><div class="cifra-v">${fmt(v.toneladas)}</div><div class="cifra-l">toneladas de material</div></div>
      <div class="cifra cifra-oro"><div class="cifra-v">${fmt(v.oroKg, 2)} kg</div><div class="cifra-l">de oro recuperable</div></div>
      <div class="cifra cifra-oro"><div class="cifra-v">USD ${fmt(v.usd)}</div><div class="cifra-l">valor aproximado del oro</div></div>
      <div class="cifra cifra-hg"><div class="cifra-v">${v.hgKg == null ? "–" : fmt(v.hgKg, 1) + " kg"}</div><div class="cifra-l">de mercurio guardado</div></div>
    </div>
    <p class="frase">Una cola de ${fmt(area)} m² y ${fmt(esp, 1)} m de alto guardaría unos <b>${fmt(v.oroKg, 1)} kg de oro recuperable</b>
      y <b>${v.hgKg == null ? "una cantidad desconocida" : fmt(v.hgKg, 1) + " kg"} de mercurio</b>.</p>
    <p class="nota">Estimación para decidir dónde medir, no una medición. La ley de oro y el mercurio reales se confirman en laboratorio.</p>`;
}

// ---------------------------------------------------------------- método
function pintarMetodo() {
  const f1 = fechaEs(ZC.imagen_actual.fecha), f0 = fechaEs(ZC.imagen_base.fecha);
  const varias = ZC.imagen_actual.n_fechas > 1
    ? ` (mosaico sin nubes de ${ZC.imagen_actual.n_fechas} fechas, desde el ${fechaEs(ZC.imagen_actual.fecha_min)})` : "";
  const pasos = [
    ["Encontrar · satélite", `Sentinel-2 (10 m, gratis) del ${f1}${varias} comparado con el ${f0}. ` + (ZC.requiere_cambio
      ? `En la puna hay mucha roca pelada natural, así que se marca el suelo sin vegetación que cambió desde 2019 o que tiene pozas de agua turbia al lado.`
      : `En los Yungas y la llanura lo natural es bosque, así que todo suelo pelado en el fondo del valle se marca, aunque la minería sea antigua.`) +
      (ZC.filtro_cauce ? ` En ríos anchos se aplica un filtro de cauce: lo que fue agua en 2019 o en 2026 (más ${CFG.cauce_buffer_m} m) es cauce activo, y una mancha con más de la mitad en el cauce y sin pozas turbias se descarta como playa de río natural${ZC.playas_descartadas?.n ? ` (${ZC.playas_descartadas.n} manchas, ${fmt(ZC.playas_descartadas.ha)} ha en esta zona)` : ""}.` : "") +
      ` Se descartan laderas de más de ${ZC.pend_max}° (pedreras y derrumbes naturales) y lagunas turbias grandes (glaciares o ríos).`],
    ["Describir", "Cada sitio recibe área, distancia al río y a la comunidad (OpenStreetMap), pendiente y altura (Copernicus DEM 30 m), pozas turbias y los datos de mercurio publicados a menos de 3 km. También la distancia a la comunidad más cercana de la misma cuenca donde se midió mercurio en cabello o en pescado (Mongabay Latam / CINCIA 2026). Con MapBiomas Bolivia (1985–2025) se ve desde qué año hay minería en cada sitio: <b>pasivo probable</b> (minado antes de 2019 y sin actividad nueva), <b>reexplotación</b> (cola vieja que vuelve a crecer, una práctica de riesgo porque remueve el mercurio) o <b>nueva</b>."],
    ["Priorizar", "La calculadora combina mercurio, tamaño, cercanía al río y a la gente, pendiente, historia minera (MapBiomas) y mercurio documentado en gente o peces río abajo en un puntaje de 0 a 100. Alta desde 65, media desde 50; un sitio con mercurio medido sobre el umbral rojo (sedimento 0,486 mg/kg; suelo o cola 23 mg/kg) es Alta aunque esté lejos."],
    ["Vigilar · lluvia", "La lluvia fuerte erosiona las colas y desborda las pozas: es cuando más mercurio baja por los ríos. Cada vez que se abre el mapa se consulta la lluvia de los últimos 3 días y el pronóstico de los próximos 3 (Open-Meteo) en celdas de ~11 km. Se compara con lo normal en ese mismo lugar según 35 años de lluvia diaria (CHIRPS 1991–2025): fuerte desde el percentil 95 de 3 días, muy fuerte desde el 99. Si hay lluvia fuerte sobre sitios prioritarios junto al río, la herramienta avisa cuáles revisar: es el mejor momento para muestrear río abajo."],
    ["Focos probables", "Un foco probable es un sitio que hoy puede estar soltando mercurio: minería activa (nueva o reexplotada según MapBiomas) a 1 km o menos de una comunidad, donde es probable que se queme amalgama y el vapor llegue a la gente, o una cola vieja de 5 ha o más pegada al río, que la lluvia lava. Sigue lo que dijeron los tutores del hackatón: el mercurio más peligroso sale al aire al quemar la amalgama y baja por los ríos con las crecidas."],
    ["Medir y confirmar", "Solo en los sitios prioritarios: ficha de campo (GPS, foto, pH, turbidez), muestras de colas y sedimento, y laboratorio (CV-AAS / EPA 7473). Los resultados vuelven al mapa."],
    ["Valor", "Se estima cuánto oro queda en la cola. Registrar una cola no es una denuncia: le dice al productor cuánto podría recuperar sin mercurio."],
  ];
  $("#pasos").innerHTML = pasos.map(([t, p]) => `<li><div><h3>${t}</h3><p>${p}</p></div></li>`).join("");
  const v = ZC.validacion;
  $("#t-val").textContent = `Validación · ${ZC.nombre}`;
  const bloques = [[`${v.minas_detectadas}/${v.minas_total}`, "minas mapeadas en OpenStreetMap quedan dentro de un sitio detectado"]];
  if (v.lit_total) bloques.push([`${v.lit_detectadas}/${v.lit_total}`, "muestras con mercurio publicado tienen un sitio detectado a menos de 3 km"]);
  if (v.amw && v.amw.amw_ha > 0) {
    bloques.push([`${v.amw.pct_nuestro_en_amw} %`, "de lo que detectamos coincide con minería de Amazon Mining Watch (precisión)"]);
    bloques.push([`${v.amw.parches_amw_detectados}/${v.amw.parches_amw}`, "zonas mineras de Amazon Mining Watch (≥ 1 ha) tocan uno de nuestros sitios"]);
    if (v.amw.pct_pelado_valle_detectado != null)
      bloques.push([`${v.amw.pct_pelado_valle_detectado} %`, "del suelo pelado en el fondo del valle que Amazon Mining Watch marca como minería está en nuestros sitios"]);
  } else if (v.amw) {
    bloques.push(["Fuera", "de la cobertura de Amazon Mining Watch: nuestra herramienta llega donde ese sistema no mira"]);
  }
  const mb = ZC.mapbiomas;
  if (mb) {
    bloques.push([`${mb.coinciden}/${mb.n_sitios}`, "de nuestros sitios MapBiomas los marca como minería en algún año desde 1985"]);
    if (typeof mb.mb_en_sitios_ha === "number")
      bloques.push([`${fmt(100 * mb.mb_en_sitios_ha / mb.mb_mineria_ha)} %`, `del área minera de MapBiomas en la zona (${fmt(mb.mb_mineria_ha)} ha) cae en nuestros sitios`]);
  }
  $("#val-bloques").innerHTML = bloques.map(([n, t]) => `<div><p class="big">${n}</p><p class="nota">${t}</p></div>`).join("");
  $("#fuentes").innerHTML = [
    `Sentinel-2 L2A (ESA Copernicus) vía Earth Search / AWS: fechas ${esc(ZC.imagen_actual.fecha_min)} a ${esc(ZC.imagen_actual.fecha)} y ${esc(ZC.imagen_base.fecha)}`,
    "Amazon Mining Watch (Earth Genome), acumulado 2018–2025, para validación",
    "MapBiomas Bolivia, colección 4 (1985–2025, Landsat 30 m, CC BY 4.0), clase Minería, vía Google Earth Engine: historia de cada sitio",
    "Copernicus DEM GLO-30",
    "Alerta de lluvia: Open-Meteo (observado y pronóstico) y CHIRPS diario 1991–2025 (UCSB-CHG) vía Google Earth Engine para los umbrales",
    "OpenStreetMap: ríos, lagunas, comunidades y minas (© colaboradores de OSM)",
    "Acosta et al. 2011, Spanish Journal of Soil Science 1(1)",
    "Villegas et al. 2012, European Mineralogical Conference",
    "Valdivieso, Bravo y Yapu 2025, Revista Boliviana de Química 42(2)",
    "Mongabay Latam / CINCIA 2026, base de datos de mercurio en personas y peces de la cuenca del Beni (ubicaciones aproximadas)",
    `Datos generados en R el ${esc(CFG.generado)}`,
  ].map((x) => `<li>${x}</li>`).join("");
}

// ---------------------------------------------------------------- arranque
async function cargar(n) {
  const r = await fetch(`datos/${n}`); if (!r.ok) throw new Error(`No se pudo cargar ${n}`); return r.json();
}
async function cargarZona(id) {
  ZC = CFG.zonas.find((z) => z.id === id) || CFG.zonas[0];
  $("#zona-sel").value = ZC.id;
  const u = new URL(location.href); u.searchParams.set("zona", ZC.id); history.replaceState(null, "", u);
  $("#sub-imagen").textContent = "Cargando zona…";
  const d = `${ZC.id}/`;
  const [sitios, pozas, minas, rios, comunidades, literatura, amw, evidencia, playas] = await Promise.all([
    cargar(d + "sitios.geojson"), cargar(d + "pozas_turbias.geojson"), cargar(d + "minas_osm.geojson"),
    cargar(d + "rios.geojson"), cargar(d + "comunidades.geojson"), cargar(d + "literatura.json"),
    ZC.tiene_amw ? cargar(d + "amw.geojson").catch(() => null) : Promise.resolve(null),
    cargar(d + "evidencia.json").catch(() => []),
    ZC.playas_descartadas?.n ? cargar(d + "playas.geojson").catch(() => null) : Promise.resolve(null)]);
  SITIOS = sitios; POR_ID = {};
  SITIOS.features.forEach((f) => (POR_ID[f.properties.id] = f));
  estado.sel = null; $("#ficha").hidden = true;
  const est = ZC.mapbiomas?.estados || {};
  $("#f-historia").innerHTML = `<option value="">Todas</option>` + ["Pasivo probable", "Reexplotación", "Nueva", "Sin minería en MapBiomas"]
    .filter((k) => est[k]).map((k) => `<option value="${k}">${k} (${est[k]})</option>`).join("");
  $(".campo-historia").hidden = !ZC.mapbiomas; estado.historia = "";

  const ia = ZC.imagen_actual;
  $("#sub-imagen").textContent = `${ZC.paisaje} · Sentinel-2 ${fechaEs(ia.fecha)} vs ${fechaEs(ZC.imagen_base.fecha)}`;
  $("#t-inv").textContent = `Inventario · ${ZC.nombre}`;
  $("#k-minas").textContent = `${ZC.validacion.minas_detectadas}/${ZC.validacion.minas_total}`;
  document.querySelector('meta[name="description"]').content = `Colas mineras con posible mercurio en ${ZC.nombre}, Bolivia.`;

  capasDeZona({ pozas, minas, rios, comunidades, literatura, amw, evidencia, playas });
  dibujarSitios();
  window._tocado = false; encuadrar();
  Lluvia.iniciar();

  tabla.pag = 0; pintarTabla();
  $("#c-sitio").innerHTML = `<option value="">— Ingresar a mano —</option>` + SITIOS.features.map((f) => f.properties)
    .sort((a, b) => a.ranking - b.ranking).map((s) => `<option value="${s.id}">#${s.ranking} · ${esc(s.nombre)}</option>`).join("");
  pintarMetodo();
  $$(".zona-nombre").forEach((e) => (e.textContent = ZC.nombre));
}

async function iniciar() {
  mostrarVista();
  CFG = await cargar("config.json");
  Calc.init(CFG);
  pesos = { ...CFG.pesos };
  const r = document.documentElement.style;
  r.setProperty("--alta", CFG.colores.Alta); r.setProperty("--media", CFG.colores.Media); r.setProperty("--baja", CFG.colores.Baja);

  // Selector de zona
  $("#zona-sel").innerHTML = CFG.zonas.map((z) => `<option value="${z.id}">${esc(z.nombre)}</option>`).join("");
  $("#zona-sel").onchange = (e) => cargarZona(e.target.value);

  crearMapa();

  // Panel: plegable (en celular arranca plegado)
  const plegar = (si) => { $("#panel-inv").classList.toggle("plegado", si); $("#plegar-inv").setAttribute("aria-expanded", String(!si)); };
  if (esCelular()) plegar(true);
  $("#plegar-inv").onclick = () => plegar(!$("#panel-inv").classList.contains("plegado"));
  $(".panel-inv .panel-cab").addEventListener("click", (e) => { if (esCelular() && !e.target.closest("button, select")) plegar(!$("#panel-inv").classList.contains("plegado")); });

  $$('input[name="nivel"]').forEach((c) => c.onchange = () => {
    c.checked ? estado.niveles.add(c.value) : estado.niveles.delete(c.value); dibujarSitios(); });
  $("#f-historia").onchange = (e) => { estado.historia = e.target.value; dibujarSitios(); };
  $("#f-focos").onchange = (e) => { estado.soloFocos = e.target.checked; dibujarSitios(); };
  $("#area-min").oninput = (e) => { estado.areaMin = Number(e.target.value); $("#area-min-v").textContent = fmt(estado.areaMin, 1); dibujarSitios(); };
  $("#top5").onclick = (e) => { const b = e.target.closest("button[data-id]"); if (b) seleccionar(b.dataset.id); };
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && !$("#ficha").hidden) cerrarFicha(); });

  // Ranking
  $("#buscar").oninput = () => { tabla.pag = 0; pintarTabla(); };
  $("#f-nivel").onchange = () => { tabla.pag = 0; pintarTabla(); };
  $$("#tabla th[data-col] button").forEach((b) => b.onclick = () => {
    const c = b.parentElement.dataset.col;
    tabla.asc = tabla.orden === c ? !tabla.asc : !["puntaje", "area_m2", "n_pozas_turbias", "hg_publicado"].includes(c);
    tabla.orden = c; pintarTabla(); });
  $("#pag-ant").onclick = () => { tabla.pag--; pintarTabla(); };
  $("#pag-sig").onclick = () => { tabla.pag++; pintarTabla(); };
  $("#tabla tbody").onclick = (e) => { const b = e.target.closest("button[data-ver]"); if (b) { location.hash = "mapa"; setTimeout(() => seleccionar(b.dataset.ver), 60); } };
  $("#descargar").onclick = descargarCSV;

  // Calculadora
  $("#c-sitio").onchange = (e) => e.target.value && cargarSitioCalc(e.target.value);
  pintarPesos();
  $("#pesos").oninput = (e) => { const k = e.target.dataset.k; if (!k) return; pesos[k] = Number(e.target.value); $(`#w-${k}-v`).textContent = pesos[k].toFixed(2); calcular(); };
  $("#pesos-reset").onclick = () => { pesos = { ...CFG.pesos }; pintarPesos(); calcular(); };
  $("#form-calc").addEventListener("input", (e) => { if (e.target.id === "v-rec") $("#v-rec-v").textContent = e.target.value; if (!e.target.dataset.k) calcular(); });
  calcular();

  const pedida = new URL(location.href).searchParams.get("zona");
  await cargarZona(pedida || CFG.zonas[0].id);
}
iniciar().catch((e) => {
  console.error(e);
  $("#sub-imagen").textContent = "No se pudieron cargar los datos. Recarga la página.";
});
