# MOI Calculator

<img src="assets/icon.png" width="128" alt="MOI Calculator icon">

A calculator for setting up bacterial infections of cultured cells at a chosen multiplicity of infection (MOI), and for checking the MOI actually delivered by back-plating. It is available as a native macOS app and as an installable web app for Windows, Android, Linux, iPhone and iPad. Both versions use the same formulas and pass the same unit tests.

| Platform | How to get it |
|---|---|
| **macOS** 13 Ventura or later (Apple Silicon and Intel) | Download [`dist/MOI_Calculator.zip`](dist/MOI_Calculator.zip), unpack, move `MOI Calculator.app` to Applications |
| **Windows** 10/11 | Open the [web app](https://aftabnadim.github.io/MOI-calculator/) in Edge or Chrome and click **Install app** (or the install icon in the address bar) |
| **Android** | Open the [web app](https://aftabnadim.github.io/MOI-calculator/) in Chrome and tap **Install app** (or menu ⋮ → *Add to Home screen* → *Install*) |
| **iPhone / iPad** | Open the [web app](https://aftabnadim.github.io/MOI-calculator/) in **Safari**, tap **Share** (square with arrow) → **Add to Home Screen** → **Add** |

The installed web app opens in its own window with its own icon, keeps your inputs between sessions, and works offline after the first visit.

### First launch on macOS

The macOS app is ad-hoc signed but not notarised by Apple, so Gatekeeper asks once. Right-click (or Control-click) the app, choose **Open**, then **Open** again. If macOS still blocks it, go to System Settings → Privacy & Security and click **Open Anyway**.

## What it does

**Infection setup.** Enter cells per well, number of wells and target MOI. Give the bacterial stock concentration in one of three ways: directly in CFU/mL, from OD600 with a strain-specific CFU-per-OD factor, or from a plate count (colonies, dilution 10^-n, volume plated). Then enter the infection-medium volume per well and a pipetting excess in %. The calculator returns bacteria per well, master-mix volume, final CFU/mL in the mix, and the volumes of stock and medium to combine. If less than 2 µL of stock would be needed, it proposes a 10-fold serial dilution step first. If the stock is too dilute to fit in the mix, it states how many fold to concentrate. **Copy protocol** puts a text summary on the clipboard for the lab notebook.

**Verify MOI.** From back-plating of the inoculum (colonies, dilution, volume plated, volume added per well, cells per well), it calculates the MOI actually delivered and its percentage of the target. It flags plate counts outside 30–300 colonies.

**Formulas.** Lists every equation used.

Numbers can be typed as `1e8`, `2x10^8`, `2×10^8`, `0.5` or `0,5`. A single comma is read as a decimal comma.

## Formulas

- Bacteria per well = MOI × cells per well
- Master-mix volume = volume per well × wells × (1 + excess/100)
- Stock volume = (bacteria per well × wells × (1 + excess/100)) ÷ stock CFU/mL
- Plate count: CFU/mL = colonies ÷ volume plated (mL) × 10^n
- Actual MOI = inoculum CFU/mL × volume added (mL) ÷ cells per well

## Repository layout

| Path | Contents |
|---|---|
| `Sources/Logic.swift` | macOS: number parsing, formatting and all MOI calculations |
| `Sources/App.swift` | macOS: SwiftUI interface (Infection setup, Verify MOI, Formulas) |
| `docs/` | web app served by GitHub Pages: `index.html`, `app.js` (interface), `logic.js` (calculations, a line-by-line port of `Logic.swift`), `style.css`, `manifest.webmanifest` and `sw.js` (offline install) |
| `Tests/main.swift` | unit tests for the Swift logic |
| `Tests/logic.test.js` | the same unit tests for the JavaScript logic |
| `dist/MOI_Calculator.zip` | prebuilt macOS app |
| `build.sh`, `test.sh`, `Info.plist` | macOS build and test scripts, bundle metadata |
| `assets/icon.png` | 1024 px app icon |

## Building and testing

macOS app (requires the Xcode command-line tools, `xcode-select --install`):

    ./test.sh     # unit tests of the Swift calculation logic
    ./build.sh    # builds build/MOI Calculator.app (universal, ad-hoc signed)

Web app logic (requires Node.js):

    node Tests/logic.test.js

To try the web app locally, serve the `docs/` folder with any static server, for example `python3 -m http.server -d docs`, and open http://localhost:8000. When you change a file in `docs/`, bump `VERSION` in `docs/sw.js` so installed copies pick up the update.

When changing a formula, edit both `Sources/Logic.swift` and `docs/logic.js` and run both test suites.
