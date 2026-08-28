#!/usr/bin/env python3
"""Generate sin/reciprocal/font/model tables for the NES 3D demo."""

import math
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "src", "generated.inc")

FOCAL = 180
NEAR = 24
CX = 128
CY = 120

GLYPHS = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:-.+/abcdefghijklmnopqrstuvwxyz"


# 8x8 1bpp, row-major, MSB = left pixel. Hand-packed uppercase HUD font.
FONT = {
    " ": [0, 0, 0, 0, 0, 0, 0, 0],
    "0": [0x3C, 0x66, 0x6E, 0x76, 0x66, 0x66, 0x3C, 0x00],
    "1": [0x18, 0x38, 0x18, 0x18, 0x18, 0x18, 0x7E, 0x00],
    "2": [0x3C, 0x66, 0x06, 0x0C, 0x18, 0x30, 0x7E, 0x00],
    "3": [0x3C, 0x66, 0x06, 0x1C, 0x06, 0x66, 0x3C, 0x00],
    "4": [0x0C, 0x1C, 0x3C, 0x6C, 0x7E, 0x0C, 0x0C, 0x00],
    "5": [0x7E, 0x60, 0x7C, 0x06, 0x06, 0x66, 0x3C, 0x00],
    "6": [0x1C, 0x30, 0x60, 0x7C, 0x66, 0x66, 0x3C, 0x00],
    "7": [0x7E, 0x06, 0x0C, 0x18, 0x30, 0x30, 0x30, 0x00],
    "8": [0x3C, 0x66, 0x66, 0x3C, 0x66, 0x66, 0x3C, 0x00],
    "9": [0x3C, 0x66, 0x66, 0x3E, 0x06, 0x0C, 0x38, 0x00],
    "A": [0x18, 0x3C, 0x66, 0x66, 0x7E, 0x66, 0x66, 0x00],
    "B": [0x7C, 0x66, 0x66, 0x7C, 0x66, 0x66, 0x7C, 0x00],
    "C": [0x3C, 0x66, 0x60, 0x60, 0x60, 0x66, 0x3C, 0x00],
    "D": [0x78, 0x6C, 0x66, 0x66, 0x66, 0x6C, 0x78, 0x00],
    "E": [0x7E, 0x60, 0x60, 0x7C, 0x60, 0x60, 0x7E, 0x00],
    "F": [0x7E, 0x60, 0x60, 0x7C, 0x60, 0x60, 0x60, 0x00],
    "G": [0x3C, 0x66, 0x60, 0x6E, 0x66, 0x66, 0x3C, 0x00],
    "H": [0x66, 0x66, 0x66, 0x7E, 0x66, 0x66, 0x66, 0x00],
    "I": [0x7E, 0x18, 0x18, 0x18, 0x18, 0x18, 0x7E, 0x00],
    "J": [0x3E, 0x0C, 0x0C, 0x0C, 0x0C, 0x6C, 0x38, 0x00],
    "K": [0x66, 0x6C, 0x78, 0x70, 0x78, 0x6C, 0x66, 0x00],
    "L": [0x60, 0x60, 0x60, 0x60, 0x60, 0x60, 0x7E, 0x00],
    "M": [0x63, 0x77, 0x7F, 0x6B, 0x63, 0x63, 0x63, 0x00],
    "N": [0x66, 0x76, 0x7E, 0x7E, 0x6E, 0x66, 0x66, 0x00],
    "O": [0x3C, 0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00],
    "P": [0x7C, 0x66, 0x66, 0x7C, 0x60, 0x60, 0x60, 0x00],
    "Q": [0x3C, 0x66, 0x66, 0x66, 0x6A, 0x6C, 0x36, 0x00],
    "R": [0x7C, 0x66, 0x66, 0x7C, 0x78, 0x6C, 0x66, 0x00],
    "S": [0x3C, 0x66, 0x60, 0x3C, 0x06, 0x66, 0x3C, 0x00],
    "T": [0x7E, 0x18, 0x18, 0x18, 0x18, 0x18, 0x18, 0x00],
    "U": [0x66, 0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x00],
    "V": [0x66, 0x66, 0x66, 0x66, 0x66, 0x3C, 0x18, 0x00],
    "W": [0x63, 0x63, 0x63, 0x6B, 0x7F, 0x77, 0x63, 0x00],
    "X": [0x66, 0x66, 0x3C, 0x18, 0x3C, 0x66, 0x66, 0x00],
    "Y": [0x66, 0x66, 0x66, 0x3C, 0x18, 0x18, 0x18, 0x00],
    "Z": [0x7E, 0x06, 0x0C, 0x18, 0x30, 0x60, 0x7E, 0x00],
    ":": [0x00, 0x18, 0x18, 0x00, 0x18, 0x18, 0x00, 0x00],
    "-": [0x00, 0x00, 0x00, 0x7E, 0x00, 0x00, 0x00, 0x00],
    ".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x18, 0x18, 0x00],
    "+": [0x00, 0x18, 0x18, 0x7E, 0x18, 0x18, 0x00, 0x00],
    "/": [0x02, 0x06, 0x0C, 0x18, 0x30, 0x60, 0x40, 0x00],
    "a": [0x00, 0x00, 0x3C, 0x06, 0x3E, 0x66, 0x3E, 0x00],
    "b": [0x60, 0x60, 0x7C, 0x66, 0x66, 0x66, 0x7C, 0x00],
    "c": [0x00, 0x00, 0x3C, 0x66, 0x60, 0x66, 0x3C, 0x00],
    "d": [0x06, 0x06, 0x3E, 0x66, 0x66, 0x66, 0x3E, 0x00],
    "e": [0x00, 0x00, 0x3C, 0x66, 0x7E, 0x60, 0x3C, 0x00],
    "f": [0x1C, 0x30, 0x30, 0x7C, 0x30, 0x30, 0x30, 0x00],
    "g": [0x00, 0x00, 0x3E, 0x66, 0x66, 0x3E, 0x06, 0x3C],
    "h": [0x60, 0x60, 0x7C, 0x66, 0x66, 0x66, 0x66, 0x00],
    "i": [0x18, 0x00, 0x38, 0x18, 0x18, 0x18, 0x3C, 0x00],
    "j": [0x0C, 0x00, 0x1C, 0x0C, 0x0C, 0x0C, 0x6C, 0x38],
    "k": [0x60, 0x60, 0x66, 0x6C, 0x78, 0x6C, 0x66, 0x00],
    "l": [0x38, 0x18, 0x18, 0x18, 0x18, 0x18, 0x3C, 0x00],
    "m": [0x00, 0x00, 0x66, 0x7F, 0x7F, 0x6B, 0x63, 0x00],
    "n": [0x00, 0x00, 0x7C, 0x66, 0x66, 0x66, 0x66, 0x00],
    "o": [0x00, 0x00, 0x3C, 0x66, 0x66, 0x66, 0x3C, 0x00],
    "p": [0x00, 0x00, 0x7C, 0x66, 0x66, 0x7C, 0x60, 0x60],
    "q": [0x00, 0x00, 0x3E, 0x66, 0x66, 0x3E, 0x06, 0x06],
    "r": [0x00, 0x00, 0x6C, 0x76, 0x60, 0x60, 0x60, 0x00],
    "s": [0x00, 0x00, 0x3E, 0x60, 0x3C, 0x06, 0x7C, 0x00],
    "t": [0x30, 0x30, 0x7C, 0x30, 0x30, 0x30, 0x1C, 0x00],
    "u": [0x00, 0x00, 0x66, 0x66, 0x66, 0x66, 0x3E, 0x00],
    "v": [0x00, 0x00, 0x66, 0x66, 0x66, 0x3C, 0x18, 0x00],
    "w": [0x00, 0x00, 0x63, 0x6B, 0x7F, 0x3E, 0x36, 0x00],
    "x": [0x00, 0x00, 0x66, 0x3C, 0x18, 0x3C, 0x66, 0x00],
    "y": [0x00, 0x00, 0x66, 0x66, 0x66, 0x3E, 0x06, 0x3C],
    "z": [0x00, 0x00, 0x7E, 0x0C, 0x18, 0x30, 0x7E, 0x00],
}


