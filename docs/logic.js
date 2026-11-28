// MOI Calculator — calculation logic (port of Sources/Logic.swift; keep the two in sync)
(function (root) {
  function isNum(x) { return x !== "" && /^[+-]?(\d+\.?\d*|\.\d+)([eE][+-]?\d+)?$/.test(x) && isFinite(Number(x)); }

  function parseNum(s) {
    if (s === null || s === undefined) return null;
    let t = String(s).replace(/[\s\u2009]/g, "");
    const commas = (t.match(/,/g) || []).length;
    if (commas === 1 && !t.includes(".")) t = t.replace(",", ".");   // decimal comma, e.g. 0,5
    else t = t.replace(/,/g, "");                                     // thousands separators
    t = t.replace(/[×X*]/g, "x");
    if (t === "") return null;
    const i = t.indexOf("x10^");
    if (i >= 0) {
      const m = t.slice(0, i), e = t.slice(i + 4);
      if (!isNum(m) || !isNum(e)) return null;
      return Number(m) * Math.pow(10, Number(e));
    }
    if (t.startsWith("10^")) { const e = t.slice(3); return isNum(e) ? Math.pow(10, Number(e)) : null; }
    return isNum(t) ? Number(t) : null;
  }

  const SUP = { "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻" };
  function plain(v, sig = 4) {
    return Number(v).toLocaleString("en-US", { maximumSignificantDigits: sig }).replace(/,/g, "\u2009");
  }
  function sci(v) {
    if (!isFinite(v)) return "—";
    if (v === 0) return "0";
    const a = Math.abs(v);
    if (a >= 0.01 && a < 100000) return plain(v);
    const e = Math.floor(Math.log10(a));
    const m = v / Math.pow(10, e);
    return m.toFixed(2) + " × 10" + String(e).split("").map(c => SUP[c]).join("");
  }
  function vol(uL) {
    if (!isFinite(uL)) return "—";
    return uL >= 1000 ? plain(uL / 1000) + " mL" : plain(uL) + " µL";
  }
  function cfuFromPlate(colonies, dilExp, platedUL) { return colonies / (platedUL / 1000) * Math.pow(10, dilExp); }

  function computeSetup(cellsPerWell, wells, moi, stockConc, volPerWellUL, excessPct) {
    const r = { tooDilute: false, foldConcentrate: 0, dilutionExp: null, dilutedConc: 0, dilutedUL: 0, dilutedMediumUL: 0 };
    const f = 1 + excessPct / 100;
    r.stockConc = stockConc;
    r.cfuPerWell = moi * cellsPerWell;
    r.totalCFU = r.cfuPerWell * wells * f;
    r.totalVolUL = volPerWellUL * wells * f;
    r.stockUL = r.totalCFU / stockConc * 1000;
    r.mediumUL = r.totalVolUL - r.stockUL;
    r.finalConc = r.totalCFU / (r.totalVolUL / 1000);
    if (r.stockUL > r.totalVolUL) {
      r.tooDilute = true; r.foldConcentrate = r.stockUL / r.totalVolUL;
    } else if (r.stockUL < 2) {
      let k = 1;
      while (r.stockUL * Math.pow(10, k) < 10 && k < 12) k++;
      if (r.stockUL * Math.pow(10, k) <= r.totalVolUL) {
        r.dilutionExp = k;
        r.dilutedConc = stockConc / Math.pow(10, k);
        r.dilutedUL = r.stockUL * Math.pow(10, k);
        r.dilutedMediumUL = r.totalVolUL - r.dilutedUL;
      }
    }
    return r;
  }
  function actualMOI(colonies, dilExp, platedUL, addedUL, cells) {
    const conc = cfuFromPlate(colonies, dilExp, platedUL);
    const cfu = conc * addedUL / 1000;
    return { conc, cfu, moi: cfu / cells };
  }
  const api = { parseNum, plain, sci, vol, cfuFromPlate, computeSetup, actualMOI };
  if (typeof module !== "undefined" && module.exports) module.exports = api; else root.MOI = api;
})(this);
