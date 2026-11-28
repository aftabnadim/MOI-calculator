(function () {
  const M = window.MOI, P = M.parseNum;
  const store = window.localStorage;
  const inputs = [...document.querySelectorAll("input[data-k]")];
  const val = k => { const el = document.querySelector(`input[data-k="${k}"]`); return el ? P(el.value) : null; };
  const raw = k => { const el = document.querySelector(`input[data-k="${k}"]`); return el ? el.value : ""; };
  let concMode = Number(store.getItem("moi.concMode") || 0);

  // restore saved inputs; keep fields sharing a key (Target MOI) in sync
  inputs.forEach(el => {
    const s = store.getItem("moi." + el.dataset.k);
    if (s !== null) el.value = s;
    el.setAttribute("inputmode", "decimal"); el.setAttribute("autocomplete", "off");
    el.addEventListener("input", () => {
      store.setItem("moi." + el.dataset.k, el.value);
      inputs.filter(o => o !== el && o.dataset.k === el.dataset.k).forEach(o => o.value = el.value);
      update();
    });
  });

  document.querySelectorAll(".tab").forEach(b => b.addEventListener("click", () => {
    document.querySelectorAll(".tab").forEach(x => x.classList.toggle("active", x === b));
    document.querySelectorAll(".panel").forEach(p => p.classList.toggle("active", p.id === b.dataset.tab));
  }));
  document.querySelectorAll("#concMode button").forEach(b => b.addEventListener("click", () => {
    concMode = Number(b.dataset.m); store.setItem("moi.concMode", concMode); update();
  }));

  const esc = s => String(s).replace(/[&<>]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" }[c]));
  const row = (l, v, strong) => `<div class="row${strong ? " strong" : ""}"><span>${esc(l)}</span><b>${esc(v)}</b></div>`;
  const note = (t, red) => `<div class="note${red ? " red" : ""}">⚠ ${esc(t)}</div>`;

  function stockConc() {
    if (concMode === 1) { const a = val("od"), b = val("odFactor"); return a !== null && b !== null ? a * b : null; }
    if (concMode === 2) {
      const c = val("colonies"), d = val("dilExp"), v = val("platedVol");
      return c !== null && d !== null && v ? M.cfuFromPlate(c, d, v) : null;
    }
    return val("conc");
  }
  let lastProtocol = "";

  function update() {
    inputs.forEach(el => el.classList.toggle("bad", P(el.value) === null));
    document.querySelectorAll("#concMode button").forEach(b => b.classList.toggle("on", Number(b.dataset.m) === concMode));
    document.querySelectorAll(".mode").forEach(d => d.hidden = Number(d.dataset.m) !== concMode);
    const s = stockConc();
    document.getElementById("stockUsed").textContent = s !== null ? M.sci(s) + " CFU/mL" : "—";

    const c = val("cellsPerWell"), n = val("wells"), m = val("moi"), v = val("volPerWell"), e = val("excess");
    const out = document.getElementById("setupOut");
    if ([c, n, m, s, v].some(x => x === null || x <= 0) || e === null || e < 0) {
      out.innerHTML = `<p class="err">Enter positive numbers in every field. Accepted formats: 1e8, 2x10^8, 2×10^8, 0.5 or 0,5.</p>`;
    } else {
      const r = M.computeSetup(c, n, m, s, v, e);
      let h = row("Bacteria per well", M.sci(r.cfuPerWell) + " CFU") + row("Master mix volume", M.vol(r.totalVolUL)) +
              row("Final concentration in mix", M.sci(r.finalConc) + " CFU/mL") + "<hr>";
      const lines = [`MOI infection setup (${new Date().toLocaleString()})`,
        `Cells per well: ${M.sci(c)}; wells: ${raw("wells")}; target MOI: ${raw("moi")}`,
        `Stock: ${M.sci(r.stockConc)} CFU/mL`, `Bacteria per well: ${M.sci(r.cfuPerWell)} CFU`,
        `Master mix: ${M.vol(r.totalVolUL)} (${raw("excess")}% excess), ${M.sci(r.finalConc)} CFU/mL`];
      if (r.tooDilute) {
        h += note(`Stock is too dilute: ${M.vol(r.stockUL)} of stock is needed but the mix is only ${M.vol(r.totalVolUL)}. Concentrate the bacteria at least ${M.plain(r.foldConcentrate, 3)}-fold by centrifugation and resuspension, or lower the target MOI.`, true);
        lines.push(`Stock too dilute: concentrate ≥ ${M.plain(r.foldConcentrate, 3)}-fold.`);
      } else if (r.dilutionExp !== null) {
        const d = M.plain(Math.pow(10, r.dilutionExp));
        h += note(`Only ${M.vol(r.stockUL)} of stock would be needed, which is too small to pipette accurately. Make a 1:${d} dilution of the stock first (${M.sci(r.dilutedConc)} CFU/mL).`);
        h += row(`Diluted suspension (1:${d})`, M.vol(r.dilutedUL), true) + row("Medium", M.vol(r.dilutedMediumUL), true);
        lines.push(`Dilute stock 1:${d} → ${M.sci(r.dilutedConc)} CFU/mL`, `Mix: ${M.vol(r.dilutedUL)} diluted bacteria + ${M.vol(r.dilutedMediumUL)} medium`);
      } else {
        if (r.stockUL < 2) h += note("Less than 2 µL of stock is needed. Consider making a larger mix to improve pipetting accuracy.");
        h += row("Bacterial stock", M.vol(r.stockUL), true) + row("Medium", M.vol(r.mediumUL), true);
        lines.push(`Mix: ${M.vol(r.stockUL)} stock + ${M.vol(r.mediumUL)} medium`);
      }
      lines.push(`Add ${raw("volPerWell")} µL per well.`);
      lastProtocol = lines.join("\n");
      h += `<p class="hint">Add ${M.vol(v)} of the mix to each well.</p><button id="copyBtn">Copy protocol</button>`;
      out.innerHTML = h;
      document.getElementById("copyBtn").onclick = async (ev) => {
        try { await navigator.clipboard.writeText(lastProtocol); ev.target.textContent = "Copied"; }
        catch (err) { ev.target.textContent = "Copy not permitted"; }
        setTimeout(() => { ev.target.textContent = "Copy protocol"; }, 1500);
      };
    }

    const vc = val("vColonies"), vd = val("vDilExp"), vp = val("vPlated"), va = val("vAdded"), vn = val("vCells"), t = val("moi");
    const vo = document.getElementById("verifyOut");
    if ([vc, vd, vp, va, vn].some(x => x === null) || vp <= 0 || vn <= 0) {
      vo.innerHTML = `<p class="err">Enter valid numbers in every field.</p>`;
    } else {
      const r = M.actualMOI(vc, vd, vp, va, vn);
      let h = row("Inoculum concentration", M.sci(r.conc) + " CFU/mL") + row("Bacteria added per well", M.sci(r.cfu) + " CFU") +
              row("Actual MOI", M.plain(r.moi, 3), true);
      if (t !== null && t > 0) h += row("Relative to target", M.plain(100 * r.moi / t, 3) + " %");
      if (vc < 30 || vc > 300) h += note("Counts outside 30–300 colonies per plate are statistically less reliable.");
      vo.innerHTML = h;
    }
  }
  update();

  // install prompt (Chrome/Edge on Android and Windows)
  let deferred = null;
  window.addEventListener("beforeinstallprompt", e => { e.preventDefault(); deferred = e; document.getElementById("installBtn").hidden = false; });
  document.getElementById("installBtn").addEventListener("click", async () => {
    if (!deferred) return;
    deferred.prompt(); await deferred.userChoice; deferred = null;
    document.getElementById("installBtn").hidden = true;
  });
  if ("serviceWorker" in navigator) navigator.serviceWorker.register("sw.js");
})();
