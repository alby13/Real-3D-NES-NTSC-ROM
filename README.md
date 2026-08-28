# NTSC NES 3D wireframe demo ROM by alby13, 2026

A real-time 3D wireframe demo for the **NTSC** Nintendo Entertainment System. Vertices live in (X, Y, Z). The 6502 rotates them with standard matrices, projects them through a perspective divide, drops hidden edges, and rasterizes the rest into CHR-RAM. There are no pre-rendered frames, no scaled sprites standing in for meshes, and no fake camera.

It is built to run on an American/Japanese **60 Hz** NES.<br>

<img src="demo-screenshot.jpg" alt="NES 3D wireframe geometric shape" width="70%">

## Why NTSC is the hard part

The NES PPU only accepts VRAM writes during **vblank** — the short freeze between frames. You cannot draw into the visible picture without corrupting it.

| | PAL (Europe) | NTSC (this ROM) |
| --- | --- | --- |
| Refresh | 50 Hz | 60 Hz |
| Vblank scanlines | 70 | 20 |
| CPU cycles in vblank | ~7459 | **~2273** |
| Fraction of the frame you can talk to the PPU | ~20% | ~7% |

*Elite* (NES, 1991) used that extra PAL vblank to stream a new space view. The official NTSC prototype still counted PAL-sized vblanks, so on a real NTSC machine the picture tears. This demo treats **2273 cycles as a hard cap**. The NMI never tries to send a whole frame in one go.

```mermaid
flowchart LR
    subgraph cpu ["Main thread — as many frames as it needs"]
      V["vertices (X,Y,Z)"] --> R["yaw / pitch / roll"]
      R --> P["perspective project"]
      P --> H["hidden-surface removal"]
      H --> L["Bresenham into WRAM tiles"]
    end
    subgraph nmi ["NMI — NTSC vblank, ~2273 cycles"]
      L --> B["8 tiles or 96 nametable bytes"]
      B --> F["palette + nametable flip"]
    end
    F --> S["PPU shows the new bitplane"]
```

## Cartridge

Mapper 1 (MMC1, SNROM-shaped), NES 2.0, **NTSC** timing bit clear.

| | Size | Why it is there |
| --- | --- | --- |
| PRG-ROM | 128 KB | Code, sin/cos, models, reciprocal table |
| CHR-RAM | 8 KB | The PPU has no framebuffer. We *build* 8×8 tiles at runtime |
| WRAM at `$6000` | 8 KB | Two pattern buffers + two nametable buffers |

CHR-ROM would be useless here: every 3D frame is a unique set of line fragments. The tiles have to be writable.

## 1. Coordinate vertices

Each model is a list of signed 8-bit points in object space, plus faces and edges:

```
CUBE_Verts:
    .byte $AA,$AA,$AA     ; (-86, -86, -86)
    .byte $56,$AA,$AA     ; ( 86, -86, -86)
    ...
```

Eight meshes cycle with **A**: cube, tetrahedron, pyramid, octahedron, stella octangula, hexagonal prism, a Cobra-style ship, icosahedron. At most 32 vertices, 32 faces, 64 edges — what an 8-bit multiply loop can finish between uploads.

## 2. Rotation matrices

Angles are 256 units per turn. Sine is a 256-byte table scaled to ±127; cosine is `sin(a + 64)`.

A vertex is multiplied through yaw (Y), then pitch (X), then roll (Z):

```
x' = (x·cos θ − z·sin θ) >> 7
z' = (x·sin θ + z·cos θ) >> 7
```

8×8 signed multiply is a shift-add. After rotation the mesh is pushed down +Z by `CamDist` so the camera sits at the origin looking forward.

## 3. Perspective

No 16-bit divide on the 6502. A 256-byte **reciprocal table** stores `min(255, FOCAL × 128 / z)` for every depth. Screen space is:

```
xs = 128 + (x · recip[z]) >> 7
ys = 120 − (y · recip[z]) >> 7
```

`recip[z]` is unsigned 0–255, so the multiply is signed×unsigned. Treating it as signed would turn nearby vertices (`recip = 255`) into −1 and collapse the mesh to the center of the screen.

Lines that leave the 256×216 viewport are rasterized in 16-bit and **not plotted** off-screen. Clamping endpoints to the box would drag fake edges along the border and burn unique tiles.

## 4. Hidden-surface removal

Each face carries a precomputed object-space normal. The same rotation is applied to the normal. If the rotated Z component points toward the camera (`n_z < 0`), the face is front-facing.

An edge is drawn if **either** adjacent face is visible. Back edges disappear. **Select** turns this off for a full wireframe.

## 5. Drawing into tiles, not a bitmap

The NES is a tile machine. A 256×216 view is 32×27 = 864 cells, but pattern table 0 only has 256 tiles, and the HUD font already owns the first 80.

