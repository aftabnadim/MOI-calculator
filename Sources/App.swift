import SwiftUI
import AppKit

@main
struct MOICalculatorApp: App {
    var body: some Scene {
        WindowGroup("MOI Calculator") {
            ContentView().frame(minWidth: 660, idealWidth: 700, minHeight: 760, idealHeight: 860)
        }
        .windowResizability(.contentMinSize)
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            SetupView().tabItem { Text("Infection setup") }
            VerifyView().tabItem { Text("Verify MOI") }
            HelpView().tabItem { Text("Formulas") }
        }
        .padding(.top, 8)
    }
}

// MARK: - reusable rows
struct NumField: View {
    let label: String
    @Binding var text: String
    var unit: String = ""
    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField("", text: $text)
                .multilineTextAlignment(.trailing)
                .textFieldStyle(.roundedBorder)
                .frame(width: 130)
                .foregroundColor(parseNum(text) == nil ? .red : .primary)
            Text(unit).foregroundStyle(.secondary).frame(width: 90, alignment: .leading)
        }
    }
}

struct ResultRow: View {
    let label: String
    let value: String
    var strong = false
    var body: some View {
        HStack {
            Text(label).foregroundStyle(strong ? .primary : .secondary)
            Spacer()
            Text(value).font(strong ? .title3.weight(.semibold) : .body).monospacedDigit().textSelection(.enabled)
        }
    }
}

struct Note: View {
    let text: String
    var color: Color = .orange
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(color)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .background(color.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
    }
}

// MARK: - Setup
struct SetupView: View {
    @AppStorage("cellsPerWell") var cellsPerWell = "1e5"
    @AppStorage("wells") var wells = "6"
    @AppStorage("moi") var moi = "10"
    @AppStorage("concMode") var concMode = 0
    @AppStorage("conc") var conc = "1e9"
    @AppStorage("od") var od = "0.5"
    @AppStorage("odFactor") var odFactor = "8e8"
    @AppStorage("colonies") var colonies = "50"
    @AppStorage("dilExp") var dilExp = "7"
    @AppStorage("platedVol") var platedVol = "100"
    @AppStorage("volPerWell") var volPerWell = "500"
    @AppStorage("excess") var excess = "10"
    @State private var copied = false

    var stockConc: Double? {
        switch concMode {
        case 1: if let a = parseNum(od), let b = parseNum(odFactor) { return a * b }
        case 2: if let c = parseNum(colonies), let d = parseNum(dilExp), let v = parseNum(platedVol), v > 0 {
                    return cfuFromPlate(colonies: c, dilExp: d, platedUL: v) }
        default: return parseNum(conc)
        }
        return nil
    }

    var result: SetupResult? {
        guard let c = parseNum(cellsPerWell), let n = parseNum(wells), let m = parseNum(moi),
              let s = stockConc, let v = parseNum(volPerWell), let e = parseNum(excess),
              c > 0, n > 0, m > 0, s > 0, v > 0, e >= 0 else { return nil }
        return computeSetup(cellsPerWell: c, wells: n, moi: m, stockConc: s, volPerWellUL: v, excessPct: e)
    }

    var body: some View {
        Form {
            Section("Host cells") {
                NumField(label: "Cells per well", text: $cellsPerWell, unit: "cells")
                NumField(label: "Number of wells", text: $wells, unit: "wells")
                NumField(label: "Target MOI", text: $moi, unit: "CFU / cell")
            }
            Section("Bacterial stock") {
                Picker("Concentration from", selection: $concMode) {
                    Text("Known CFU/mL").tag(0); Text("OD₆₀₀").tag(1); Text("Plate count").tag(2)
                }.pickerStyle(.segmented)
                switch concMode {
                case 1:
                    NumField(label: "OD₆₀₀ of stock", text: $od, unit: "")
                    NumField(label: "CFU/mL per 1.0 OD₆₀₀", text: $odFactor, unit: "CFU/mL")
                    Text("The OD-to-CFU factor depends on strain, growth phase and spectrophotometer. Calibrate it by plating for your strain.")
                        .font(.caption).foregroundStyle(.secondary)
                case 2:
                    NumField(label: "Colonies counted", text: $colonies, unit: "CFU")
                    NumField(label: "Plated dilution 10⁻ⁿ, n =", text: $dilExp, unit: "")
                    NumField(label: "Volume plated", text: $platedVol, unit: "µL")
                default:
                    NumField(label: "Stock concentration", text: $conc, unit: "CFU/mL")
                }
                if let s = stockConc { ResultRow(label: "Stock concentration used", value: sci(s) + " CFU/mL") }
            }
            Section("Infection medium") {
                NumField(label: "Volume per well", text: $volPerWell, unit: "µL")
                NumField(label: "Extra volume (pipetting excess)", text: $excess, unit: "%")
            }
            Section("Result") {
                if let r = result {
                    ResultRow(label: "Bacteria per well", value: sci(r.cfuPerWell) + " CFU")
                    ResultRow(label: "Master mix volume", value: vol(r.totalVolUL))
                    ResultRow(label: "Final concentration in mix", value: sci(r.finalConc) + " CFU/mL")
                    Divider()
                    if r.tooDilute {
                        Note(text: "Stock is too dilute: \(vol(r.stockUL)) of stock is needed but the mix is only \(vol(r.totalVolUL)). Concentrate the bacteria at least \(plain(r.foldConcentrate, sig: 3))-fold by centrifugation and resuspension, or lower the target MOI.", color: .red)
                    } else if let k = r.dilutionExp {
                        Note(text: "Only \(vol(r.stockUL)) of stock would be needed, which is too small to pipette accurately. Make a 1:\(plain(pow(10, Double(k)))) dilution of the stock first (\(sci(r.dilutedConc)) CFU/mL).")
                        ResultRow(label: "Diluted suspension (1:\(plain(pow(10, Double(k)))))", value: vol(r.dilutedUL), strong: true)
                        ResultRow(label: "Medium", value: vol(r.dilutedMediumUL), strong: true)
                    } else {
                        if r.stockUL < 2 {
                            Note(text: "Less than 2 µL of stock is needed. Consider making a larger mix to improve pipetting accuracy.")
                        }
                        ResultRow(label: "Bacterial stock", value: vol(r.stockUL), strong: true)
                        ResultRow(label: "Medium", value: vol(r.mediumUL), strong: true)
                    }
                    Text("Add \(vol(Double(parseNum(volPerWell) ?? 0))) of the mix to each well.")
                        .foregroundStyle(.secondary)
                    HStack {
                        Spacer()
                        Button(copied ? "Copied" : "Copy protocol") { copyProtocol(r) }
                    }
                } else {
                    Text("Enter positive numbers in every field. Accepted formats: 1e8, 2x10^8, 2×10^8, 0.5 or 0,5.")
                        .foregroundColor(.red)
                }
            }
        }
        .formStyle(.grouped)
    }

