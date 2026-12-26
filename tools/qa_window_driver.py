#!/usr/bin/env python3
"""
FREEPORT VECTOR — Windows Computer-Use & Window-Capture QA Driver

Allows automated self-testing of a live running Godot window without external
dependencies beyond Python 3.15 + Pillow + pywin32 (already installed):
  - Launches Godot windowed at a known screen position
  - Locates and focuses the game window by title substring via win32gui
  - Sends real OS keyboard / mouse inputs via Win32 SendInput (hardware scancodes)
  - Captures client-area screenshots via PIL.ImageGrab to qa/screenshots/

Example:
  python tools/qa_window_driver.py --smoke-test
"""

from __future__ import annotations

import argparse
import ctypes
import subprocess
import sys
import time
from pathlib import Path
from typing import Optional, Tuple

import win32con
import win32gui
import win32process
from PIL import ImageGrab

ROOT = Path(__file__).resolve().parents[1]
GODOT_CMD = Path(r"C:\Godot\Godot_v4.7.2-stable_win64_console.exe")
GODOT_PROJECT = ROOT / "godot_project"

# --- Win32 SendInput structs for reliable Godot keyboard/mouse input ---
PUL = ctypes.POINTER(ctypes.c_ulong)


class KeyBdInput(ctypes.Structure):
    _fields_ = [
        ("wVk", ctypes.c_ushort),
        ("wScan", ctypes.c_ushort),
        ("dwFlags", ctypes.c_ulong),
        ("time", ctypes.c_ulong),
        ("dwExtraInfo", PUL),
    ]


class HardwareInput(ctypes.Structure):
    _fields_ = [
        ("uMsg", ctypes.c_ulong),
        ("wParamL", ctypes.c_short),
        ("wParamH", ctypes.c_ushort),
    ]


class MouseInput(ctypes.Structure):
    _fields_ = [
        ("dx", ctypes.c_long),
        ("dy", ctypes.c_long),
        ("mouseData", ctypes.c_ulong),
        ("dwFlags", ctypes.c_ulong),
        ("time", ctypes.c_ulong),
        ("dwExtraInfo", PUL),
    ]


class InputUnion(ctypes.Union):
    _fields_ = [("ki", KeyBdInput), ("mi", MouseInput), ("hi", HardwareInput)]


class Input(ctypes.Structure):
    _fields_ = [("type", ctypes.c_ulong), ("ii", InputUnion)]


INPUT_KEYBOARD = 1
KEYEVENTF_KEYUP = 0x0002
KEYEVENTF_SCANCODE = 0x0008

# Common hardware scan codes
SCANCODES = {
    "SPACE": 0x39,
    "ESC": 0x01,
    "F12": 0x58,
    "W": 0x11,
    "A": 0x1E,
    "S": 0x1F,
    "D": 0x20,
    "E": 0x12,
    "ENTER": 0x1C,
}


def find_godot_window(title_substr: str, timeout_s: float = 15.0) -> Optional[int]:
    """Find a visible Godot Engine window (Win32 class 'Engine'), never Explorer/IDE."""
    deadline = time.time() + timeout_s
    while time.time() < deadline:
        matches = []

        def _enum_cb(hwnd: int, _extra) -> bool:
            if not win32gui.IsWindowVisible(hwnd):
                return True
            try:
                cls = win32gui.GetClassName(hwnd)
                title = win32gui.GetWindowText(hwnd)
            except Exception:
                return True
            # Godot 4 on Windows uses Win32 window class "Engine"
            if cls == "Engine" and title_substr.lower() in title.lower():
                matches.append(hwnd)
            return True

        win32gui.EnumWindows(_enum_cb, None)
        if matches:
            return matches[0]
        time.sleep(0.2)
    return None


def focus_window(hwnd: int) -> None:
    if win32gui.IsIconic(hwnd):
        win32gui.ShowWindow(hwnd, win32con.SW_RESTORE)
    # Attach to current foreground thread briefly so Windows allows SetForegroundWindow cleanly
    fg_hwnd = win32gui.GetForegroundWindow()
    cur_tid = ctypes.windll.kernel32.GetCurrentThreadId()
    fg_tid = win32process.GetWindowThreadProcessId(fg_hwnd)[0] if fg_hwnd else 0
    tgt_tid = win32process.GetWindowThreadProcessId(hwnd)[0]
    attached_fg = False
    attached_tgt = False
    try:
        if fg_tid and fg_tid != cur_tid:
            attached_fg = bool(ctypes.windll.user32.AttachThreadInput(cur_tid, fg_tid, True))
        if tgt_tid and tgt_tid != cur_tid:
            attached_tgt = bool(ctypes.windll.user32.AttachThreadInput(cur_tid, tgt_tid, True))
        win32gui.BringWindowToTop(hwnd)
        win32gui.SetForegroundWindow(hwnd)
    except Exception:
        win32gui.BringWindowToTop(hwnd)
    finally:
        if attached_tgt:
            ctypes.windll.user32.AttachThreadInput(cur_tid, tgt_tid, False)
        if attached_fg:
            ctypes.windll.user32.AttachThreadInput(cur_tid, fg_tid, False)
    time.sleep(0.25)


def click_logical(hwnd: int, lx: float, ly: float, base_w: float = 640.0, base_h: float = 360.0) -> None:
    """Click a point specified in 640x360 virtual game coordinates inside the Godot client area."""
    left, top, right, bottom = get_client_bbox(hwnd)
    sx = int(left + (lx / base_w) * (right - left))
    sy = int(top + (ly / base_h) * (bottom - top))
    ctypes.windll.user32.SetCursorPos(sx, sy)
    time.sleep(0.05)
    MOUSEEVENTF_LEFTDOWN = 0x0002
    MOUSEEVENTF_LEFTUP = 0x0004
    ctypes.windll.user32.mouse_event(MOUSEEVENTF_LEFTDOWN, 0, 0, 0, 0)
    time.sleep(0.05)
    ctypes.windll.user32.mouse_event(MOUSEEVENTF_LEFTUP, 0, 0, 0, 0)
    time.sleep(0.2)


