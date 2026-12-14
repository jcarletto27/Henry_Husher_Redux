# Henry_Husher_Redux
An attempt to rebuild the [Henry Husher supressor](https://odysee.com/Henry-Husher:0) for rifles with a mag tube like the Henry H001, but with a threaded barrel


## Two-Piece Rounded Rectangular Rimfire Monocore (OpenSCAD)

A parametric, two-piece OpenSCAD design featuring an open-ended outer sleeve and a removable, stepped-base monocore with clipped 60° cones. Engineered specifically for support-free vertical FDM printing in **PA6-CF** (carbon-fiber reinforced Nylon 6) for rimfire (.22 LR) applications.

> **Legal Notice:** In the United States, manufacturing a firearm suppressor is regulated under the National Firearms Act (NFA). You **must** obtain an approved ATF Form 1 *before* printing or fabricating any regulated components, and comply with all federal, state, and local laws regarding serialization and markings.

---

## Specifications

* **Overall Assembled Dimensions:** 30 mm (W) × 23 mm (H) × 180 mm (L)
* **Outer Profile:** Rounded rectangle (`4 mm` corner radius, `4 mm` wall thickness) with a `13 mm` diameter semicircular impression along the lower `-Y` face (`16 mm` offset from bore center)
* **Thread Mount:** 1/2-28 UNEF internal thread, `20 mm` deep, printed `-0.25 mm` undersized for tap chasing
* **Bore Diameter:** `7.4 mm` (provides alignment margin for .22 LR)
* **Baffle Stack:** 6× self-supporting clipped 60° cones (`2.5 mm` wall thickness, alternating 0°/180° clips) + `18 mm` blast chamber
* **Serviceability:** Slide-over `160 mm` outer sleeve locked to the monocore's `10 mm` retention collar via dual M3 fasteners; centered top/bottom cleaning windows on the monocore spine

---

## Exporting STLs

Use the `part` variable at the top of the `.scad` file to switch views, or export directly from the command line using OpenSCAD:

```bash
# Export the outer sleeve
openscad -o outer_sleeve.stl -D 'part="sleeve"' design.scad

# Export the removable monocore
openscad -o monocore.stl -D 'part="monocore"' design.scad

# Export both parts side-by-side in print orientation
openscad -o print_layout.stl -D 'part="print_layout"' design.scad
```

Available `part` modes:
* `"assembly"` — Preview of the sleeve seated on the stepped monocore base
* `"sleeve"` — Outer sleeve only
* `"monocore"` — Removable monocore only
* `"print_layout"` — Both parts arranged side-by-side for slicing

---

## Required Hardware & Tools

* **2× M3 × 20 mm Socket Head Cap Screws (SHCS)** (fits recessed `6.0 mm × 3.1 mm` counterbores on the `+Y` face)
* **2× M3 Hex Nuts** (fits recessed `5.7 mm` across-flats × `2.6 mm` traps on the `-Y` face)
* **1/2-28 UNEF Tap** (to chase the undersized printed threads to final spec)
* **Alignment Rod** (recommended to verify concentricity before use)

---

## PA6-CF Printing & Post-Processing Guidelines

* **Orientation:** Print both parts vertically as arranged in `print_layout`. All internal cones (60°) and the front cap roof taper (45°) are self-supporting—**do not use internal supports**.
* **Filament Prep:** Dry PA6-CF thoroughly before printing (typically 80–100°C for 6–12 hours, per manufacturer specs) and print directly from a heated dry box.
* **Slicer Settings:**
  * **Walls / Infill:** 100% walls (or 100% rectilinear infill) for maximum hoop and axial strength.
  * **Cooling:** Minimal to 0% part cooling fan to maximize Z-axis layer adhesion.
  * **Speed:** Print slowly at the upper end of the filament's recommended nozzle temperature range.
* **Annealing & Conditioning:**
  1. Anneal the printed parts (e.g., 80–100°C for 4–6 hours) to relieve internal stresses and increase heat deflection temperature.
  2. Allow the parts to moisture-condition naturally (or in a humid environment) after annealing; bone-dry PA6-CF is brittle, whereas conditioned nylon has significantly better impact resistance.
* **Thermal & Cleaning Notes:** Keep firing cadence moderate to avoid softening the blast chamber and first baffle. Periodically remove the M3 fasteners, slide off the outer sleeve, and scrape lead/wax/carbon buildup from the monocore.
