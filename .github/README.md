🌐 **Language:**

English | [Bahasa Indonesia](README-ID.md)

# Rescue Rush - 2D Disaster Rescue & Preparedness Game

**Rescue Rush is a 2D pixel-art disaster rescue and preparedness game built with Godot Engine 4, combining side-scrolling firefighting, post-earthquake SAR evacuation, and dam-break flood rescue missions with narrative cutscenes and interactive safety education.**

---

## Table of Contents

- [Overview & Key Features](#overview--key-features)
- [Tech Stack](#tech-stack)
- [Project Structure](#project-structure)
- [Controls & Gameplay](#controls--gameplay)
- [Prerequisites](#prerequisites)
- [Getting Started (Local)](#getting-started-local)
- [Building & Exporting](#building--exporting)
- [Asset & Level Generation Tools](#asset--level-generation-tools)
- [Credits & Security Notes](#credits--security-notes)

---

## Overview & Key Features

- **Three Disaster Rescue Missions:** Select and replay three distinct operations from the tactical radar-styled Mission Select screen (`PILIH MISI`):
  - **Stage 1 — House Fire (`Rumah Terbakar`):** Play as a firefighter entering a burning house to rescue 5 trapped family members (`Ayah`, `Ibu`, `Kakek`, `Kakak`, `Anak`). Put out flames with a fire extinguisher (APAR), unlock doors with keys, kick down jammed doors, chop through heavy debris with an axe, dodge periodic fire bursts and falling rock traps, and recover health with medkit pickups.
  - **Stage 2 — School Earthquake (`Gempa Bumi di Sekolah`):** Join the SAR Team inside a collapsed multi-story school (corridors, classrooms, UKS, canteen, 2nd & 3rd floors) to rescue 5 survivors (`Rani`, `Sinta`, `Bu Sari`, `Ayu`, `Dito`). Use a crowbar (`linggis`) and hydraulic jack (`dongkrak`) to clear rubble and free pinned victims, lay wooden planks (`papan`) to bridge wide gaps, survive periodic aftershocks, restore lives at First Aid (`Kotak P3K`) stations, and talk with SAR teammates (`Leader`, `Medic`, `RescuerM`, `RescuerF`).
  - **Stage 3 — Dam-Break Flood (`Banjir Bendungan Jebol`):** Complete a narrative-driven flood evacuation mission featuring rescue boat navigation (`boat.tscn`), stranded villagers (`FloodVictim.tscn`), water hazards and obstacles (`Obstacle.tscn`), weather and water effects, an evacuation command post (`Posko.tscn`), dedicated HUD and pause menu, and a post-mission flood education sequence (`edukasi_level_3.tscn`).
- **Interactive Disaster Education & Quizzes:** Mission endings pair story cutscenes with practical disaster mitigation guides, including an interactive 4-question earthquake preparedness quiz (`tips_gempa.tscn`) covering *Drop, Cover, Hold On*, evacuation routes, vehicle safety, and aftershocks.
- **Star Rating & Local Progress Persistence:** Earn 1 to 3 stars per stage based on completion time (Stages 1 & 2 award 3 stars at `<= 4:00` and 2 stars at `<= 5:00` with all victims rescued). Best stars and times persist locally to `user://rescue_rush.cfg`, with a built-in `RESET BINTANG` confirmation dialog on the mission select screen.
- **Pixel-Art Presentation & Dynamic Audio:** Rendered at a crisp `960×540` viewport with nearest-neighbor texture filtering (`default_texture_filter=0`), procedural UI styling, ambient sound loops (fire, wind, sirens), pooled SFX playback, and stage-specific music themes.

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| Game Engine | Godot Engine 4 (`config_version=5`, `4.7` feature profile) |
| Scripting Language | GDScript |
| Renderer & Display | `GL Compatibility`, `960×540` (`canvas_items` stretch, nearest-neighbor pixel filtering) |
| Audio System | Godot `AudioStreamPlayer` with global autoloads (`Audio1`, `Audio`), `Sfx` utility, and `default_bus_layout.tres` |
| Persistence | Local `ConfigFile` (`user://rescue_rush.cfg`) |
| Desktop Export Target | Windows Desktop (`x86_64`) with embedded `.pck` (`export_presets.cfg`) |
| Asset & Audio Pipeline *(Dev)* | Python generator scripts (`tools/*.py`), Aseprite / PSD source art |

---

## Project Structure

```text
rescue-rush-game-main/
├── project.godot                   # Godot 4 project config, main scene, autoloads, display & renderer settings
├── default_bus_layout.tres         # Master audio bus layout
├── export_presets.cfg              # Windows Desktop (x86_64) export preset ("Rescue Rush")
├── icon.png / icon.ico             # Application and Windows native icons
├── fonts/                          # Bundled font files and font license metadata
├── assets/                         # Sprites, tilemaps, VFX, UI graphics, audio, and third-party asset packs
│   ├── Firefighter/                # Firefighter idle, walk, and tool spritesheets
│   ├── Fire Effect 2/              # Explosion spritesheets
│   ├── RESCUE_RUSH_assets/         # Villagers, SAR team, flood environment, UI HUD, traps, water & shared audio
│   ├── level2/                     # School ruins, SAR roles, tools, stars, and Stage 2 audio
│   └── ui/                         # Menu background, floating logo, icons, and menu/select music
├── scenes/
│   ├── shared/                     # Core reusable scenes (menu, level_select, player, hud, ladder, block, exit_zone)
│   ├── level_1/                    # Stage 1 house fire level, intro/end cutscenes, victims, doors, fire, & pickups
│   ├── level_2/                    # Stage 2 earthquake level, 3 cutscenes, SAR player, obstacles, bridges, & tips_gempa
│   └── level_3_flood/              # Stage 3 flood level, boat, FloodVictim, Obstacle, Posko, cutscene, & edukasi_level_3
├── scripts/
│   ├── audio.gd                    # Autoload "Audio1" (fire ambience loops & pooled SFX)
│   ├── shared/                     # Shared gameplay logic (menu, level_select, player, hud, victim, pickup, sfx, util)
│   ├── level_1/                    # Stage 1 gameplay, hazards (fire, overhead_hazard, trap_zone), NPCs, & cutscene logic
│   ├── level_2/                    # Stage 2 gameplay, obstacles, bridges, P3K boxes, SAR NPCs, cutscenes, & quiz logic
│   └── level_3/                    # Autoload "Audio" (audio_manager), HUD, weather, water FX, pause menu, & cutscene
└── tools/                          # Editor builder (build.gd) & Python scripts for generating Stage 2/UI/music assets
```

---

## Controls & Gameplay

| Action | Keys | Scope |
| :--- | :--- | :--- |
| Move Left / Right | `A` / `D` or `Left` / `Right` Arrow | Stages 1 & 2 |
| Jump / Climb Up Ladder | `W`, `Up` Arrow, or `Space` | Stages 1 & 2 |
| Crouch / Climb Down Ladder | `S`, `Down` Arrow, or `Shift` | Stages 1 & 2 |
| Interact / Carry Victim / Use Tool / Talk | `E` | Stages 1 & 2 |
| Spray Fire Extinguisher (APAR) | Hold `F` | Stage 1 |
| Advance Dialog / Cutscene / Education Page | `E` or `Space` | Cutscenes, Dialogs, & Education |
| Skip Cutscene / Quiz Intro | `Enter` | Cutscenes & Education |
| Start Game (Main Menu) | `Enter` or `Space` | Main Menu |
| Back / Close Popup Modal | `Esc` | Menus & Popups |

- **Lives System:** Players start Stages 1 and 2 with `3` lives (`MAX_LIVES = 3`), gain temporary invulnerability frames after taking damage, and can replenish `+1` life via Medkit pickups (Stage 1) or `Kotak P3K` boxes (Stage 2).
- **Victim Evacuation:** Only one victim can be carried at a time (movement speed is slightly reduced to `85%` while carrying). Bring each victim to the exit/evacuation zone on the left to record the rescue.

---

## Prerequisites

- **Godot Engine 4** matching the project's feature profile (`4.7`, GL Compatibility)
- **Git** *(Optional, for cloning and version control)*
- **Godot Export Templates** *(Optional, required only when exporting the Windows executable)*
- **Python 3** *(Optional, required only if regenerating pixel assets, music, or layouts via `tools/*.py`)*

---

## Getting Started (Local)

1. **Clone or extract the repository:**

   ```bash
   # macOS / Linux (bash)
   git clone <repository-url>
   cd rescue-rush-game-main

   # Windows (PowerShell)
   git clone <repository-url>
   Set-Location rescue-rush-game-main
   ```

2. **Open the project in Godot Engine 4:**
   - Launch the Godot Project Manager, click **Import**, and select `project.godot` in the repository root.
   - Or launch the editor directly from the command line:

   ```bash
   # macOS / Linux (bash)
   godot --editor --path .

   # Windows (PowerShell)
   godot.exe --editor --path .
   ```

3. **Wait for initial asset import:** Godot will automatically populate the ignored `.godot/` cache directory using the bundled `.import` files.

4. **Run the game:**
   - Press `F5` in the Godot Editor to run the main scene (`res://scenes/shared/menu.tscn`), or run directly from the CLI:

   ```bash
   # macOS / Linux (bash)
   godot --path .

   # Windows (PowerShell)
   godot.exe --path .
   ```

---

## Building & Exporting

The repository includes a preconfigured Windows Desktop preset in `export_presets.cfg`:

- **Preset Name:** `Rescue Rush`
- **Target Platform:** `Windows Desktop` (`x86_64`)
- **Output Path:** `exported/Rescue Rush.exe` (with `binary_format/embed_pck=true`)

To build the executable:

1. Install matching Godot Export Templates via **Editor → Manage Export Templates**.
2. Create the `exported/` output directory if it does not exist, then export from **Project → Export → Rescue Rush → Export Project**, or run via CLI:

   ```bash
   # macOS / Linux (bash)
   mkdir -p exported
   godot --headless --export-release "Rescue Rush" "exported/Rescue Rush.exe"

   # Windows (PowerShell)
   New-Item -ItemType Directory -Force -Path exported | Out-Null
   godot.exe --headless --export-release "Rescue Rush" "exported/Rescue Rush.exe"
   ```

---

## Asset & Level Generation Tools

The `tools/` directory contains development utilities used during production:

- `tools/build.gd` — Godot editor/script level-building helper.
- `tools/gen_level2.py` & `tools/level2_outline.txt` — Stage 2 school layout generator and outline notes.
- `tools/make_level2_assets.py`, `tools/make_level2_audio.py`, `tools/make_sar_roles.py`, `tools/make_menu_assets.py`, `tools/make_ui_icons.py`, and `tools/make_music.py` — Python scripts for procedural sprite, UI icon, and audio generation.

Third-party asset packs bundled under `assets/` (such as `assets/sierrassets furniture pack/`, `assets/background/License.txt`, `assets/RESCUE_RUSH_assets/RESCUE_RUSH_water_brown/README.txt`, `assets/RESCUE_RUSH_assets/pix_v2/BACA_SAYA.txt`, and `fonts/LICENSE.txt`) include their own usage guides and license files—refer to those nested files for asset attribution and licensing terms.

---

## Credits & Security Notes

**Developed by:**
- Rayhan Farras Yuhanda
- Vista Gema Angkasa
- Muhammad Firza Al Rasikh

**Repository & Hygiene Notes:**
- **Do not commit generated cache or build folders:** Keep `.godot/`, `/android/`, and generated `exported/` binaries excluded from version control (`.gitignore` already ignores `.godot/` and `/android/`).
- **Local save data only:** Player progress is stored locally in Godot's user data directory (`user://rescue_rush.cfg`); no external backend, database, or secret API keys are used by the game.
- **Third-party licenses:** Preserve license notices inside `fonts/` and `assets/` when redistributing source or compiled builds.