🌐 **Bahasa:**

[English](README.md) | Bahasa Indonesia

# Rescue Rush - Game 2D Penyelamatan & Kesiapsiagaan Bencana

**Rescue Rush adalah game pixel-art 2D bertema penyelamatan dan kesiapsiagaan bencana yang dibangun dengan Godot Engine 4, memadukan misi pemadaman kebakaran rumah, evakuasi gempa bumi oleh Tim SAR, dan penyelamatan banjir bendungan jebol bersama cutscene naratif serta edukasi mitigasi interaktif.**

---

## Daftar Isi

- [Ringkasan & Fitur Utama](#ringkasan--fitur-utama)
- [Teknologi yang Digunakan](#teknologi-yang-digunakan)
- [Struktur Proyek](#struktur-proyek)
- [Kontrol & Gameplay](#kontrol--gameplay)
- [Persyaratan](#persyaratan)
- [Menjalankan Secara Lokal](#menjalankan-secara-lokal)
- [Build & Ekspor](#build--ekspor)
- [Alat Generator Aset & Level](#alat-generator-aset--level)
- [Kredit & Catatan Keamanan](#kredit--catatan-keamanan)

---

## Ringkasan & Fitur Utama

- **Tiga Misi Penyelamatan Bencana:** Pilih dan mainkan ulang tiga operasi penyelamatan melalui layar Pilih Misi (`PILIH MISI`) bertema radar taktis:
  - **Tahap 1 — Rumah Terbakar:** Bermain sebagai petugas pemadam kebakaran yang masuk ke rumah terbakar untuk menyelamatkan 5 anggota keluarga terjebak (`Ayah`, `Ibu`, `Kakek`, `Kakak`, `Anak`). Padamkan api menggunakan APAR, buka pintu terkunci dengan kunci, dobrak pintu macet, singkirkan penghalang berat dengan kapak, hindari semburan api berkala serta jebakan batu jatuh, dan pulihkan nyawa melalui medkit.
  - **Tahap 2 — Gempa Bumi di Sekolah:** Bergabung bersama Tim SAR memasuki gedung sekolah bertingkat yang runtuh (lorong, ruang kelas, UKS, kantin, lantai 2, dan lantai 3) untuk mengevakuasi 5 korban (`Rani`, `Sinta`, `Bu Sari`, `Ayu`, `Dito`). Gunakan linggis dan dongkrak untuk menyingkirkan reruntuhan yang menimpa korban, pasang papan kayu untuk menyeberangi jurang, waspadai gempa susulan berkala, tambah nyawa lewat Kotak P3K, dan berinteraksi dengan rekan Tim SAR (`Leader`, `Medic`, `RescuerM`, `RescuerF`).
  - **Tahap 3 — Banjir Bendungan Jebol:** Jalani misi evakuasi banjir berbasis cerita dengan navigasi perahu penyelamat (`boat.tscn`), warga terdampak (`FloodVictim.tscn`), rintangan arus banjir (`Obstacle.tscn`), efek cuaca dan air, posko evakuasi (`Posko.tscn`), HUD dan menu jeda khusus, serta layar edukasi pasca-misi (`edukasi_level_3.tscn`).
- **Edukasi Mitigasi & Kuis Interaktif:** Akhir misi memadukan cutscene cerita dengan panduan keselamatan bencana praktis, termasuk layar edukasi dan kuis interaktif 4 soal pasca-gempa (`tips_gempa.tscn`) mengenai *Drop, Cover, Hold On*, jalur evakuasi, keselamatan berkendara, dan gempa susulan.
- **Sistem Skor Bintang & Penyimpanan Lokal:** Raih 1 hingga 3 bintang per tahap berdasarkan waktu penyelesaian (Tahap 1 & 2 memberi 3 bintang untuk waktu `<= 4:00` dan 2 bintang untuk `<= 5:00` jika seluruh korban selamat). Skor bintang dan waktu terbaik disimpan secara lokal di `user://rescue_rush.cfg`, lengkap dengan tombol `RESET BINTANG` beserta dialog konfirmasi di layar Pilih Misi.
- **Visual Pixel-Art & Audio Dinamis:** Dirender pada viewport `960×540` dengan filter tekstur nearest-neighbor (`default_texture_filter=0`), UI prosedural, loop audio ambien (api, angin, sirene), pool SFX, dan musik tema terpisah untuk menu serta layar pilih misi.

---

## Teknologi yang Digunakan

| Lapisan | Teknologi |
| :--- | :--- |
| Game Engine | Godot Engine 4 (`config_version=5`, profil fitur `4.7`) |
| Bahasa Pemrograman | GDScript |
| Renderer & Tampilan | `GL Compatibility`, `960×540` (`canvas_items` stretch, filter piksel nearest-neighbor) |
| Sistem Audio | Godot `AudioStreamPlayer` dengan autoload global (`Audio1`, `Audio`), utilitas `Sfx`, dan `default_bus_layout.tres` |
| Penyimpanan Data | `ConfigFile` lokal (`user://rescue_rush.cfg`) |
| Target Ekspor Desktop | Windows Desktop (`x86_64`) dengan `.pck` tertanam (`export_presets.cfg`) |
| Pipeline Aset & Audio *(Dev)* | Skrip generator Python (`tools/*.py`), aset sumber Aseprite / PSD |

---

## Struktur Proyek

```text
rescue-rush-game-main/
├── project.godot                   # Konfigurasi proyek Godot 4, scene utama, autoload, tampilan & renderer
├── default_bus_layout.tres         # Konfigurasi bus audio master
├── export_presets.cfg              # Preset ekspor Windows Desktop (x86_64) ("Rescue Rush")
├── icon.png / icon.ico             # Ikon aplikasi dan ikon native Windows
├── fonts/                          # Berkas font bawaan beserta lisensinya
├── assets/                         # Sprite, tilemap, VFX, grafis UI, audio, dan paket aset pihak ketiga
│   ├── Firefighter/                # Spritesheet idle, jalan, dan peralatan pemadam
│   ├── Fire Effect 2/              # Spritesheet ledakan
│   ├── RESCUE_RUSH_assets/         # Warga, Tim SAR, lingkungan banjir, HUD UI, jebakan, air & audio bersama
│   ├── level2/                     # Reruntuhan sekolah, peran SAR, alat, bintang, dan audio Tahap 2
│   └── ui/                         # Latar menu, logo melayang, ikon, dan musik menu/pilih misi
├── scenes/
│   ├── shared/                     # Scene inti bersama (menu, level_select, player, hud, ladder, block, exit_zone)
│   ├── level_1/                    # Level kebakaran Tahap 1, cutscene intro/akhir, korban, pintu, api, & pickup
│   ├── level_2/                    # Level gempa Tahap 2, 3 cutscene, pemain SAR, rintangan, jembatan, & tips_gempa
│   └── level_3_flood/              # Level banjir Tahap 3, perahu, FloodVictim, Obstacle, Posko, cutscene, & edukasi_level_3
├── scripts/
│   ├── audio.gd                    # Autoload "Audio1" (loop ambien api & pool SFX)
│   ├── shared/                     # Logika inti bersama (menu, level_select, player, hud, victim, pickup, sfx, util)
│   ├── level_1/                    # Logika Tahap 1, bahaya (fire, overhead_hazard, trap_zone), NPC, & cutscene
│   ├── level_2/                    # Logika Tahap 2, rintangan, jembatan, Kotak P3K, NPC SAR, cutscene, & kuis
│   └── level_3/                    # Autoload "Audio" (audio_manager), HUD, cuaca, efek air, menu jeda, & cutscene
└── tools/                          # Helper editor (build.gd) & skrip Python pembuat aset Tahap 2/UI/musik
```

---

## Kontrol & Gameplay

| Aksi | Tombol | Cakupan |
| :--- | :--- | :--- |
| Gerak Kiri / Kanan | `A` / `D` atau Panah `Kiri` / `Kanan` | Tahap 1 & 2 |
| Lompat / Naik Tangga | `W`, Panah `Atas`, atau `Spasi` | Tahap 1 & 2 |
| Merunduk / Turun Tangga | `S`, Panah `Bawah`, atau `Shift` | Tahap 1 & 2 |
| Interaksi / Gendong Korban / Pakai Alat / Bicara | `E` | Tahap 1 & 2 |
| Semprot APAR (Pemadam Api) | Tahan `F` | Tahap 1 |
| Lanjut Dialog / Cutscene / Halaman Edukasi | `E` atau `Spasi` | Cutscene, Dialog, & Edukasi |
| Lewati Cutscene / Intro Kuis | `Enter` | Cutscene & Edukasi |
| Mulai Permainan (Menu Utama) | `Enter` atau `Spasi` | Menu Utama |
| Kembali / Tutup Panel Popup | `Esc` | Menu & Popup |

- **Sistem Nyawa:** Pemain memulai Tahap 1 dan 2 dengan `3` nyawa (`MAX_LIVES = 3`), mendapatkan jeda kebal sementara setelah terkena bahaya, dan dapat memulihkan `+1` nyawa melalui Medkit (Tahap 1) atau `Kotak P3K` (Tahap 2).
- **Evakuasi Korban:** Pemain hanya dapat menggendong satu korban dalam satu waktu (kecepatan gerak berkurang menjadi `85%` saat menggendong). Antar setiap korban ke zona keluar/posko di sisi kiri untuk menyelesaikan penyelamatan.

---

## Persyaratan

- **Godot Engine 4** yang sesuai dengan profil fitur proyek (`4.7`, GL Compatibility)
- **Git** *(Opsional, untuk kloning dan kontrol versi)*
- **Godot Export Templates** *(Opsional, hanya diperlukan saat mengekspor file eksekusi Windows)*
- **Python 3** *(Opsional, hanya diperlukan jika ingin membuat ulang aset piksel, musik, atau tata letak via `tools/*.py`)*

---

## Menjalankan Secara Lokal

1. **Kloning atau ekstrak repositori:**

   ```bash
   # macOS / Linux (bash)
   git clone <repository-url>
   cd rescue-rush-game-main

   # Windows (PowerShell)
   git clone <repository-url>
   Set-Location rescue-rush-game-main
   ```

2. **Buka proyek di Godot Engine 4:**
   - Buka Godot Project Manager, klik **Import**, lalu pilih `project.godot` di direktori utama repositori.
   - Atau jalankan editor langsung lewat terminal:

   ```bash
   # macOS / Linux (bash)
   godot --editor --path .

   # Windows (PowerShell)
   godot.exe --editor --path .
   ```

3. **Tunggu proses impor aset awal:** Godot akan otomatis membangun direktori cache `.godot/` (yang sudah diabaikan Git) berdasarkan berkas `.import` yang tersedia.

4. **Jalankan game:**
   - Tekan `F5` di Godot Editor untuk menjalankan scene utama (`res://scenes/shared/menu.tscn`), atau jalankan langsung lewat CLI:

   ```bash
   # macOS / Linux (bash)
   godot --path .

   # Windows (PowerShell)
   godot.exe --path .
   ```

---

## Build & Ekspor

Repositori ini sudah menyertakan preset ekspor Windows Desktop di `export_presets.cfg`:

- **Nama Preset:** `Rescue Rush`
- **Platform Target:** `Windows Desktop` (`x86_64`)
- **Jalur Output:** `exported/Rescue Rush.exe` (dengan `binary_format/embed_pck=true`)

Langkah melakukan build:

1. Pasang Godot Export Templates yang sesuai melalui **Editor → Manage Export Templates**.
2. Buat folder `exported/` jika belum ada, lalu lakukan ekspor melalui **Project → Export → Rescue Rush → Export Project**, atau lewat CLI:

   ```bash
   # macOS / Linux (bash)
   mkdir -p exported
   godot --headless --export-release "Rescue Rush" "exported/Rescue Rush.exe"

   # Windows (PowerShell)
   New-Item -ItemType Directory -Force -Path exported | Out-Null
   godot.exe --headless --export-release "Rescue Rush" "exported/Rescue Rush.exe"
   ```

---

## Alat Generator Aset & Level

Direktori `tools/` berisi skrip pembantu pengembangan yang digunakan saat produksi:

- `tools/build.gd` — Helper pembuat level untuk editor/skrip Godot.
- `tools/gen_level2.py` & `tools/level2_outline.txt` — Generator tata letak gedung sekolah Tahap 2 beserta catatan rancangannya.
- `tools/make_level2_assets.py`, `tools/make_level2_audio.py`, `tools/make_sar_roles.py`, `tools/make_menu_assets.py`, `tools/make_ui_icons.py`, dan `tools/make_music.py` — Skrip Python untuk menghasilkan sprite, ikon UI, dan audio secara prosedural.

Paket aset pihak ketiga di dalam `assets/` (seperti `assets/sierrassets furniture pack/`, `assets/background/License.txt`, `assets/RESCUE_RUSH_assets/RESCUE_RUSH_water_brown/README.txt`, `assets/RESCUE_RUSH_assets/pix_v2/BACA_SAYA.txt`, dan `fonts/LICENSE.txt`) memiliki panduan penggunaan serta lisensi masing-masing—rujuk berkas di dalam folder tersebut untuk detail atribusi dan lisensi aset.

---

## Kredit & Catatan Keamanan

**Dikembangkan oleh:**
- Rayhan Farras Yuhanda
- Vista Gema Angkasa
- Muhammad Firza Al Rasikh

**Catatan Repositori & Kebersihan Berkas:**
- **Jangan commit folder cache atau hasil build:** Pastikan `.godot/`, `/android/`, serta file hasil ekspor di `exported/` tidak ikut masuk ke kontrol versi (`.gitignore` sudah mengabaikan `.godot/` dan `/android/`).
- **Penyimpanan lokal saja:** Progres pemain disimpan secara lokal di direktori data pengguna Godot (`user://rescue_rush.cfg`); game ini tidak menggunakan backend eksternal, database, maupun API key rahasia.
- **Lisensi pihak ketiga:** Pertahankan berkas lisensi di dalam `fonts/` dan `assets/` saat mendistribusikan ulang kode sumber maupun build eksekusi.