# MOI Calculator

<img src="assets/icon.png" width="128" alt="MOI Calculator icon">

macOS app, v1.0

A native macOS app (SwiftUI, universal: Apple Silicon and Intel, macOS 13 Ventura or later) for setting up bacterial infections at a chosen multiplicity of infection (MOI).

## Installing

1. Download `MOI_Calculator.zip` from the latest release on the [Releases page](../../releases/latest) and double-click it. This unpacks `MOI Calculator.app`.
2. Drag `MOI Calculator.app` into this folder or into `/Applications`.
3. On first launch, right-click (or Control-click) the app and choose **Open**, then **Open** again. The app is ad-hoc signed, not notarised by Apple, so Gatekeeper asks once. If macOS still blocks it, go to System Settings → Privacy & Security and click **Open Anyway**.

## What it does

**Infection setup tab.** Enter cells per well, number of wells and target MOI. Give the bacterial stock concentration in one of three ways: directly in CFU/mL, from OD600 with a strain-specific CFU-per-OD factor, or from a plate count (colonies, dilution 10^-n, volume plated). Enter the volume of infection medium per well and a pipetting excess in %. The app returns bacteria per well, master-mix volume, final CFU/mL in the mix, and the volumes of stock and medium. If less than 2 µL of stock would be needed, it proposes a 10-fold serial dilution step. If the stock is too dilute to fit in the mix, it says how many fold to concentrate. "Copy protocol" puts a text summary on the clipboard for the lab notebook.

**Verify MOI tab.** From back-plating of the inoculum (colonies, dilution, volume plated, volume added per well, cells per well), it calculates the MOI that was actually delivered and expresses it as a percentage of the target.

**Formulas tab.** Lists every equation used.

Inputs are remembered between sessions. Numbers can be typed as `1e8`, `2x10^8`, `2×10^8`, `0.5` or `0,5`.

## Formulas

- Bacteria per well = MOI × cells per well
- Master-mix volume = volume per well × wells × (1 + excess/100)
- Stock volume = (bacteria per well × wells × (1 + excess/100)) ÷ stock CFU/mL
- Plate count: CFU/mL = colonies ÷ volume plated (mL) × 10^n
- Actual MOI = inoculum CFU/mL × volume added (mL) ÷ cells per well

## Building from source

Requires the Xcode command-line tools (`xcode-select --install`).

    ./test.sh     # 14 unit tests of the calculation logic
    ./build.sh    # builds build/MOI Calculator.app (universal, ad-hoc signed)

| Path | Contents |
|---|---|
| `Sources/Logic.swift` | number parsing, formatting and all MOI calculations |
| `Sources/App.swift` | SwiftUI interface (Infection setup, Verify MOI, Formulas) |
| `Tests/main.swift` | unit tests: parsing, master-mix volumes, dilution suggestion, too-dilute warning, plate counts, actual MOI |
| `Info.plist` | app bundle metadata |
| `assets/icon.png` | 1024 px app icon |
