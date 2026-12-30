# -*- coding: utf-8 -*-
"""Re-export ship GLBs from scenes_v2 (now including anchor empties)."""
import bpy, os, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common  # noqa: E402


def main():
    for fn in sorted(os.listdir(common.OUT_BLEND)):
        if not fn.endswith(".blend") or "_interior" in fn:
            continue
        t0 = time.time()
        bpy.ops.wm.open_mainfile(filepath=os.path.join(common.OUT_BLEND, fn))
        tag = fn[:-6]
        common.export_glb(common.OUT_GLB_SHIPS / (tag + ".glb"))
        print(f"[reexport] {tag} done in {time.time() - t0:.1f}s")
    print("[reexport] ALL DONE")


main()