def s8(v):
    v = int(round(v))
    v = max(-127, min(127, v))
    return v & 0xFF


def vec_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vec_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def vec_norm8(v):
    length = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if length < 1e-9:
        return (0, 0, 127)
    return tuple(max(-127, min(127, int(round(c / length * 127)))) for c in v)


def face_normal(verts, face):
    v0, v1, v2 = verts[face[0]], verts[face[1]], verts[face[2]]
    n = vec_cross(vec_sub(v1, v0), vec_sub(v2, v0))
    # Outward-facing: if it points toward origin, flip.
    # For convex hulls around origin, n·v0 should be > 0 for outward.
    dot = n[0] * v0[0] + n[1] * v0[1] + n[2] * v0[2]
    if dot < 0:
        n = (-n[0], -n[1], -n[2])
    return vec_norm8(n)


def unique_edges(faces):
    table = {}
    for fi, face in enumerate(faces):
        n = len(face)
        for i in range(n):
            a, b = face[i], face[(i + 1) % n]
            key = (a, b) if a < b else (b, a)
            table.setdefault(key, []).append(fi)
    edges = []
    for (a, b), fs in table.items():
        f0 = fs[0]
        f1 = fs[1] if len(fs) > 1 else 0xFF
        edges.append((a, b, f0, f1))
    return edges


