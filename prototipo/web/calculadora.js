// Calculadoras de PRIORIDAD y VALOR: misma lógica que prototipo/R/calculadora.R
// Los parámetros (pesos, referencias, límites, colores) llegan de datos/config.json,
// que se exporta desde R, así R y la web usan los mismos números.
"use strict";

const Calc = (() => {
  let P = null; // config

  const acotar = (x, a = 0, b = 1) => Math.min(Math.max(x, a), b);
  const vacio = (x) => x === null || x === undefined || x === "" || Number.isNaN(x);

  const sub = {
    mercurio(hg, matriz) {
      // verde o menos -> 0 · rojo -> 0.7 · 10×rojo -> 1 (escala logarítmica). Sin dato -> 0.5
      if (vacio(hg)) return 0.5;
      const u = P.hg_umbral[matriz] ?? P.hg_umbral.cola, L = Math.log10, x = L(Math.max(hg, 1e-6));
      return acotar(x <= L(u.rojo) ? 0.7 * (x - L(u.verde)) / (L(u.rojo) - L(u.verde)) : 0.7 + 0.3 * (x - L(u.rojo)));
    },
    tamano: (area) => acotar(Math.log10(Math.max(area, 1) / 100) / 3),
    rio: (d) => acotar(1 - d / 1000),
    comunidad: (d) => acotar(1 - d / 3000),
    pendiente: (g) => acotar(g / 30),
    // Historia minera (MapBiomas): reexplotación > pasivo > nueva > sin minería en MapBiomas
    historia: (estado) => P.historia?.[estado] ?? 0.5,
    // Mercurio documentado en personas o peces río abajo (misma cuenca), distancia en km
    evidencia: (dkm) => (vacio(dkm) ? 0.5 : 1 - 0.4 * acotar((dkm - 20) / 180)),
  };

  function nivelDe(puntaje) {
    if (puntaje < P.limites.media) return "Baja";
    if (puntaje < P.limites.alta) return "Media";
    return "Alta";
  }

  function prioridad({ hg = null, matriz = "cola", area, rio, comunidad, pendiente = 5, historia = null, ev = null }, pesos = P.pesos) {
    const s = {
      mercurio: sub.mercurio(hg, matriz),
      tamano: sub.tamano(area),
      rio: sub.rio(rio),
      comunidad: sub.comunidad(comunidad),
      pendiente: sub.pendiente(pendiente),
      historia: sub.historia(historia),
      evidencia: sub.evidencia(ev),
    };
    const total = Object.values(pesos).reduce((a, b) => a + b, 0) || 1;
    let p = 0;
    for (const k in s) p += s[k] * ((pesos[k] ?? 0) / total);
    const puntaje = Math.round(100 * p);
    // Regla: mercurio MEDIDO sobre el umbral rojo -> Alta
    const u = P.hg_umbral[matriz] ?? P.hg_umbral.cola, sobreRojo = !vacio(hg) && hg >= u.rojo;
    return { puntaje, nivel: sobreRojo ? "Alta" : nivelDe(puntaje), sobreRojo, sub: s, pesos };
  }

  function valor({ area, espesor = 2, densidad = 1.6, ley = 5, recuperacion = 0.5, hg = null, precio = 4000 }) {
    const t = area * espesor * densidad;
    const oroG = t * ley * recuperacion;
    return {
      toneladas: t,
      oroKg: oroG / 1000,
      usd: (oroG / 31.1035) * precio,
      hgKg: vacio(hg) ? null : (t * hg) / 1000,
    };
  }

  return { init: (cfg) => (P = cfg), prioridad, valor, nivelDe, get cfg() { return P; } };
})();