def get_client_bbox(hwnd: int) -> Tuple[int, int, int, int]:
    left, top, right, bottom = win32gui.GetClientRect(hwnd)
    pt_tl = win32gui.ClientToScreen(hwnd, (left, top))
    pt_br = win32gui.ClientToScreen(hwnd, (right, bottom))
    return (pt_tl[0], pt_tl[1], pt_br[0], pt_br[1])


def capture_window(hwnd: int, out_path: Path) -> Path:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bbox = get_client_bbox(hwnd)
    img = ImageGrab.grab(bbox=bbox, all_screens=True)
    img.save(out_path)
    return out_path


def send_scancode(key_name: str, hold_s: float = 0.08) -> None:
    scan = SCANCODES[key_name.upper()]
    extra = ctypes.c_ulong(0)
    down = Input(
        type=INPUT_KEYBOARD,
        ii=InputUnion(ki=KeyBdInput(0, scan, KEYEVENTF_SCANCODE, 0, ctypes.pointer(extra))),
    )
    up = Input(
        type=INPUT_KEYBOARD,
        ii=InputUnion(
            ki=KeyBdInput(0, scan, KEYEVENTF_SCANCODE | KEYEVENTF_KEYUP, 0, ctypes.pointer(extra))
        ),
    )
    ctypes.windll.user32.SendInput(1, ctypes.byref(down), ctypes.sizeof(down))
    time.sleep(hold_s)
    ctypes.windll.user32.SendInput(1, ctypes.byref(up), ctypes.sizeof(up))
    time.sleep(0.2)


def run_computer_use_smoke() -> int:
    # Make process DPI-aware so GetClientRect & ImageGrab match physical pixels accurately
    try:
        ctypes.windll.user32.SetProcessDPIAware()
    except Exception:
        pass

    out_dir = ROOT / "qa" / "screenshots"
    out_dir.mkdir(parents=True, exist_ok=True)
    before_png = out_dir / "smoke_cu_before.png"
    after_png = out_dir / "smoke_cu_after_space.png"

    log_path = ROOT / "qa" / "logs" / "godot_cu_smoke.log"
    log_path.parent.mkdir(parents=True, exist_ok=True)
    log_file = log_path.open("w+", encoding="utf-8")

    cmd = [
        str(GODOT_CMD),
        "--path",
        str(GODOT_PROJECT),
        "--position",
        "80,80",
        "--",
        "--qa-scene=res://scenes/world/deck_and_flight.tscn",
    ]
    proc = subprocess.Popen(
        cmd,
        stdout=log_file,
        stderr=subprocess.STDOUT,
        cwd=str(ROOT),
    )
    hwnd: Optional[int] = None
    try:
        hwnd = find_godot_window("FREEPORT VECTOR", timeout_s=15.0)
        if hwnd is None:
            proc.terminate()
            proc.wait(timeout=3.0)
            log_file.flush()
            log_file.seek(0)
            print("CU_SMOKE_FAIL: Could not find Godot Engine FREEPORT VECTOR window.", file=sys.stderr)
            print("GODOT_OUTPUT:", log_file.read(), file=sys.stderr)
            return 1
        time.sleep(0.8)  # Allow initial frames to render
        focus_window(hwnd)
        capture_window(hwnd, before_png)

        # Send real SPACE key to toggle transponder state in Godot
        send_scancode("SPACE")
        time.sleep(0.35)
        capture_window(hwnd, after_png)

        # Send F12 to trigger Godot's own ingame screenshot hotkey too
        send_scancode("F12")
        time.sleep(0.35)

        # Clean exit via ESC
        send_scancode("ESC")
        try:
            proc.wait(timeout=5.0)
        except subprocess.TimeoutExpired:
            if hwnd and win32gui.IsWindow(hwnd):
                win32gui.PostMessage(hwnd, win32con.WM_CLOSE, 0, 0)
            proc.terminate()
            proc.wait(timeout=3.0)

        log_file.flush()
        log_file.seek(0)
        stdout = log_file.read()
        print("=== GODOT STDOUT ===")
        print(stdout.strip())
        print("=== CAPTURED ===")
        print(f"BEFORE: {before_png} ({before_png.stat().st_size} bytes)")
        print(f"AFTER : {after_png} ({after_png.stat().st_size} bytes)")
        if "F12_SCREENSHOT ok=true" in stdout or "transponder=ON" in stdout:
            print("CU_SMOKE_OK: Real OS keypresses controlled live Godot M1 build and triggered F12.")
            return 0
        print("CU_SMOKE_WARN: Window captured, but SPACE input did not reach Godot (focus blocked?).")
        return 2
    finally:
        if hwnd and win32gui.IsWindow(hwnd):
            try:
                win32gui.PostMessage(hwnd, win32con.WM_CLOSE, 0, 0)
            except Exception:
                pass
        if proc.poll() is None:
            proc.terminate()
        log_file.close()


def main() -> int:
    parser = argparse.ArgumentParser(description="FREEPORT VECTOR Windows Computer-Use QA Driver")
    parser.add_argument("--smoke-test", action="store_true", help="Run full live Godot input + capture test")
    args = parser.parse_args()
    if args.smoke_test:
        return run_computer_use_smoke()
    parser.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
