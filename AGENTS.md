# AGENTS.md

Instructions for AI coding agents working in this repository. These apply to every agent (Claude Code, Codex, Copilot, Cursor, Gemini, etc.). Keep this file and everything under `.agents/` tool-neutral: no vendor-specific syntax, commands, or file paths.

## Project

Open-source room presence sensor built on ESPHome.

- **MCU:** Seeed Studio XIAO ESP32-S3
- **Core sensor:** Hi-Link HLK-LD2460 24 GHz mmWave presence radar (UART)
- **Optional add-ons:** STEMMA QT/Qwiic breakouts on one I²C chain: Adafruit VEML7700 (ambient light) and Adafruit SCD-40 (CO₂), or clones with the same layout. No PIR: the radar covers motion.
- **Hardware design:** KiCad (PCB) and OpenSCAD (3D-printed enclosure and the shared skeleton layout)
- **Repository:** <https://github.com/joshuata/impresence-esphome>. Use this URL for `dashboard_import` package URLs, the web installer and any other links back to the project.
- **Goal:** meet the [Made for ESPHome checklist](https://github.com/esphome/devices.esphome.io/blob/main/.github/made-for-esphome-checklist.md). Treat it as the acceptance criteria; re-read it before changing firmware, docs, or release process.

## Repository layout (target)

```text
firmware/            ESPHome configuration
  presence.yaml      Main device config (what users adopt / flash)
  boards/            Board package: XIAO pin-to-GPIO substitutions and platform settings
  packages/          One package per optional add-on (light, co2)
hardware/
  openscad/          OpenSCAD source: skeleton.scad (shared layout), enclosure.scad, wedge.scad, parts.scad, export scripts
  kicad/             KiCad project for the main PCB (schematic, board, project library, build scripts)
  pcb/               Fabrication outputs: Gerber/drill zip, BOM, pick-and-place
  enclosure/         Print outputs: OrcaSlicer 3MF with print settings, STL, single-file SCAD for MakerWorld
docs/                Images, wiring diagrams, web installer page
.agents/plans/       Active implementation plans (see below)
  archived/          Completed plans
.agents/skills/      Generic agent skills (see below)
AGENTS.md            This file
README.md            User-facing documentation
```

Create directories as they are needed; do not add empty placeholders.

## Board compatibility

The XIAO ESP32-S3 is the only supported board. Don't mention other boards in the README or user-facing docs. Do avoid any design decision that would stop us from adding XIAO ESP32-C6 support later:

- **PCB:** route only to the 14 edge pins (D0–D10, 5V, 3V3, GND), which sit in the same positions across XIAO boards. Don't use the bottom-side pads. Label nets by XIAO pin name (`D0`, `D6`, …), not GPIO number.
- **Firmware:** reference pins only through substitutions defined in the board package (`firmware/boards/`). Shared config must not hard-code GPIOs or board-specific options, so a C6 package can be added later.
- **Framework:** use ESP-IDF.
- **Peripherals:** when assigning pins or choosing features, check that the C6 has an equivalent: UART count, BLE for Improv, ADC on the chosen pin, and no conflict with C6 strapping or internally used pins. If an S3-only choice is clearly better, it's allowed, but flag the trade-off to the user first.

## Conventions

### Firmware (ESPHome YAML)

- The main config must work with **no add-ons installed**. Each add-on lives in its own file under `firmware/packages/` and is enabled by including the package.
- Keep `esphome.project` name/version, `dashboard_import`, and Wi-Fi provisioning settings in line with the Made for ESPHome checklist.
- Never commit secrets. Use `!secret` references; real `secrets.yaml` files are git-ignored.
- Use substitutions for pins and names so alternative board variants only change substitutions.
- Validate every change with `esphome config firmware/presence.yaml` before considering it done. Compile (`esphome compile ...`) when touching components or platform settings.
- The LD2460 uses ESPHome's native `ld2460` component ([docs](https://next.esphome.io/components/sensor/ld2460/)). It is currently only on the dev channel. Assume it will be in a stable ESPHome release before this project ships, so build against the dev/beta channel during development. Don't add workarounds or an external component for it. Once it ships, set the minimum ESPHome version in the README.
- Take config keys from the ESPHome docs for the version you are targeting; don't guess them. The same applies to add-on sensor components.

### Hardware (OpenSCAD and KiCad)

- **OpenSCAD:** the mechanical design is plain OpenSCAD in `hardware/openscad/`, committed directly. Build with the OpenSCAD nightly/snapshot and `--backend=manifold`.
  - `skeleton.scad` is the single source of every shared dimension: component sizes, PCB layout, case, fasteners, mount interface, antenna and cable values, plus the derived values. Other files `include` it; never redefine a skeleton value elsewhere. Part-specific values (e.g. `case_press_fit`, exit toggles) live at the top of the part's own file.
  - Name every value someone is likely to change or that other parts depend on. Derive values by expression instead of retyping a number that already exists. Note the source of measured or datasheet values in a comment next to them.
  - Coordinates are skeleton coordinates (origin at the radar centre on the PCB front, x right, y up, z toward the room). Model parts in place; only the export lays them out for printing.
  - `parts.scad` holds reference models of the bought parts for fit checks. Nothing printed may depend on them.
  - **Customizer / MakerWorld:** the model must stay usable in MakerWorld's Parametric Model Maker, which takes one `.scad` file with no local includes. `mise run enclosure` flattens each printable model (`enclosure.scad`, `wedge.scad`) into `hardware/enclosure/presence-<name>.scad` (`scripts/flatten_scad.py`); never edit those files by hand. Accessories must not `use` another printable model (its top-level code would come along); share geometry through `parts.scad` (e.g. `case_envelope()`). Rules: only values a builder should tune are Customizer parameters, as literals with a description comment on the line above and a range (`// [min:step:max]`) or dropdown after, grouped in `/* [Section] */` blocks; everything else goes under `/* [Hidden] */`. All parameters come before the first module (`use` files are appended at the end). Toggles are booleans. Printable parts are `mw_plate_1()`, `mw_plate_2()`, … (centred on the origin, in print orientation, resting on z = 0) and `mw_assembly_view()` is the preview. Don't include libraries other than MakerWorld's bundled ones.
  - After a change, render every part and check for collisions with the reference models (the `assembly` view in `enclosure.scad`).
- **Fabrication exports:** `mise run enclosure` writes the STLs (print orientation), the flattened MakerWorld `.scad` files and the OrcaSlicer project `hardware/enclosure/presence-enclosure.3mf` (plate 1 case, plates 2 and 3 the wedge at 0° and 30°). The 3MF is built from the meshes plus `hardware/openscad/orca/project_settings.config`, the source of the print settings: change a setting in OrcaSlicer, save the project, then `mise run enclosure-settings` copies it back. Regenerate the exports in the same commit as the source change.
- **PCB (KiCad):** the main PCB is a KiCad project in `hardware/kicad/` (KiCad 10). It is plain text and committed directly; no export step.
  - Board outline, mounting holes, component positions and the antenna zone come from `skeleton.scad` (values in `hardware/README.md`). Read the skeleton; never change it from PCB work. If the PCB needs a skeleton change, agree it first, since the case depends on the same values.
  - `scripts/build_board.py` (run with KiCad's bundled Python; `mise run pcb:board`) rebuilds the board from the schematic netlist: placement, routing, pours and silkscreen. Edit placement there, not by hand in the board file, so the board stays reproducible. Custom footprints are generated by `scripts/gen_footprints.py` (`mise run pcb:footprints`).
  - Before committing: ERC, DRC and schematic parity must be clean. `mise run pcb:fab` (runs `scripts/export_fab.sh`) checks all three and regenerates the fabrication outputs in `hardware/pcb/`: a Gerber + drill zip that can be uploaded directly to a PCB manufacturer, the full BOM, and JLCPCB assembly BOM + CPL files. Commit the outputs with the source change.
- `hardware/README.md` has a table of every skeleton parameter with its current value. Update it in the same commit whenever parameters are added, removed or change value.
- **Generated outputs:** every generated file in the repo (3MF, STL, flattened SCAD, footprints, the board, Gerbers, BOM/CPL) is built by a mise task in `mise.toml` that lists its inputs (`sources`) and `outputs`, so anyone can rebuild it from the command line (`mise run build` for everything; `mise run --force build` ignores the up-to-date check, and the flag must come before the task name). Add or update the task whenever you add an output. Generators must be deterministic (no timestamps, random UUIDs or unordered output): the hk pre-commit step `outputs` runs `mise run check:outputs`, which rebuilds the staged tree in a temporary directory and fails the commit if any declared output differs byte-for-byte. Never skip it; rebuild and stage the outputs instead.
- **Scripts:** write new scripts in modern Python (3.12+, `pathlib`, type hints), runnable with `uv run --script` and declaring any dependencies in PEP 723 inline metadata (`# /// script`). mise provides `uv`. Scripts that need KiCad's `pcbnew` run under KiCad's bundled Python instead.
- Large binaries (`.3mf`, `.stl`, `.step`, Gerber zips) are stored with Git LFS. Check that `.gitattributes` covers a new file type before committing one.
- Pin assignments in the PCB must match `firmware/` substitutions. When changing either, update both and the README wiring table.

### Documentation

- `README.md` is for builders/users: what it is, BOM, build, flash, add-ons, Home Assistant integration.
- Keep the BOM in the README in sync with the PCB BOM export.
- Prefer concrete part numbers and supplier-neutral links (manufacturer pages) over affiliate or single-store links.

### General

- License: firmware, software, and docs are GPL-3.0-or-later (`LICENSE`); everything under `hardware/` is CERN-OHL-S-2.0 (`LICENSE-HARDWARE`). Don't add dependencies or assets with incompatible licenses.
- Keep changes small and focused; one logical change per commit.
- Don't fabricate part specs, pinouts, or datasheet values. Cite the datasheet or mark the value `TBD`.
- Third-party datasheets, drawings and 3D models go in `docs/datasheets/<part>/` and are git-ignored; don't commit them. Record each one's source URL, revision and SHA-256 in `docs/datasheets/README.md`. Read the local copy when it exists.

## Plans

Write implementation plans for multi-step work as Markdown files in `.agents/plans/`, named `YYYY-MM-DD-short-description.md`. Each plan states the goal, the steps as a checklist, and open questions. Update the checklist as work progresses. When a plan is complete (or abandoned), move it to `.agents/plans/archived/` with `git mv` and note the outcome at the top of the file.

## Skills

Reusable, tool-agnostic task instructions live in `.agents/skills/<skill-name>/SKILL.md`. Each skill is plain Markdown with a short YAML front matter (`name`, `description`) followed by step-by-step instructions that any agent can follow using ordinary shell commands. Don't reference tool-specific features inside a skill.

## hk

- Ask the hk MCP server to inspect the project and plan checks before execution.
- Scope work to changed files (`--files0-from` accepts exact NUL-delimited paths) and use `--cd` for another project root.
- Prefer safe checks and safe fixes. Inspect command effects and ask before any unknown or destructive command.
- Read normalized diagnostics from structured results, then inspect the patch before reporting or committing a fix.
- If MCP is unavailable, run `hk run check --format jsonl --safe`; the final event is the authoritative summary.
