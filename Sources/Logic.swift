import Foundation

/// Parses "1e8", "2.5E7", "2x10^8", "2×10^8", "10^6", "1,000,000".
func parseNum(_ s: String) -> Double? {
    var t = s.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "\u{2009}", with: "")
    // a single comma with no dot is a decimal comma (Swedish style, "0,5"); otherwise commas group thousands
    let commas = t.filter { $0 == "," }.count
    if commas == 1 && !t.contains(".") { t = t.replacingOccurrences(of: ",", with: ".") }
    else { t = t.replacingOccurrences(of: ",", with: "") }
    t = t.replacingOccurrences(of: "×", with: "x").replacingOccurrences(of: "X", with: "x")
        .replacingOccurrences(of: "*", with: "x")
    if t.isEmpty { return nil }
    if let r = t.range(of: "x10^") {
        let m = String(t[..<r.lowerBound]), e = String(t[r.upperBound...])
        guard let mv = Double(m), let ev = Double(e) else { return nil }
        return mv * pow(10, ev)
    }
    if t.hasPrefix("10^") {
        guard let ev = Double(t.dropFirst(3)) else { return nil }
        return pow(10, ev)
    }
    guard let v = Double(t), v.isFinite else { return nil }
    return v
}

private let supers: [Character: Character] = ["0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵",
                                              "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹", "-": "⁻"]

func plain(_ v: Double, sig: Int = 4) -> String {
    let f = NumberFormatter()
    f.usesSignificantDigits = true; f.maximumSignificantDigits = sig; f.minimumSignificantDigits = 1
    f.numberStyle = .decimal; f.usesGroupingSeparator = true
    f.locale = Locale(identifier: "en_US_POSIX"); f.decimalSeparator = "."; f.groupingSeparator = "\u{2009}"
    return f.string(from: NSNumber(value: v)) ?? "\(v)"
}

/// Plain for 0.01–99,999, scientific otherwise.
func sci(_ v: Double) -> String {
    guard v.isFinite else { return "—" }
    if v == 0 { return "0" }
    let a = abs(v)
    if a >= 0.01 && a < 100_000 { return plain(v) }
    let e = Int(floor(log10(a)))
    let m = v / pow(10, Double(e))
    return String(format: "%.2f", m) + " × 10" + String(String(e).compactMap { supers[$0] })
}

/// Volume given in µL, shown in µL or mL.
func vol(_ uL: Double) -> String {
    guard uL.isFinite else { return "—" }
    return uL >= 1000 ? plain(uL / 1000) + " mL" : plain(uL) + " µL"
}

/// CFU/mL from colonies on a plate of `platedUL` µL from the 10^-dilExp dilution.
func cfuFromPlate(colonies: Double, dilExp: Double, platedUL: Double) -> Double {
    colonies / (platedUL / 1000) * pow(10, dilExp)
}

struct SetupResult {
    var cfuPerWell = 0.0, totalCFU = 0.0, totalVolUL = 0.0
    var stockUL = 0.0, mediumUL = 0.0, finalConc = 0.0, stockConc = 0.0
    var tooDilute = false, foldConcentrate = 0.0
    var dilutionExp: Int? = nil, dilutedConc = 0.0, dilutedUL = 0.0, dilutedMediumUL = 0.0
}

func computeSetup(cellsPerWell: Double, wells: Double, moi: Double, stockConc: Double,
                  volPerWellUL: Double, excessPct: Double) -> SetupResult {
    var r = SetupResult()
    let f = 1 + excessPct / 100
    r.stockConc = stockConc
    r.cfuPerWell = moi * cellsPerWell
    r.totalCFU = r.cfuPerWell * wells * f
    r.totalVolUL = volPerWellUL * wells * f
    r.stockUL = r.totalCFU / stockConc * 1000
    r.mediumUL = r.totalVolUL - r.stockUL
    r.finalConc = r.totalCFU / (r.totalVolUL / 1000)
    if r.stockUL > r.totalVolUL {
        r.tooDilute = true
        r.foldConcentrate = r.stockUL / r.totalVolUL
    } else if r.stockUL < 2 {
        var k = 1
        while r.stockUL * pow(10, Double(k)) < 10 && k < 12 { k += 1 }
        if r.stockUL * pow(10, Double(k)) <= r.totalVolUL {
            r.dilutionExp = k
            r.dilutedConc = stockConc / pow(10, Double(k))
            r.dilutedUL = r.stockUL * pow(10, Double(k))
            r.dilutedMediumUL = r.totalVolUL - r.dilutedUL
        }
    }
    return r
}

/// Actual MOI from back-plating the inoculum that was added.
func actualMOI(colonies: Double, dilExp: Double, platedUL: Double, addedUL: Double, cells: Double) -> (conc: Double, cfu: Double, moi: Double) {
    let c = cfuFromPlate(colonies: colonies, dilExp: dilExp, platedUL: platedUL)
    let cfu = c * addedUL / 1000
    return (c, cfu, cfu / cells)
}