def scale_verts(verts, s):
    out = []
    for x, y, z in verts:
        out.append((x * s, y * s, z * s))
    return out


def emit_bytes(fp, label, data, signed=False):
    fp.write(f"{label}:\n")
    row = []
    for i, v in enumerate(data):
        if signed:
            v = s8(v)
        row.append(f"${v:02X}")
        if len(row) == 16:
            fp.write("    .byte " + ",".join(row) + "\n")
            row = []
    if row:
        fp.write("    .byte " + ",".join(row) + "\n")
    fp.write("\n")


def model_cube():
    s = 1.0
    verts = [
        (-s, -s, -s), (s, -s, -s), (s, s, -s), (-s, s, -s),
        (-s, -s, s), (s, -s, s), (s, s, s), (-s, s, s),
    ]
    faces = [
        (0, 3, 2, 1),  # -Z near
        (4, 5, 6, 7),  # +Z far
        (0, 1, 5, 4),  # -Y
        (3, 7, 6, 2),  # +Y
        (0, 4, 7, 3),  # -X
        (1, 2, 6, 5),  # +X
    ]
    return "CUBE", scale_verts(verts, 86), faces


def model_tetra():
    verts = [
        (1, 1, 1), (1, -1, -1), (-1, 1, -1), (-1, -1, 1),
    ]
    faces = [
        (0, 1, 2),
        (0, 3, 1),
        (0, 2, 3),
        (1, 3, 2),
    ]
    return "TETRA", scale_verts(verts, 78), faces


def model_pyramid():
    s, h = 1.0, 1.15
    verts = [
        (-s, -0.7, -s), (s, -0.7, -s), (s, -0.7, s), (-s, -0.7, s),
        (0, h, 0),
    ]
    faces = [
        (0, 1, 2, 3),
        (0, 4, 1),
        (1, 4, 2),
        (2, 4, 3),
        (3, 4, 0),
    ]
    return "PYRAMID", scale_verts(verts, 80), faces


def model_octa():
    verts = [
        (1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1),
    ]
    faces = [
        (0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4),
        (0, 5, 2), (2, 5, 1), (1, 5, 3), (3, 5, 0),
    ]
    return "OCTA", scale_verts(verts, 92), faces


def model_stella():
    """Stella octangula: two tetrahedra."""
    t1 = [(1, 1, 1), (1, -1, -1), (-1, 1, -1), (-1, -1, 1)]
    t2 = [(1, 1, -1), (1, -1, 1), (-1, 1, 1), (-1, -1, -1)]
    verts = t1 + t2
    faces = [
        (0, 1, 2), (0, 3, 1), (0, 2, 3), (1, 3, 2),
        (4, 5, 6), (4, 7, 5), (4, 6, 7), (5, 7, 6),
    ]
    return "STELLA", scale_verts(verts, 70), faces


