# BENCHMARKS — FREEPORT VECTOR 3D-Pipeline (Model Lab v2)

Hardware context: **Intel Xeon W3565/X5670-Klasse (old, NON-AVX), GTX 1080 (not used — Cycles CPU)**, Windows, Blender 5.3.1 headless (`G:\Tools\Blender\blender.exe --background`). Cycles CPU renders, Freestyle ink on. All timings are wall-clock, logged by `blender_assets/scripts/model_lab_v2/common.py::bench()`.

Baseline purpose: the movie pipeline ("Found on Vespera-IV" intro film) must be reproducible on this machine.

---- [02:49:00] === export_existing_scenes START ===
- [02:49:00] open wreck_drift_04.blend: 0.3s
- [02:49:04] glb export wreck_drift_04.glb: 438 KB in 4.1s
- [02:49:21] render wreck_drift_04_front34.png 560x560 12spp: 17.1s
- [02:49:41] render wreck_drift_04_side.png 560x560 12spp: 19.3s
- [02:49:41] open cargo_pod_drift.blend: 0.3s
- [02:49:41] glb export cargo_pod_drift.glb: 148 KB in 0.1s
- [02:50:01] render cargo_pod_drift_front34.png 560x560 12spp: 20.2s
- [02:50:20] render cargo_pod_drift_side.png 560x560 12spp: 18.9s
- [02:50:20] open fortuna_rex.blend: 0.3s
- [02:50:21] glb export fortuna_rex.glb: 437 KB in 0.4s
- [02:50:43] render fortuna_rex_front34.png 560x560 12spp: 22.3s
- [02:51:05] render fortuna_rex_side.png 560x560 12spp: 22.0s
- [02:51:05] === export_existing_scenes DONE ===
- [02:51:22] === model_lab_v2 ship build START ===
- [02:51:24] build sc_wren_1_v2: 107 objects in 2.4s
- [02:51:27] glb export sc_wren_1_v2.glb: 255 KB in 2.4s
- [02:52:11] render sc_wren_1_v2_front34.png 640x640 14spp: 43.8s
- [02:53:12] render sc_wren_1_v2_side.png 640x640 14spp: 60.5s
- [02:53:52] render sc_wren_1_v2_rear34.png 640x640 14spp: 40.9s
- [02:54:40] render sc_wren_1_v2_top.png 640x640 14spp: 47.7s
- [02:54:43] build npc_cpc_patrol: 86 objects in 2.4s
- [02:54:44] glb export npc_cpc_patrol.glb: 227 KB in 1.0s
- [02:55:27] render npc_cpc_patrol_front34.png 640x640 14spp: 43.2s
- [02:56:13] render npc_cpc_patrol_side.png 640x640 14spp: 45.5s
- [02:57:05] render npc_cpc_patrol_rear34.png 640x640 14spp: 52.5s
- [02:57:54] render npc_cpc_patrol_top.png 640x640 14spp: 48.9s
- [02:57:56] build mv_kestrel_7_v2: 111 objects in 2.2s
- [02:57:58] glb export mv_kestrel_7_v2.glb: 266 KB in 1.1s
- [02:58:44] render mv_kestrel_7_v2_front34.png 640x640 14spp: 45.6s
- [02:59:20] render mv_kestrel_7_v2_side.png 640x640 14spp: 36.2s
- [03:00:05] render mv_kestrel_7_v2_rear34.png 640x640 14spp: 45.1s
- [03:00:52] render mv_kestrel_7_v2_top.png 640x640 14spp: 46.7s
- [03:00:54] build fv_albatross_heavy_v2: 102 objects in 2.7s
- [03:00:56] glb export fv_albatross_heavy_v2.glb: 247 KB in 0.9s
- [03:01:34] render fv_albatross_heavy_v2_front34.png 640x640 14spp: 37.5s
- [03:02:06] render fv_albatross_heavy_v2_side.png 640x640 14spp: 32.9s
- [03:02:37] render fv_albatross_heavy_v2_rear34.png 640x640 14spp: 30.4s
- [03:03:07] render fv_albatross_heavy_v2_top.png 640x640 14spp: 30.5s
- [03:03:08] build sv_vanguard_gunship_v2: 78 objects in 0.8s
- [03:03:09] glb export sv_vanguard_gunship_v2.glb: 216 KB in 0.4s
- [03:03:36] render sv_vanguard_gunship_v2_front34.png 640x640 14spp: 27.7s
- [03:04:13] render sv_vanguard_gunship_v2_side.png 640x640 14spp: 36.8s
- [03:04:51] render sv_vanguard_gunship_v2_rear34.png 640x640 14spp: 38.0s
- [03:05:33] render sv_vanguard_gunship_v2_top.png 640x640 14spp: 42.2s
- [03:05:34] build sc_dart_viper_v2: 55 objects in 0.8s
- [03:05:35] glb export sc_dart_viper_v2.glb: 173 KB in 0.6s
- [03:06:17] render sc_dart_viper_v2_front34.png 640x640 14spp: 42.3s
- [03:06:53] render sc_dart_viper_v2_side.png 640x640 14spp: 36.0s
- [03:07:32] render sc_dart_viper_v2_rear34.png 640x640 14spp: 38.3s
- [03:07:59] render sc_dart_viper_v2_top.png 640x640 14spp: 27.4s
- [03:08:00] build mv_leviathan_hauler_v2: 101 objects in 1.5s
- [03:08:01] glb export mv_leviathan_hauler_v2.glb: 222 KB in 0.6s