The engine uses a **sparse tile** trick:

1. The nametable starts as tile 0 (blank).
2. When a Bresenham pixel lands in an empty cell, the next free CHR tile is allocated (plane 0 counts up from tile 80; plane 1 counts down from 255).
3. The pixel is OR’d into that tile’s 8-byte monochrome pattern in WRAM.

A large cube typically dirties ~140 unique tiles, not 864. Empty space is free.

The 8 KB WRAM holds:

| Buffer | Role |
| --- | --- |
| `PatBuf0` / `PatBuf1` | 8 bytes × 176 tiles, one bitplane each |
| `NtBuf0` / `NtBuf1` | 27×32 nametable for the 3D window |

## 6. The “invisible ink” bitplane

A NES tile is 16 bytes: two 8-byte bitplanes. Combined they make four colors. For a monochrome space view those two planes are **two independent 1-bit screens packed in the same CHR**.

| Palette | Color 0 | Color 1 | Color 2 | Color 3 |
| --- | --- | --- | --- | --- |
| Show plane 0 | black `$0F` | **cyan `$2C`** | black | cyan |
| Show plane 1 | black | black | **cyan `$2C`** | cyan |

- Color 1 pixels = bitplane 0 only.
- Color 2 pixels = bitplane 1 only.
- Color 3 = both. Kept cyan so leftover overlap cannot flash white.

The NMI writes **only the hidden bitplane** (8 bytes, skip 8). The visible picture does not change. When the hidden plane is complete, the palette is swapped in one vblank: old lines go black, new lines go cyan, at the same instant.

HUD glyphs are burned into **both** bitplanes, so the title stays visible across the flip.

## 7. Two nametables, one flip

Rewriting the *visible* nametable while tiles still hold the previous frame’s bitplane is what made lines crawl and flash. Vertical mirroring gives two distinct nametables:

| Shown | Bitplane | Nametable |
| --- | --- | --- |
| Frame A | 0 | `$2000` |
| Frame B | 1 | `$2400` |

The NMI fills the **hidden** nametable (`$2040` or `$2440`, rows 2–28). `PPUCTRL` bit 0 and the palette switch together. The nametable you can see is never written.

## 8. Splitting the upload across NTSC vblanks

~2273 CPU cycles is not enough for 140 tiles × 8 bytes plus 864 nametable bytes. The NMI is a state machine with **fixed batch sizes** that are known to fit, no cycle-counting guesswork:

| Phase | Per NMI | OAM DMA? |
| --- | --- | --- |
| Patterns | 8 tiles × 8 bytes into the hidden bitplane | no |
| Nametable | 96 bytes, sequential | no |
| Flip | 32 palette bytes + HUD + nametable select | no |

Sprite DMA is 513 cycles; it only runs on idle frames so stars keep moving when the 3D upload is idle. Worst measured NMI is about **1800 cycles**, under the 2273 budget.

The main thread does not wait on vblank for math. It builds a whole mesh in WRAM (that can take several displayed frames), flags the buffer, and parks until the NMI has flipped.


## The Source Code

Build glue<br>
• build.py<br>
• nes.cfg<br>
• tools/gentables.py (writes src/generated.inc before assemble)

Source (assembled)<br>
• src/header.asm<br>
• src/zeropage.asm<br>
• src/zeropage.inc<br>
• src/constants.inc<br>
• src/mapper.asm<br>
• src/input.asm<br>
• src/math.asm<br>
• src/draw.asm<br>
• src/tables.asm (includes generated.inc)<br>
• src/main.asm

python build.py runs gentables.py, assembles those .asm files, links with nes.cfg, and writes nes3ddemo.nes.

## Build

Python 3 + [cc65](https://cc65.github.io/) (`ca65` / `ld65`).

```bash
python build.py            # → nes3ddemo.nes
python build.py --test     # 6502 harness, asserts NTSC NMI budget
python build.py --shot     # PNG dumps of the PPU
python build.py --run      # Mesen / rustynes if present
```

`tools/gentables.py` emits `src/generated.inc` (sin, reciprocal, font, meshes) before assemble.

## Controls

| Input | Action |
| --- | --- |
| Left / Right | Yaw |
| Up / Down | Zoom |
| **A** | Next model |
| **B** | Auto-spin on/off |
| **Select** | Hidden-surface removal on/off |
| **Start** | Reset angles |

Load `nes3ddemo.nes` in any NTSC NES emulator. PAL mode will run, but the NMI batches are sized for 60 Hz.

## Layout

```
src/
  math.asm      multiply, trig, rotate, project
  draw.asm      tile allocator, Bresenham, HSR
  main.asm      reset, NMI batches, palette / nametable flip
  mapper.asm    MMC1
  tables.asm    palettes, HUD, generated.inc
nes.cfg         128 KB PRG, 8 KB CHR-RAM, 8 KB WRAM
```
