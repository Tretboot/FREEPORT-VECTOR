# FREEPORT VECTOR — Pure-Blood V3 Learnings, Playtest-Fixes & Handoff

Stand: 2026-12-31 · Dokumentiert alle Playtest-Diagnosen, technischen Durchbrüche und Verifikationen des V3-Releases in `blood_project/`.

---

## 1. Playtest-Diagnose & Root-Cause-Fixes (V2 -> V3)

| Beobachtung im Live-Playtest | Exakte Root Cause | Fix in V3 (verifiziert) |
|---|---|---|
| **„nix an Grafiken“ beim Doppelklick auf `target\freeport_vector.exe`** | `resolve_asset_root()` prüfte nur `assets/` & `blood_project/assets/` relativ zur CWD (`target\`). Zudem liefert `std.os.args()` in Blood `0.0.23` nur CLI-Args ohne `argv[0]`. | Native `fv_audio_exe_path` via `GetModuleFileNameA` (Windows) / `readlink("/proc/self/exe")` (Linux) → sucht `<exe_dir>/assets` & `<exe_parent>/assets`. Verifiziert durch Start aus `$env:TEMP`: **`18/18` PBR-Assets + `11/11` `.mod`-Tracks geladen!** |
| **„ganz schlechten ton“ (Stottern/Krachen)** | (1) `pump_live_audio` schob pro `16ms`-Tick (`~32ms` effektiv inkl. VSync) nur `1 × 1024` Frames (`23,2 ms`) → ständiger 30-Hz-Underrun! (2) Nearest-Neighbor-Sampling ohne Interpolation + fehlendes Arpeggio (`0x00`) & Vibrato (`0x04`). | (1) Dedizierter Lock-Free-SPSC-Ringbuffer (**32.768 Frames = 743 ms**) + eigener High-Priority-Audiothread (`winmm` `CALLBACK_EVENT` auf Windows, `pthread` + `dlopen` Pulse/ALSA auf Linux), vorbefüllt auf ~185 ms. (2) Lineare Interpolation + Arpeggio/Vibrato + 2-Pol-Paula-LPF + DC-Blocker + Soft-Limiter. Per `--export-wav` objektiv geprüft (**0 Clipping, DC `-0,00004`, butterweiche Wellenform**). |
| **„UI überladen, möglichst wenig Items“** | V2 hatte 38 Buttons über 3 Spalten inkl. 4 Kernen + 6-Slot-Rack. | Radikale Entschlackung auf **Minimal-HUD** (82 %+ freies Schiff): schmale Top-Bar (`44 pt`), schmale Bottom-Bar (`48 pt`), **nur 4 ikonische Items** (*Kiste, Turret, Plasma-Fass, Schmuggel-Fracht*). |
| **„Crew soll rumlaufen, Tinkerer reparieren & bei Nähe schießen“** | In V2 bewegte sich der Tinkerer nur bei `reactor_hp < 100 %`. | Vollständige autonome **Wusel-Crew-KI** (`CrewActivity`: `Patrol`, `MovingToWork`, `RightingCrate`, `Repairing`, `Shooting`): alle 4 laufen lebendige Runden mit Walk-Bobbing, Tinkerer rennt zu umgekippten/beschädigten Kisten (blaue Schweißfunken + Fortschrittsbalken) und zieht bei nahen Gegnern (`< 2,9` Felder) die Waffe! |
| **„mehr wie ein Schiffsrumpf innen mit Türen & Schotts“** | Flaches 12×8-Rechteck ohne Rumpf-Silhouette. | Geschnittene **14×8 `MV Kestrel-7`-Rumpf-Silhouette** im Weltraum (`tile_in_hull`) mit brennenden Heck-Ionen-Triebwerken, gepanzerter Außenhülle, Rot/Grün-Positionslichtern, Glas-Cockpit-Nase, 2 gepanzerten Schott-Wänden & **direkt anklickbaren animierten Schiebetüren** (Grün/Rot-Status-LEDs). |
| **„Kisten sollen umfallen + Physik + Beleuchtung“** | Nur leichter Feder-Wackler ohne Umkippen. | Echte **`CratePhysics`** (Rutschen, Kippen, **Umfallen (`toppled = true`)** & Stapel-Verschütten bei `[G] SCHUB!` oder Plasma-Explosion) + **dynamische Beleuchtung** (4 warme Decken-Spotlights, pulsierender Cyan-Reaktor-Halo, Tür-Statuslicht, Schweiß-Blitze, Mündungsfeuer, Rot-Alarm). |

---

## 2. Verifizierte Artefakte & Kennzahlen (V3)
- **Pure-Blood-Tests:** `8/8` grün (`fv_sim` 5/5 + `fv_app` 3/3); **Godot-Repo `pytest`:** `65/65` grün (0 Regressionen, 100 % IP-Hygiene).
- **Windows Native EXE:** `blood_project/target/freeport_vector.exe` (**1,53 MB**, **0 externe DLLs**, **0 AVX/BMI**) + portables ZIP `release/freeport-vector-blood-win-x86_64.zip`.
- **Linux x86-64 Release-Bundle:** `release/freeport-vector-blood-linux-x86_64.tar.gz` (native **ELF64-x86-64-Binary**, **0 AVX/BMI**, Debian Bookworm `glibc 2.36`, `RUNPATH=$ORIGIN/lib` + gebündeltes `libwgpu_native.so` v29.0.1.1 + 18 PBR-Assets + 11 `.mod`-Tracks + `run.sh`).
- **GPU-Screenshots (aus `$env:TEMP` gerendert, `18/18` Assets + `11/11` `.mod`-Tracks):** `blood_project/target/qa_v3_{deck,topple,wave,flight,system}.png` + `qa_v3_audio.wav`.


---

## V4 Real-Time 3D PBR Milestone (Local Verification Complete — Ready for User Playtest)

### Highlights
- **Unified Cross-Platform `wgpu-native v29` 3D PBR GPU Engine (`app/native/render3d_wgpu.c`, `shaders_3d.h`, `meshes_3d.h`):**
  - Identical WGSL shaders on **Windows (DX12/Vulkan)** and **Linux (Vulkan)**: Cook-Torrance GGX PBR, 24-slot `512×512` `2DArray` textures (Albedo sRGB + Sobel Tangent-Space Normal + AO/Roughness/Metallic/Emissive), `1024×1024` PCF directional shadow map, 16 real-time dynamic point lights, sub-pixel pinpoint starfield + cosmic nebula skybox, volumetric Fresnel-faded plumes/nebulae/explosions, razor-thin holographic orbital/radar rings, and pixel-accurate 3D mouse raycasting (`fv_r3d_screen_ray`).
  - Measured GTX 1080 real-time frame time: **`9.4 – 11.7 ms` (~95 FPS)** across all 8 views (`1160×604` 3D viewport inside `1180×700` minimalist HUD).
- **19 Redesigned Cohesive ComfyUI 3D PBR Texture Triplets (`57` PNG maps, `assets/textures3d/`):**
  - Generated locally on GTX 1080 (`FLUX.2 Klein 4B`, `NORMAL_VRAM`, `~35 s/texture`, total `12m20s`), tightly center-cropped and Sobel-derived into Albedo + Normal + ORM maps. All legacy flat 2D Godot sprites removed.
- **7-Shot Real-Time 3D Director's Cut Intro (`sim/intro.blood` + `app/scene3d_intro.blood`):**
  - Plays directly at startup (skippable via `[SPACE]`/`[ESC]`, replayable via `[INTRO]`): 3D metallic title shatter → CPC Armada attacking Kestrel Station (**fixed `> 52 m` orbital clearance, zero clipping!**) → Nova cockpit boarding & canopy close → Hangar Bay 7 blast-door liftoff → CPC-Aegis Cruiser splitting in half → FTL star-streaks → Vespera-IV arrival → seamless dive into Mission 1 with live 3D tumbling rigid-body crates.
- **True 3D Rigid-Body Crate Physics (`sim/physics.blood`):**
  - `CratePhysics` (`60 B` `@derive(Copy)`) integrates `(ox, oy, oz)`, `(vx, vy, vz)`, unit quaternion `(qx, qy, qz, qw)`, and angular velocity `(wx, wy, wz)` under gravity (`-14.5 m/s²`), deck bounce restitution, and 3D tumbling on `[G] SCHUB!`, crash-landing, and Plasma Barrel explosions.
- **Exact 4-Level Continuous 3D Universal Zoom (`SCHIFF → RAUM → SYSTEM → STERNENKARTE`):**
  - `LOD0` (`SCHIFF`): Near-top-down (~15° pitch, NOT isometric) 3D cutaway `MV Kestrel-7`, clickable sliding bulkhead doors, autonomous 3D Wusel-Crew (walking, welding sparks, righting crates, shooting boarders), minimal 3 build items.
  - `LOD1` (`RAUM`): Smooth roof seal → Newtonian 3D space flight (`WASD`, `[F]` RCS brake, `[E]` Station dock, `[V]` Wreck salvage + rescued-crew story hooks, `[T]` Transponder stealth, Ion-Nebula stealth, CPC Patrol scanner cones + 3-choice Comms Hail, Contracts, Bar Rumors).
  - `LOD2` (`SYSTEM`): 3D Star System orbital map (central star, razor-thin orbit rings, rotating PBR planets, autopilot cruise).
  - `LOD3` (`STERNENKARTE`): Procedural Seed 3D Galaxy (`KESTREL-CLASSIC`, 11 star systems: 4 Core + 4 Frontier + 3 Rumor-Unlocked Secret Sectors, Prim-MST + Gabriel jump lanes, Hyperjump travel).

### Build & Verification Metrics
- **Pure-Blood Tests:** `10 / 10` passed (`blood test`).
- **FREEPORT-VECTOR Python/Schema/IP-Hygiene Tests:** `65 / 65` passed (`pytest -q`, `2.80 s`).
- **Audio QA (`target/qa_v4_audio.wav`):** `44100 Hz` Stereo, `rms=0.0638`, `peak=0.4268`, `dc=-0.00003`, `0` clipped samples (`11` `.mod` tracks preloaded).
- **Windows Release (`release/freeport-vector-blood-win-x86_64.zip`, `31.78 MB`):** Portable `freeport_vector.exe` + `wgpu_native.dll` + `assets/`. Verified running from `$env:TEMP`.
- **Linux x86-64 Release (`release/freeport-vector-blood-linux-x86_64.tar.gz`, `31.91 MB`):** Cross-compiled in `6.2 s` on Windows (`ELF64`, `glibc 2.36`, `RUNPATH=$ORIGIN/lib`, `ELF_AVX_OR_BMI_INSTRUCTIONS=0`, bundled `lib/libwgpu_native.so`).

### Key Technical Learnings (Recorded for Future Sessions)
1. **`wgpu-native v29` Shadow Pass Bind Group Separation:** Never bind `shadow_tex` as a sampled texture in the same bind group used by the shadow-map depth pass (`DEPTH_STENCIL_WRITE` is exclusive); keep a dedicated 2-binding `bgl_shadow` (`ubuf` + `inst_buf`).
2. **Sphere Triangle Winding & Back-Face Culling:** Inverted sphere winding causes `CullMode_Back` to render the interior back wall where `dot(N, V) < 0`, saturating Fresnel rim lighting to `1.0` across the whole planet. Always verify front-facing CCW winding on procedural spheres.
3. **Blood `0.0.23` `Window.run_with` Closure Escape Ceiling:** Store `sh.host_handle()` inside `Renderer3D` and call `ui.WindowHost.image(r.win_host, ...)` directly inside the `Tick` handler instead of capturing `mut sh` in the `on` closure.
