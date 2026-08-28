; ============================================================================
; constants.inc -- hardware registers and engine constants
; ============================================================================

.ifndef CONSTANTS_INC
CONSTANTS_INC = 1

; ---- PPU ------------------------------------------------------------------
PPUCTRL     = $2000
PPUMASK     = $2001
PPUSTATUS   = $2002
OAMADDR     = $2003
OAMDATA     = $2004
PPUSCROLL   = $2005
PPUADDR     = $2006
PPUDATA     = $2007
OAMDMA      = $4014

CTRL_NMI        = %10000000
CTRL_SPR_8X16   = %00100000
CTRL_BG_1000    = %00010000
CTRL_SPR_1000   = %00001000
CTRL_INC32      = %00000100
CTRL_NT_X       = %00000001
CTRL_NT_Y       = %00000010

; BG patterns at $0000 (3D + HUD). Sprites at $1000 (stars).
CTRL_BASE       = CTRL_NMI | CTRL_SPR_1000

MASK_SPR_ON     = %00010000
MASK_BG_ON      = %00001000
MASK_SPR_L8     = %00000100
MASK_BG_L8      = %00000010
MASK_NORMAL     = MASK_SPR_ON | MASK_BG_ON | MASK_SPR_L8 | MASK_BG_L8

STAT_VBLANK     = %10000000

; ---- APU / input ----------------------------------------------------------
APUSTATUS   = $4015
APUFRAME    = $4017
JOY1        = $4016
JOY2        = $4017

BTN_A       = %10000000
BTN_B       = %01000000
BTN_SELECT  = %00100000
BTN_START   = %00010000
BTN_UP      = %00001000
BTN_DOWN    = %00000100
BTN_LEFT    = %00000010
BTN_RIGHT   = %00000001

; ---- MMC1 -----------------------------------------------------------------
MMC1_CTRL   = $8000
MMC1_CHR0   = $A000
MMC1_CHR1   = $C000
MMC1_PRG    = $E000

MMC1_MIRROR_MASK = %00000011
MMC1_PRG_MASK    = %00001111

; PRG mode 3 (last bank fixed at $C000) + CHR 8KB + vertical mirroring.
; Vertical mirroring makes $2000 and $2400 distinct, so each bitplane
; gets its own nametable and we can flip both in one vblank.
MMC1_CTRL_BASE  = %00001110
MIRROR_VERT     = %00000010

OAM_BUF     = $0200

; ---- viewport -------------------------------------------------------------
; Two HUD rows on top (0-1), one status row at the bottom (29).
; 3D lives in rows 2-28: 27 rows * 8 = 216 pixels, y = 16..231.
VIEW_TOP        = 16
VIEW_BOTTOM     = 231
VIEW_ROWS       = 27
VIEW_COLS       = 32
NT_3D_BYTES     = VIEW_ROWS * VIEW_COLS   ; 864
NT_3D_PPU       = $2040                   ; row 2 of nametable 0
NT_3D_PPU_1     = $2440                   ; row 2 of nametable 1

; Tile 0 is blank. Tiles 1..NUM_GLYPHS-1 are the HUD font (both bitplanes).
; Tiles FIRST_3D_TILE..255 are sparse line fragments (one bitplane each).
FIRST_3D_TILE   = 80
MAX_3D_TILES    = 256 - FIRST_3D_TILE     ; 176 unique line tiles

; NTSC vblank is ~2273 CPU cycles. Batches are sized to finish with a
; margin even after sprite DMA (513). See nmi.asm for the arithmetic.
PAT_PER_NMI     = 8
NT_PER_NMI      = 96

; Upload phases
PHASE_IDLE      = 0
PHASE_PAT       = 1
PHASE_NT        = 2
PHASE_FLIP      = 3

; Flags
FLAG_AUTO       = %00000001
FLAG_HSR        = %00000010

NEAR_Z          = 24
CAM_DIST_DEFAULT = 224
CAM_DIST_MIN    = 96
CAM_DIST_MAX    = 250

MAX_VERTS       = 32
MAX_FACES       = 32
MAX_EDGES       = 64
MAX_STARS       = 16

NUM_PLAYERS     = 1
NUM_MODELS      = 8
NUM_GLYPHS      = 68

.endif
