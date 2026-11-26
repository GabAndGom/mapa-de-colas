// Alerta de lluvia: cuando llueve fuera de lo normal sobre sitios prioritarios junto al río,
// es probable que la lluvia esté arrastrando colas (y su mercurio) río abajo.
// - Lluvia observada y pronosticada: Open-Meteo (gratis, sin cuenta), se consulta al abrir la zona.
// - Qué es "fuera de lo normal" en cada lugar: percentiles 95 y 99 de 35 años de lluvia diaria CHIRPS
//   (datos/<zona>/lluvia.json, calculado con R/09_lluvia_umbrales.py).
// Usa variables globales de app.js: ZC, mapa, SITIOS, POR_ID, controlCapas, capasZona, seleccionar, esc, fmt, $.
"use strict";

const Lluvia = (() => {
  let U = null;          // umbrales de la zona
  let capa = null;       // celdas en el mapa
  let hoy = null;        // datos de hoy (Open-Meteo)
  let modo = "hoy";      // "hoy" | "ejemplo"
  const RIO_MAX_M = 500; // sitios "junto al río"
  const NIV = { "Muy fuerte": 2, "Fuerte": 1, "Normal": 0 };
  const COL = { "Muy fuerte": "#c62f2f", "Fuerte": "#f08a24", "Normal": "#7d8b99" };

  const nivelDe = (mm, c) => (mm >= c.p99_72h ? "Muy fuerte" : mm >= c.p95_72h ? "Fuerte" : "Normal");
  const peor = (a, b) => (NIV[a] >= NIV[b] ? a : b);
  const diaCorto = (iso) => new Date(iso + "T12:00:00").toLocaleDateString("es-BO", { weekday: "short", day: "numeric" });
  const fechaLarga = (iso) => new Date(iso + "T12:00:00").toLocaleDateString("es-BO", { day: "numeric", month: "long", year: "numeric" });

  async function consultarHoy() {
    const lat = U.celdas.map((c) => c.lat).join(","), lon = U.celdas.map((c) => c.lon).join(",");
    const url = `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&daily=precipitation_sum&past_days=2&forecast_days=4&timezone=America%2FLa_Paz`;
    const r = await fetch(url);
    if (!r.ok) throw new Error("Open-Meteo " + r.status);
    let j = await r.json();
    if (!Array.isArray(j)) j = [j];
    const dias = j[0].daily.time;                      // [-2, -1, hoy, +1, +2, +3]
    const serie = {};
    U.celdas.forEach((c, k) => (serie[c.id] = j[k].daily.precipitation_sum.map((v) => v ?? 0)));
    return { dias, serie, iHoy: 2 };
  }

  // Resumen por celda: lluvia de los últimos 3 días (hasta hoy) y de los próximos 3
  function evaluar(d) {
    return U.celdas.map((c) => {
      const s = d.serie[c.id];
      const obs = s.slice(Math.max(d.iHoy - 2, 0), d.iHoy + 1).reduce((a, b) => a + b, 0);
      const pron = s.slice(d.iHoy + 1, d.iHoy + 4).reduce((a, b) => a + b, 0);
      return { c, obs, pron, nObs: nivelDe(obs, c), nPron: d.sinPron ? "Normal" : nivelDe(pron, c) };
    });
  }

  function datosEjemplo() {
    const e = U.ejemplo, i = e.dias.indexOf(e.fecha);
    return { dias: e.dias, serie: e.lluvia, iHoy: i, sinPron: true };
  }

  function grafico(d, ev) {
    const w = ev.reduce((a, b) => (Math.max(b.obs, b.pron) > Math.max(a.obs, a.pron) ? b : a));
    const s = d.serie[w.c.id], max = Math.max(...s, w.c.p99_24h, 1);
    const n = s.length, W = 260, H = 70, bw = W / n;
    const barras = s.map((v, i) => {
      const h = Math.max((v / max) * (H - 14), v > 0 ? 1.5 : 0), x = i * bw + 3, fut = i > d.iHoy;
      return `<rect x="${x}" y="${H - 14 - h}" width="${bw - 6}" height="${h}" rx="2" fill="${fut ? "#9ec5ff" : "#2b6cb0"}"${fut ? ' fill-opacity=".8"' : ""}><title>${diaCorto(d.dias[i])}: ${fmt(v, 1)} mm${fut ? " (pronóstico)" : ""}</title></rect>
        <text x="${x + (bw - 6) / 2}" y="${H - 2}" text-anchor="middle" font-size="9" fill="currentColor"${i === d.iHoy ? ' font-weight="700"' : ""}>${diaCorto(d.dias[i]).replace(/\.$/, "")}</text>`;
    }).join("");
    return `<svg viewBox="0 0 ${W} ${H}" width="100%" role="img" aria-label="Lluvia diaria en la celda más lluviosa">${barras}</svg>
      <p class="nota" style="margin:2px 0 0">Lluvia diaria (mm) en la celda más lluviosa de la zona.${d.sinPron ? "" : " Azul claro = pronóstico."}</p>`;
  }

  function pintar() {
    const el = $("#alerta-lluvia");
    if (!U) { el.hidden = true; return; }
    el.hidden = false;
    const d = modo === "ejemplo" ? datosEjemplo() : hoy;
    if (!d) {
      el.className = "alerta-lluvia al-normal";
      el.innerHTML = `<p class="al-tit">Lluvia</p><p class="nota">No se pudo consultar la lluvia de hoy (sin conexión).</p>${botonEjemplo()}`;
      return;
    }
    const ev = evaluar(d);
    const nivel = ev.reduce((a, e) => peor(a, peor(e.nObs, e.nPron)), "Normal");
    const enAlerta = new Set(ev.filter((e) => e.nObs !== "Normal" || e.nPron !== "Normal").map((e) => e.c.id));
    const sitios = SITIOS.features.map((f) => f.properties)
      .filter((s) => enAlerta.has(U.sitio_celda[s.id]) && s.nivel === "Alta" && s.dist_rio_m <= RIO_MAX_M)
      .sort((a, b) => b.puntaje - a.puntaje);
    const maxObs = ev.reduce((a, b) => (b.obs > a.obs ? b : a)), maxPron = ev.reduce((a, b) => (b.pron > a.pron ? b : a));
    const cuando = modo === "ejemplo" ? `en los 3 días hasta el ${fechaLarga(U.ejemplo.fecha)}` : "en los últimos 3 días";
    let txt;
    if (nivel === "Normal") {
      txt = `Sin alerta. Lluvia normal: hasta ${fmt(maxObs.obs)} mm ${cuando}` +
        (modo === "hoy" ? ` y ${fmt(maxPron.pron)} mm pronosticados para los próximos 3` : "") +
        `. Aquí es fuerte desde unos ${fmt(maxObs.c.p95_72h)} mm en 3 días.`;
    } else {
      const fuente = maxObs.nObs !== "Normal" || modo === "ejemplo"
        ? `${fmt(maxObs.obs)} mm ${cuando}` : `${fmt(maxPron.pron)} mm pronosticados para los próximos 3 días`;
      const ref = maxObs.nObs !== "Normal" || modo === "ejemplo" ? maxObs.c : maxPron.c;
      txt = `<b>Lluvia ${nivel.toLowerCase()}</b>: ${fuente} (aquí lo normal no pasa de ${fmt(ref.p95_72h)} mm). ` +
        (sitios.length
          ? `<b>${sitios.length} sitio${sitios.length > 1 ? "s" : ""} de prioridad alta junto al río</b> pueden estar soltando colas. Conviene muestrear río abajo en los próximos días, empezando por:`
          : "No hay sitios de prioridad alta junto al río en las celdas con lluvia fuerte.");
    }
    el.className = `alerta-lluvia al-${nivel === "Normal" ? "normal" : nivel === "Fuerte" ? "fuerte" : "muy"}`;
    el.innerHTML = `
      <p class="al-tit">${nivel === "Normal" ? "Lluvia" : "⚠ Alerta de lluvia"}${modo === "ejemplo" ? ` · ejemplo del ${fechaLarga(U.ejemplo.fecha)}` : " · hoy"}</p>
      <p class="al-txt">${txt}</p>
      ${sitios.length ? `<ol class="al-lista">${sitios.slice(0, 5).map((s) =>
        `<li><button data-id="${esc(s.id)}">#${s.ranking} ${esc(s.nombre)}</button> <span class="nota">${s.nivel} · río a ${fmt(s.dist_rio_m)} m</span></li>`).join("")}</ol>` +
        (sitios.length > 5 ? `<p class="nota">y ${sitios.length - 5} más (capa «Lluvia» en el mapa).</p>` : "") : ""}
      ${grafico(d, ev)}
      ${botonEjemplo()}
      <p class="nota al-fuente">Lluvia: Open-Meteo. Umbrales: CHIRPS 1991–2025. Indica cuándo es probable que la lluvia arrastre colas; no mide mercurio.</p>`;
    el.querySelectorAll("button[data-id]").forEach((b) => (b.onclick = () => seleccionar(b.dataset.id)));
    const be = el.querySelector(".al-ej");
    if (be) be.onclick = () => { modo = modo === "hoy" ? "ejemplo" : "hoy"; pintar(); };
    dibujarCeldas(ev);
    aviso(nivel);
  }

  // Aviso corto sobre el mapa (en celular el panel arranca plegado y la alerta no se ve)
  let control = null;
  function aviso(nivel) {
    if (control) { control.remove(); control = null; }
    if (nivel === "Normal") return;
    control = L.control({ position: "bottomleft" });
    control.onAdd = () => {
      const b = L.DomUtil.create("button", `al-aviso al-aviso-${nivel === "Fuerte" ? "fuerte" : "muy"}`);
      b.type = "button";
      b.innerHTML = `⚠ Lluvia ${nivel.toLowerCase()}${modo === "ejemplo" ? " (ejemplo)" : ""} · ver alerta`;
      L.DomEvent.disableClickPropagation(b);
      b.onclick = () => {
        if ($("#panel-inv").classList.contains("plegado")) $("#plegar-inv").click();
        $("#alerta-lluvia").scrollIntoView({ behavior: "smooth", block: "start" });
      };
      return b;
    };
    control.addTo(mapa);
  }

  function botonEjemplo() {
    if (!U?.ejemplo) return "";
    return `<button class="btn btn-ancho al-ej" type="button">${modo === "hoy" ? `Ver un ejemplo: la lluvia más fuerte desde 1991 (${fechaLarga(U.ejemplo.fecha)})` : "Volver a la lluvia de hoy"}</button>`;
  }

  function dibujarCeldas(ev) {
    const h = 0.05;
    capa.clearLayers();
    ev.forEach((e) => {
      const n = peor(e.nObs, e.nPron), alerta = n !== "Normal";
      L.rectangle([[e.c.lat - h, e.c.lon - h], [e.c.lat + h, e.c.lon + h]], {
        color: COL[n], weight: alerta ? 2 : 0.8, dashArray: alerta ? null : "3 4", fillColor: COL[n],
        fillOpacity: alerta ? 0.18 : 0.02, interactive: true,
      }).bindTooltip(`Lluvia ${n.toLowerCase()} · ${fmt(e.obs)} mm en 3 días` +
        (modo === "hoy" ? ` · pronóstico ${fmt(e.pron)} mm` : "") +
        `<br>Fuerte desde ${fmt(e.c.p95_72h)} mm · muy fuerte desde ${fmt(e.c.p99_72h)} mm<br>${e.c.n_sitios} sitios en esta celda`, { sticky: true })
        .addTo(capa);
    });
    if (ev.some((e) => e.nObs !== "Normal" || e.nPron !== "Normal") && !mapa.hasLayer(capa)) capa.addTo(mapa);
  }

  async function iniciar() {
    U = null; hoy = null; modo = "hoy"; if (control) { control.remove(); control = null; }
    if (capa) { mapa.removeLayer(capa); capa = null; }
    if (!ZC.tiene_lluvia) { pintar(); return; }
    try { U = await (await fetch(`datos/${ZC.id}/lluvia.json`)).json(); } catch { pintar(); return; }
    capa = L.layerGroup();
    if (controlCapas) controlCapas.addOverlay(capa, "Lluvia (3 días)");
    capasZona.push(capa);
    $("#alerta-lluvia").innerHTML = `<p class="al-tit">Lluvia</p><p class="nota">Consultando la lluvia de hoy…</p>`;
    $("#alerta-lluvia").hidden = false;
    try { hoy = await consultarHoy(); } catch (e) { console.warn("Lluvia:", e); hoy = null; }
    pintar();
  }

  return { iniciar };
})();
