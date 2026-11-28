// Same checks as Tests/main.swift, run against docs/logic.js:  node Tests/logic.test.js
const M = require("../docs/logic.js");
let fails = 0, n = 0;
function check(name, a, b) {
  n++; const ok = a !== null && Math.abs(a - b) <= 1e-9 * Math.max(1, Math.abs(b));
  if (!ok) fails++; console.log(ok ? "PASS" : "FAIL", name, a, "expected", b);
}
function eq(name, a, b) { n++; const ok = a === b; if (!ok) fails++; console.log(ok ? "PASS" : "FAIL", name, JSON.stringify(a), "expected", JSON.stringify(b)); }
check("parse 1e8", M.parseNum("1e8"), 1e8);
check("parse 2x10^8", M.parseNum("2x10^8"), 2e8);
check("parse 2.5×10^7", M.parseNum("2.5 × 10^7"), 2.5e7);
check("parse 10^6", M.parseNum("10^6"), 1e6);
check("parse 1,000,000", M.parseNum("1,000,000"), 1e6);
check("parse 0,5", M.parseNum("0,5"), 0.5);
check("parse 1.5e8", M.parseNum("1.5e8"), 1.5e8);
eq("parse bad", M.parseNum("abc"), null);
let r = M.computeSetup(1e5, 6, 10, 1e9, 500, 10);
check("cfu/well", r.cfuPerWell, 1e6); check("total vol", r.totalVolUL, 3300);
check("stock uL", r.stockUL, 6.6); check("medium uL", r.mediumUL, 3293.4); check("final conc", r.finalConc, 2e6);
r = M.computeSetup(1e5, 6, 1, 1e9, 500, 10);
eq("MOI1 dilution exp", r.dilutionExp, 2); check("MOI1 diluted uL", r.dilutedUL, 66); check("MOI1 medium", r.dilutedMediumUL, 3234);
r = M.computeSetup(1e5, 6, 100, 1e6, 500, 10);
eq("too dilute", r.tooDilute, true); check("fold", r.foldConcentrate, 20);
check("plate cfu", M.cfuFromPlate(50, 7, 100), 5e9);
check("actual MOI", M.actualMOI(80, 4, 100, 500, 1e5).moi, 40);
eq("sci 2.5e8", M.sci(2.5e8), "2.50 × 10⁸");
eq("sci 1.2e-4", M.sci(0.00012), "1.20 × 10⁻⁴");
eq("vol 6.6", M.vol(6.6), "6.6 µL");
eq("vol 3293.4", M.vol(3293.4), "3.293 mL");
console.log(`${n - fails}/${n} passed`);
process.exit(fails ? 1 : 0);
