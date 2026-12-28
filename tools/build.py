#!/usr/bin/env python3
"""Build 7800 Driver: assemble, put the banks together, sign, and add the .a78 header.

    python3 tools/build.py            both carts, from what's in src/ (needs wasmtime only)
    python3 tools/build.py --one      only the one-player cart: build/7800_Driver.a78
    python3 tools/build.py --two      only the two-player cart: build/7800_Driver_2P.a78
    python3 tools/build.py --assets   first make src/gen and src/gen2 again (the pictures need numpy and Pillow). With --one or --two, just that one's

Each is 128K: seven 16K banks at $8000 (the road, six stages, the font and what START runs, src/boot.asm, after the last), and 16K fixed at $C000.
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
B = ROOT / "build"
GEN = ROOT / "src/gen"
TWO = "--two" in sys.argv
PICS = ROOT / "src/gen2" if TWO else GEN      # the two-player cart's pictures are half as high
NAME = "7800_Driver_2P" if TWO else "7800_Driver"
BOOT = 0xAC00                                 # in bank 6, as in src/main.asm
WORK = "two" if TWO else "driver"
TITLE = "7800 Driver"


def wasm(cwd, *args):
    return subprocess.run(["wasmtime", "run", "--dir=.", *args], cwd=cwd, capture_output=True, text=True)


def header(size):
    h = bytearray(128)
    h[0] = 4
    h[1:10] = b"ATARI7800"
    h[17:17 + len(TITLE)] = TITLE.encode()
    h[49:53] = size.to_bytes(4, "big")
    h[53:55] = (0x0446).to_bytes(2, "big")      # SuperGame, RAM at $4000, POKEYs at $0440 and $0450
    h[55], h[56] = 3, 1                         # a paddle; a joystick
    h[58] = 2                                   # a SaveKey in port 2
    h[59:62] = b"ACM"                           # the AstroCart's math unit
    h[67] = 3                                   # and for emulators that read v4: POKEYs
    h[100:128] = b"ACTUAL CART DATA STARTS HERE"
    return bytes(h)


def symbols(work=WORK):
    return {m[1]: int(m[2], 16) for m in re.finditer(r"^(\S+)\s+([0-9a-f]{4,})", (B / f"{work}.sym").read_text(), re.M)}


def main():
    if not TWO and "--one" not in sys.argv:     # both, one after the other; and the second even if the first fails, to see what's wrong with each
        sys.exit(max([subprocess.run([sys.executable, __file__, one, *sys.argv[1:]]).returncode for one in ("--one", "--two")]))
    B.mkdir(exist_ok=True)
    if "--assets" in sys.argv:
        for t in ("gfx", "music"):
            subprocess.run([sys.executable, str(ROOT / "tools" / f"{t}.py")] + ["--two"] * TWO, check=True)
    out = B / f"{WORK}.bin"
    out.unlink(missing_ok=True)
    r = wasm(ROOT, "tools/dasm/dasm.wasm", "src/main.asm", "-Isrc", f"-I{PICS.relative_to(ROOT)}", f"-DTWO={int(TWO)}", "-f3", f"-obuild/{WORK}.bin", f"-lbuild/{WORK}.lst", f"-sbuild/{WORK}.sym")
    log = r.stdout + r.stderr
    (B / f"{WORK}.log").write_text(log)
    if not out.exists() or re.search(r"error|unresolved|not found|overflow", log, re.I):
        sys.exit("\n".join([x for x in log.splitlines() if x.strip()][-40:]) + "\nASSEMBLY FAILED")
    code = out.read_bytes()                     # from BOOT to the end
    if len(code) != 0x10000 - BOOT:
        sys.exit(f"the program is {len(code)} bytes, not {0x10000 - BOOT}")
    boot, main16 = code[:-0x4000], code[-0x4000:]
    banks = [(PICS / "road.bin").read_bytes()] + [(PICS / f"stage{n}.bin").read_bytes() for n in range(1, 7)]
    banks[6] += ((PICS / "font.bin").read_bytes() + (PICS / "logo.bin").read_bytes())
    if len(banks[6]) != BOOT - 0x8000:
        sys.exit(f"bank 6 has {len(banks[6])} bytes before BOOT, not {BOOT - 0x8000}")
    banks[6] += boot
    out.write_bytes(b"".join(b.ljust(0x4000, b"\0") for b in banks) + main16)
    r = wasm(B, str(ROOT / "tools/dasm/7800sign.wasm"), "-w", f"{WORK}.bin")
    if r.returncode:
        sys.exit("signing failed: " + r.stdout + r.stderr)
    rom = out.read_bytes()
    (B / f"{NAME}.a78").write_bytes(header(len(rom)) + rom)
    s = symbols()
    ends = [("code", "END_C000", 0xFF7A), ("bank 6", "BOOT_END", 0xC000), ("zero page", "ZP_END", 0xB0), ("and", "ZP2_END", 0xF8), ("vars2", "VARS2_END", 0x2040),
            ("vars3", "VARS3_END", 0x2140), ("vars4", "VARS4_END", 0x2800)]
    print("free: " + ", ".join(f"{n} {top - s[e]}" for n, e, top in ends))
    print(f"built build/{NAME}.a78")


if __name__ == "__main__":
    main()
