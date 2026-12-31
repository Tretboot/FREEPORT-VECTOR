# FREEPORT VECTOR — Pure-Blood 0.0.23 Real-Time 3D PoC (`blood_project/`)

> **Hinweis / Status:** Erster experimenteller **Proof-of-Concept** einer nativen Echtzeit-3D-Umsetzung von **FREEPORT VECTOR** in **Pure Blood `0.0.23`** (parallel zur Hauptversion `godot_project/` im selben Repository). Die prozeduralen 3D-Modelle (Schiffe, Station, Crew, Bots) sind bewusst stark vereinfachte Platzhalter gegenüber dem offline gerenderten Bloodshot-Intro — Fokus dieses Jahresabschluss-Meilensteins waren die Echtzeit-`wgpu-native`-3D-PBR-Pipeline, echte 3D-Kistenphysik, der 4-Stufen-Zoom, der neue ComfyUI-PBR-Texturworkflow und Cross-Platform-Builds (Windows + Linux x86-64).

## Highlights (V4 — Real-Time 3D PoC)
- **Plattformübergreifende Echtzeit-3D-PBR-Engine (`wgpu-native v29`, identisches WGSL auf Windows & Linux):** Cook-Torrance GGX PBR mit Albedo + Sobel-Normal + AO/Roughness/Metallic/Emissive-Texturen, `1024×1024` PCF-Shadow-Map, 16 dynamischen Echtzeit-Punktlichtern, Sternenhimmel-/Nebel-Skybox, volumetrischen Triebwerksstrahlen/Nebeln/Explosionen und 3D-Maus-Raycasting (`~10 ms/Frame` / ~95 FPS auf GTX 1080).
- **19 neu generierte ComfyUI-3D-PBR-Textursets (`assets/textures3d/`):** Vollständiger Neuanfang abseits der alten 2D-Godot-Sprites (57 PNG-Maps: Albedo + Normal + ORM).
- **7-Shot-Echtzeit-3D-Intro im Spiel:** Läuft direkt beim Start (mit `[SPACE]`/`[ESC]` überspringbar) und geht nahtlos in das spielbare 3D-Frachtdeck über.
- **Leicht geneigte Top-Down-3D-Kamera (~15°, kein Iso) & echte 3D-Kistenphysik:** Kisten besitzen 3D-Position, Quaternion-Rotation, Schwerkraft und Boden-Abprall — bei `[G] SCHUB!` oder Plasma-Explosionen purzeln Kisten echt in 3D durch den Laderaum.
- **4-Stufen-3D-Universal-Zoom (`SCHIFF → RAUM → SYSTEM → STERNENKARTE`):**
  - `SCHIFF (LOD0)`: Cutaway-Innenraum, anklickbare 3D-Schott-Türen, autonome 3D-Crew (läuft, schweißt Kisten mit Funken wieder auf, kämpft gegen Enterer), minimalistisches 2-Leisten-HUD.
  - `RAUM (LOD1)`: Geschlossener Rumpf im 3D-Weltraum, Newton-Flug (`WASD`, `[F]` Bremse), Kestrel Station (`[E]` Dock, Aufträge, Reparatur, Bar-Gerüchte), Wrack-Bergung (`[V]` + Crew-Story-Hooks), Ionen-Nebel-Stealth, `[T]` Transponder, CPC-Patrouille & 3-Wahl-Funk-Alarm.
  - `SYSTEM (LOD2)`: 3D-Sternensystem mit Sonne, Planeten-Orbits & Autopilot.
  - `STERNENKARTE (LOD3)`: Prozedurale Seed-Galaxie (`KESTREL-CLASSIC`, 11 Systeme inkl. 3 Geheimsektoren, Prim-MST/Gabriel-Sprungrouten, Hyperraumsprung).
- **Hi-Fi Pure-Blood ProTracker-`.mod`-Audioengine:** Alle **11 Original-TRETBOOT-`.mod`-Tracks** über einen lock-free 743-ms-Hintergrundthread (`winmm` auf Windows, `dlopen` PulseAudio/ALSA auf Linux, `0` Clipping).

## Schnellstart
- **Windows:** Portable ZIP entpacken und `freeport_vector.exe` doppelklicken (benötigt die danebenliegende `wgpu_native.dll`; findet `assets/` automatisch via `GetModuleFileNameA`).
- **Linux x86-64:** `tar -xzf freeport-vector-blood-linux-x86_64.tar.gz && cd freeport-vector && ./run.sh` (`glibc >= 2.36`, `0` AVX, `libwgpu_native.so` enthalten).
- **Tests:** `blood test` (`10/10` grün).
