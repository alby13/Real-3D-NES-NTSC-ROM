#!/usr/bin/env python3
"""
build.py -- NES 3D Demo (NTSC)

    python build.py            assemble and link nes3ddemo.nes
    python build.py --clean    remove build artifacts first
    python build.py --run      build then launch in Mesen / rustynes
    python build.py --test     build then run test/test_demo.py
    python build.py --shot     build then write PNG screenshots
"""

import argparse
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
BUILD = os.path.join(ROOT, "build")
OUT = os.path.join(ROOT, "nes3ddemo.nes")
CFG = os.path.join(ROOT, "nes.cfg")
NAME = "nes3ddemo"

SOURCES = [
    "header.asm",
    "zeropage.asm",
    "mapper.asm",
    "input.asm",
    "math.asm",
    "draw.asm",
    "tables.asm",
    "main.asm",
]

CANDIDATE_DIRS = [
    os.environ.get("CC65_HOME", ""),
    r"C:\cc65",
    os.path.join(ROOT, "psycho2036", "tinywizards", "tools", "cc65"),
    os.path.join(ROOT, "psycho2036", "minirobothero", "tools", "cc65"),
    os.path.join(ROOT, "psycho2036", "tools", "cc65"),
]


def find_cc65():
    exe = ".exe" if os.name == "nt" else ""
    on_path = shutil.which("ca65"), shutil.which("ld65")
    if all(on_path):
        return on_path
    for base in CANDIDATE_DIRS:
        if not base:
            continue
        for sub in ("bin", ""):
            ca = os.path.join(base, sub, "ca65" + exe)
            ld = os.path.join(base, sub, "ld65" + exe)
            if os.path.isfile(ca) and os.path.isfile(ld):
                return ca, ld
    sys.exit("ERROR: cc65 not found")


def run(cmd, cwd=None):
    print("  " + " ".join(os.path.basename(c) if i == 0 else c
                          for i, c in enumerate(cmd)))
    result = subprocess.run(cmd, cwd=cwd or SRC)
    if result.returncode != 0:
        sys.exit(f"\nFAILED: {os.path.basename(cmd[0])} returned "
                 f"{result.returncode}")


def generate():
    print("[1/3] tables")
    run([sys.executable, os.path.join(ROOT, "tools", "gentables.py")],
        cwd=ROOT)


def assemble(ca65):
    print("[2/3] assemble")
    os.makedirs(BUILD, exist_ok=True)
    objs = []
    for src in SOURCES:
        obj = os.path.join(BUILD, os.path.splitext(src)[0] + ".o")
        objs.append(obj)
        run([ca65, "-t", "nes", "-g", "-I", SRC, "-o", obj,
             os.path.join(SRC, src)])
    return objs


def link(ld65, objs):
    print("[3/3] link")
    run([ld65, "-C", CFG, "-o", OUT,
         "--dbgfile", os.path.join(BUILD, NAME + ".dbg"),
         "-m", os.path.join(BUILD, NAME + ".map"),
         "--obj-path", BUILD] + objs, cwd=ROOT)


def clean():
    if os.path.isdir(BUILD):
        shutil.rmtree(BUILD)
    if os.path.isfile(OUT):
        os.remove(OUT)
    gen = os.path.join(SRC, "generated.inc")
    if os.path.isfile(gen):
        os.remove(gen)
    print("cleaned")


def launch():
    candidates = [
        os.path.join(ROOT, "psycho2036", "mesen", "Mesen.exe"),
        os.path.join(ROOT, "psycho2036", "tinywizards", "mesen", "Mesen.exe"),
        os.path.join(ROOT, "psycho2036", "minirobothero", "rustynes",
                     "target", "release", "nes_rust.exe"),
        os.path.join(ROOT, "psycho2036", "tinywizards", "rustynes",
                     "target", "release", "nes_rust.exe"),
    ]
    candidates = [p for p in candidates if os.path.isfile(p)]
    candidates += [p for p in (shutil.which(n) for n in
                               ("Mesen", "mesen", "fceux", "Nestopia")) if p]
    if candidates:
        exe = candidates[0]
        print(f"launching {os.path.basename(exe)}")
        subprocess.Popen([exe, OUT])
        return
    print(f"No emulator found -- open {os.path.basename(OUT)} manually.")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--clean", action="store_true")
    ap.add_argument("--run", action="store_true")
    ap.add_argument("--test", action="store_true")
    ap.add_argument("--shot", action="store_true")
    args = ap.parse_args()

    if args.clean:
        clean()

    ca65, ld65 = find_cc65()
    generate()
    objs = assemble(ca65)
    link(ld65, objs)

    size = os.path.getsize(OUT)
    expected = 16 + 8 * 16384
    status = "OK" if size == expected else f"UNEXPECTED (want {expected})"
    print(f"\n  {OUT}")
    print(f"  {size} bytes  [{status}]")

    if args.test or args.shot:
        print()
        extra = ["--shot"] if args.shot else []
        result = subprocess.run(
            [sys.executable, os.path.join(ROOT, "test", "test_demo.py")]
            + extra)
        if result.returncode != 0:
            sys.exit("\nFAILED: tests did not pass")

    if args.run:
        launch()


if __name__ == "__main__":
    main()
