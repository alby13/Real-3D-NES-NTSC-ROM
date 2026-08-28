; ============================================================================
; tables.asm -- palettes, HUD strings, generated sin/font/models
; ============================================================================

.include "constants.inc"

.export PalShow0, PalShow1, HudRow0, HudRow29, StarTile
.export SinTable, RecipTable, BitMask, FontTiles, GlyphLut
.export ModelTable, ModelNames, StarVerts

.segment "RODATA"

; Bitplane 0 visible: color1 = cyan, color2 = black, color3 = cyan
; Color 3 is cyan so leftover bits in the hidden plane cannot flash white
; where old and new lines overlap (Elite's space view is monochrome).
PalShow0:
    .byte $0F,$2C,$0F,$2C
    .byte $0F,$2C,$0F,$2C
    .byte $0F,$2C,$0F,$2C
    .byte $0F,$2C,$0F,$2C
    .byte $0F,$22,$10,$30
    .byte $0F,$12,$22,$32
    .byte $0F,$00,$10,$20
    .byte $0F,$0C,$1C,$2C

; Bitplane 1 visible: color1 = black, color2 = cyan, color3 = cyan
PalShow1:
    .byte $0F,$0F,$2C,$2C
    .byte $0F,$0F,$2C,$2C
    .byte $0F,$0F,$2C,$2C
    .byte $0F,$0F,$2C,$2C
    .byte $0F,$22,$10,$30
    .byte $0F,$12,$22,$32
    .byte $0F,$00,$10,$20
    .byte $0F,$0C,$1C,$2C

HudRow0:
    .byte "alby13 2026          NTSC"
    .res 32 - (* - HudRow0)

HudRow29:
    .byte "A:MODEL B:SPIN SEL:HSR"
    .res 32 - (* - HudRow29)

StarTile:
    .byte $00,$18,$18,$7E,$18,$18,$00,$00

.include "generated.inc"