    func copyProtocol(_ r: SetupResult) {
        var lines = [
            "MOI infection setup (\(Date().formatted(date: .abbreviated, time: .shortened)))",
            "Cells per well: \(sci(parseNum(cellsPerWell) ?? 0)); wells: \(wells); target MOI: \(moi)",
            "Stock: \(sci(r.stockConc)) CFU/mL",
            "Bacteria per well: \(sci(r.cfuPerWell)) CFU",
            "Master mix: \(vol(r.totalVolUL)) (\(excess)% excess), \(sci(r.finalConc)) CFU/mL",
        ]
        if r.tooDilute { lines.append("Stock too dilute: concentrate ≥ \(plain(r.foldConcentrate, sig: 3))-fold.") }
        else if let k = r.dilutionExp {
            lines.append("Dilute stock 1:\(plain(pow(10, Double(k)))) → \(sci(r.dilutedConc)) CFU/mL")
            lines.append("Mix: \(vol(r.dilutedUL)) diluted bacteria + \(vol(r.dilutedMediumUL)) medium")
        } else { lines.append("Mix: \(vol(r.stockUL)) stock + \(vol(r.mediumUL)) medium") }
        lines.append("Add \(volPerWell) µL per well.")
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lines.joined(separator: "\n"), forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copied = false }
    }
}

// MARK: - Verify
struct VerifyView: View {
    @AppStorage("moi") var targetMOI = "10"
    @AppStorage("vCells") var cells = "1e5"
    @AppStorage("vAdded") var added = "500"
    @AppStorage("vColonies") var colonies = "100"
    @AppStorage("vDilExp") var dilExp = "4"
    @AppStorage("vPlated") var plated = "100"

    var body: some View {
        Form {
            Section("Back-plating of the inoculum") {
                NumField(label: "Colonies counted", text: $colonies, unit: "CFU")
                NumField(label: "Plated dilution 10⁻ⁿ, n =", text: $dilExp, unit: "")
                NumField(label: "Volume plated", text: $plated, unit: "µL")
            }
            Section("Infection") {
                NumField(label: "Inoculum added per well", text: $added, unit: "µL")
                NumField(label: "Cells per well", text: $cells, unit: "cells")
                NumField(label: "Target MOI", text: $targetMOI, unit: "")
            }
            Section("Actual MOI") {
                if let c = parseNum(colonies), let d = parseNum(dilExp), let p = parseNum(plated),
                   let a = parseNum(added), let n = parseNum(cells), p > 0, n > 0 {
                    let r = actualMOI(colonies: c, dilExp: d, platedUL: p, addedUL: a, cells: n)
                    ResultRow(label: "Inoculum concentration", value: sci(r.conc) + " CFU/mL")
                    ResultRow(label: "Bacteria added per well", value: sci(r.cfu) + " CFU")
                    ResultRow(label: "Actual MOI", value: plain(r.moi, sig: 3), strong: true)
                    if let t = parseNum(targetMOI), t > 0 {
                        ResultRow(label: "Relative to target", value: plain(100 * r.moi / t, sig: 3) + " %")
                    }
                    if c < 30 || c > 300 {
                        Note(text: "Counts outside 30–300 colonies per plate are statistically less reliable.")
                    }
                } else {
                    Text("Enter valid numbers in every field.").foregroundColor(.red)
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Help
struct HelpView: View {
    var body: some View {
        Form {
            Section("Definitions") {
                Text("MOI (multiplicity of infection) = bacteria added (CFU) ÷ host cells.")
                Text("Bacteria per well = MOI × cells per well.")
                Text("Master mix volume = volume per well × wells × (1 + excess/100).")
                Text("Stock volume = bacteria needed in the mix ÷ stock concentration.")
                Text("Plate count: CFU/mL = colonies ÷ volume plated (mL) × 10ⁿ for the 10⁻ⁿ dilution.")
                Text("Actual MOI = (CFU/mL of inoculum × volume added) ÷ cells per well.")
            }
            Section("Notes") {
                Text("Count host cells on the day of infection, not from the seeding number, when cells have divided.")
                Text("Always back-plate the inoculum to confirm the delivered MOI.")
                Text("Numbers can be typed as 1e8, 2x10^8, 2×10^8; a single comma is read as a decimal comma.")
            }
        }
        .formStyle(.grouped)
    }
}