def model_hex():
    r, h = 1.0, 0.72
    verts = []
    for y in (-h, h):
        for i in range(6):
            a = math.pi / 6 + i * math.pi / 3
            verts.append((math.cos(a) * r, y, math.sin(a) * r))
    faces = []
    for i in range(6):
        n = (i + 1) % 6
        faces.append((i, n, n + 6, i + 6))
    faces.append((0, 5, 4, 3))  # bottom as two quads via extra tris below
    # replace caps with triangles
    faces = faces[:6]
    for i in range(1, 5):
        faces.append((0, i + 1, i))
    faces.append((0, 1, 5))
    for i in range(1, 5):
        faces.append((6, 6 + i, 6 + i + 1))
    faces.append((6, 11, 7))
    return "HEX", scale_verts(verts, 78), faces


def model_cobra():
    """Elite-style wide-nosed ship pointing +Z (into the screen when yaw=0)."""
    verts = [
        (0, 8, 110),       # 0 nose
        (-100, 10, -30),   # 1 left wing
        (100, 10, -30),    # 2 right wing
        (0, -32, 20),      # 3 canopy
        (0, 28, -10),      # 4 belly
        (-28, 12, -85),    # 5 left engine
        (28, 12, -85),     # 6 right engine
        (-48, 6, -55),     # 7 left inner
        (48, 6, -55),      # 8 right inner
        (0, 4, -70),       # 9 tail spine
    ]
    faces = [
        (0, 3, 1),
        (0, 2, 3),
        (0, 1, 4),
        (0, 4, 2),
        (3, 2, 8),
        (3, 8, 9),
        (3, 9, 7),
        (3, 7, 1),
        (4, 1, 7),
        (4, 7, 9),
        (4, 9, 8),
        (4, 8, 2),
        (7, 5, 9),
        (8, 9, 6),
        (5, 6, 9),
        (1, 5, 7),
        (2, 8, 6),
    ]
    return "COBRA", verts, faces


def model_icosa():
    phi = (1 + math.sqrt(5)) / 2
    verts = [
        (0, 1, phi), (0, 1, -phi), (0, -1, phi), (0, -1, -phi),
        (1, phi, 0), (1, -phi, 0), (-1, phi, 0), (-1, -phi, 0),
        (phi, 0, 1), (phi, 0, -1), (-phi, 0, 1), (-phi, 0, -1),
    ]
    faces = [
        (0, 2, 8), (0, 8, 4), (0, 4, 6), (0, 6, 10), (0, 10, 2),
        (3, 1, 9), (3, 9, 5), (3, 5, 7), (3, 7, 11), (3, 11, 1),
        (2, 5, 8), (8, 5, 9), (8, 9, 4), (4, 9, 1), (4, 1, 6),
        (6, 1, 11), (6, 11, 10), (10, 11, 7), (10, 7, 2), (2, 7, 5),
    ]
    return "ICOSA", scale_verts(verts, 58), faces


def triangulate(faces):
    tris = []
    for f in faces:
        if len(f) == 3:
            tris.append(tuple(f))
        else:
            for i in range(1, len(f) - 1):
                tris.append((f[0], f[i], f[i + 1]))
    return tris


def pack_model(name, verts, faces):
    if len(verts) > 32:
        raise SystemExit(f"{name}: too many verts {len(verts)}")
    if len(faces) > 32:
        raise SystemExit(f"{name}: too many faces {len(faces)}")
    edges = unique_edges(faces)
    if len(edges) > 64:
        raise SystemExit(f"{name}: too many edges {len(edges)}")
    # One HSR normal per original polygon (first three verts). Edges come
    # from the polygon, so a cube stays 12 edges instead of growing
    # triangulation diagonals.
    tris = [(f[0], f[1], f[2]) for f in faces]
    norms = [face_normal(verts, t) for t in tris]
    return {
        "name": name,
        "verts": [(s8(x), s8(y), s8(z)) for x, y, z in verts],
        "tris": tris,
        "norms": norms,
        "edges": edges,
    }


def emit_model(fp, m):
    name = m["name"]
    fp.write(f"; {name}: {len(m['verts'])} verts, {len(m['tris'])} faces, {len(m['edges'])} edges\n")
    fp.write(f"Model_{name}:\n")
    fp.write(f"    .byte {len(m['verts'])}, {len(m['tris'])}, {len(m['edges'])}\n")
    fp.write(f"    .word {name}_Verts, {name}_Faces, {name}_Norms, {name}_Edges\n")

    fp.write(f"{name}_Verts:\n")
    for x, y, z in m["verts"]:
        fp.write(f"    .byte ${x:02X},${y:02X},${z:02X}\n")

    fp.write(f"{name}_Faces:\n")
    for t in m["tris"]:
        fp.write(f"    .byte {t[0]},{t[1]},{t[2]}\n")

    fp.write(f"{name}_Norms:\n")
    for nx, ny, nz in m["norms"]:
        fp.write(f"    .byte {s8(nx)},{s8(ny)},{s8(nz)}\n")

    fp.write(f"{name}_Edges:\n")
    for a, b, f0, f1 in m["edges"]:
        fp.write(f"    .byte {a},{b},{f0},{f1}\n")
    fp.write("\n")


def main():
    models = [
        pack_model(*model_cube()),
        pack_model(*model_tetra()),
        pack_model(*model_pyramid()),
        pack_model(*model_octa()),
        pack_model(*model_stella()),
        pack_model(*model_hex()),
        pack_model(*model_cobra()),
        pack_model(*model_icosa()),
    ]

    lines = []
    lines.append("; generated by tools/gentables.py -- do not edit\n")
    lines.append(f"; FOCAL={FOCAL} NEAR={NEAR} models={len(models)} glyphs={len(GLYPHS)}\n\n")

    with open(OUT, "w", newline="\n") as fp:
        fp.write("".join(lines))

        sin_tbl = []
        for i in range(256):
            sin_tbl.append(s8(math.sin(i * 2 * math.pi / 256) * 127))
        emit_bytes(fp, "SinTable", sin_tbl)

        recip = []
        for z in range(256):
            if z < NEAR:
                recip.append(255)
            else:
                recip.append(min(255, (FOCAL * 128) // z))
        emit_bytes(fp, "RecipTable", recip)

        fp.write("BitMask:\n")
        fp.write("    .byte $80,$40,$20,$10,$08,$04,$02,$01\n\n")

        fp.write("FontTiles:\n")
        for ch in GLYPHS:
            rows = FONT[ch]
            fp.write(f"    ; '{ch if ch != ' ' else 'space'}'\n")
            fp.write("    .byte " + ",".join(f"${b:02X}" for b in rows) + "\n")
        fp.write("\n")

        fp.write("GlyphMap:\n    ; ASCII 32-122 -> tile index, $FF = missing\n")
        glyph_index = {ch: i for i, ch in enumerate(GLYPHS)}
        vals = []
        for a in range(32, 123):
            ch = chr(a)
            vals.append(glyph_index.get(ch, 0xFF))
        emit_bytes(fp, "GlyphLut", vals)

        for m in models:
            emit_model(fp, m)

        fp.write("ModelTable:\n")
        for m in models:
            fp.write(f"    .word Model_{m['name']}\n")
        fp.write("\n")

        fp.write("ModelNames:\n")
        for m in models:
            padded = (m["name"] + "        ")[:8]
            tiles = [GLYPHS.index(c) for c in padded]
            fp.write(f"    .byte " + ",".join(str(t) for t in tiles) + f"  ; {m['name']}\n")
        fp.write("\n")

        # Starfield seeds: 16 points in a volume.
        fp.write("StarVerts:\n")
        rng = 0xACE1
        for i in range(16):
            rng = (rng * 214013 + 2531011) & 0xFFFFFFFF
            x = ((rng >> 16) & 0xFF) - 128
            rng = (rng * 214013 + 2531011) & 0xFFFFFFFF
            y = ((rng >> 16) & 0xFF) - 128
            rng = (rng * 214013 + 2531011) & 0xFFFFFFFF
            z = ((rng >> 16) & 0x7F)
            fp.write(f"    .byte {s8(x)},{s8(y)},{s8(max(40, z + 40))}\n")
        fp.write("NUM_STARS = 16\n")

    print(f"wrote {OUT}")
    for m in models:
        print(f"  {m['name']:8}  v={len(m['verts']):2} f={len(m['tris']):2} e={len(m['edges']):2}")


if __name__ == "__main__":
    main()
