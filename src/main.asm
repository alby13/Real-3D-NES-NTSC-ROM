; ============================================================================
; main.asm -- reset, NMI, main loop
; ============================================================================
;
; NTSC vblank is ~2273 CPU cycles. The NMI never overruns that: it sends a
; fixed batch of hidden-bitplane tiles or nametable bytes, then restores
; scroll. When a frame is fully in the PPU it writes the "invisible ink"
; palette so the new bitplane flashes on and the old one vanishes.
;
; 3D math and Bresenham run on the main thread across as many visible
; frames as they need. The PPU is only touched from NMI (after boot).

.include "constants.inc"
.include "zeropage.inc"

.import MapperInit, SetPRGBank
.import ReadInput
.import MulS8, Asr7, BuildTrig, TransformAll, ProjectAll, LoadModel, ScaleByRecip
.import ClearDrawBuf, UsePlane, DrawEdges
.import PatBuf0, PatBuf1, NtBuf0, NtBuf1
.import PalShow0, PalShow1, HudRow0, HudRow29, StarTile
.import FontTiles, GlyphLut, ModelNames, StarVerts, RecipTable, SinTable
.import CamX, CamY, CamZ, ScrXLo, ScrXHi, ScrYLo, ScrYHi, VertOk

.segment "OAMBUF"
OamBuffer:  .res 256

.segment "CODE"

.proc Reset
    sei
    cld
    ldx #$40
    stx APUFRAME
    ldx #$FF
    txs
    inx
    stx PPUCTRL
    stx PPUMASK
    stx $4010

    bit PPUSTATUS
@vblank1:
    bit PPUSTATUS
    bpl @vblank1

    lda #0
    tax
@clear:
    sta $0000,x
    sta $0100,x
    sta $0300,x
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne @clear

    lda #$FF
    ldx #0
@oam:
    sta OAM_BUF,x
    inx
    bne @oam

@vblank2:
    bit PPUSTATUS
    bpl @vblank2

    jsr MapperInit
    lda #0
    jsr SetPRGBank

    jsr InitPPU

    lda #CAM_DIST_DEFAULT
    sta CamDist
    lda #FLAG_AUTO | FLAG_HSR
    sta Flags
    lda #0
    sta ModelId
    sta AngX
    sta AngY
    sta AngZ
    sta HiddenPlane         ; plane 0 visible at boot (empty)
    lda #1
    sta DrawPlane           ; draw into plane 1 first
    sta HudDirty
    lda ModelId
    jsr LoadModel

    lda #CTRL_BASE
    sta SoftPPUCTRL
    sta PPUCTRL
    lda #MASK_NORMAL
    sta SoftPPUMASK
    sta PPUMASK
    jmp MainLoop
.endproc

; ---------------------------------------------------------------------------
; MainLoop
; ---------------------------------------------------------------------------
.proc MainLoop
@wait:
    lda NmiBusy
    beq @ready
    lda NmiDone
@spin:
    ldx NmiBusy
    beq @ready
    cmp NmiDone
    beq @spin
    jsr ReadInput
    jsr HandleButtons
    jmp @wait
@ready:
    jsr ReadInput
    jsr HandleButtons
    jsr HandleAuto
    jsr BuildTrig

    lda DrawPlane
    jsr UsePlane
    jsr ClearDrawBuf
    jsr TransformAll
    jsr ProjectAll
    jsr DrawEdges
    lda NextTile
    sta TilesThisFrame
    jsr DrawStars

    lda DrawPlane
    sta UploadPlane
    lda #0
    sta UploadIndex
    sta UploadIndexHi
    lda #PHASE_PAT
    sta UploadPhase
    lda #1
    sta NmiBusy

    lda DrawPlane
    eor #1
    sta DrawPlane
    jmp MainLoop
.endproc

; ---------------------------------------------------------------------------
; HandleInput
; ---------------------------------------------------------------------------
.proc HandleButtons
    lda BtnNew
    and #BTN_A
    beq @noa
    inc ModelId
    lda ModelId
    cmp #NUM_MODELS
    bcc @modok
    lda #0
    sta ModelId
@modok:
    lda ModelId
    jsr LoadModel
    lda #1
    sta HudDirty
@noa:
    lda BtnNew
    and #BTN_B
    beq @nob
    lda Flags
    eor #FLAG_AUTO
    sta Flags
    lda #1
    sta HudDirty
@nob:
    lda BtnNew
    and #BTN_SELECT
    beq @nosel
    lda Flags
    eor #FLAG_HSR
    sta Flags
    lda #1
    sta HudDirty
@nosel:
    lda BtnNew
    and #BTN_START
    beq @nost
    lda #0
    sta AngX
    sta AngY
    sta AngZ
@nost:
    lda Btn
    and #BTN_LEFT
    beq @nl
    lda AngY
    sec
    sbc #2
    sta AngY
@nl:
    lda Btn
    and #BTN_RIGHT
    beq @nr
    lda AngY
    clc
    adc #2
    sta AngY
@nr:
    lda Btn
    and #BTN_UP
    beq @nu
    lda CamDist
    cmp #CAM_DIST_MIN+1
    bcc @nu
    dec CamDist
@nu:
    lda Btn
    and #BTN_DOWN
    beq @nd
    lda CamDist
    cmp #CAM_DIST_MAX
    bcs @nd
    inc CamDist
@nd:
    rts
.endproc

.proc HandleAuto
    lda Flags
    and #FLAG_AUTO
    beq @off
    inc AngY
    lda FrameCount
    and #1
    bne @off
    inc AngX
@off:
    rts
.endproc

; ---------------------------------------------------------------------------
; DrawStars -- project 16 star vertices into sprites
; ---------------------------------------------------------------------------
.proc DrawStars
    lda #0
    sta VertIdx
    lda #<StarVerts
    sta PtrLo
    lda #>StarVerts
    sta PtrHi
@loop:
    lda VertIdx
    cmp #MAX_STARS
    bcc @go
    rts
@go:
    lda VertIdx
    sta Tmp0
    asl a
    clc
    adc Tmp0
    tay
    lda (PtrLo),y
    sta RotX
    iny
    lda (PtrLo),y
    sta RotY
    iny
    lda (PtrLo),y
    sta RotZ

    ; yaw only -- cheap parallax
    lda RotX
    sta MulA
    lda CosY
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi
    lda RotZ
    sta MulA
    lda SinY
    sta MulB
    jsr MulS8
    lda AccLo
    sec
    sbc ProdLo
    sta AccLo
    lda AccHi
    sbc ProdHi
    sta AccHi
    lda AccLo
    sta ProdLo
    lda AccHi
    sta ProdHi
    jsr Asr7
    sta Tmp2                ; x'

    lda RotX
    sta MulA
    lda SinY
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi
    lda RotZ
    sta MulA
    lda CosY
    sta MulB
    jsr MulS8
    lda AccLo
    clc
    adc ProdLo
    sta AccLo
    lda AccHi
    adc ProdHi
    sta AccHi
    lda AccLo
    sta ProdLo
    lda AccHi
    sta ProdHi
    jsr Asr7
    sta Tmp3                ; z'

    lda Tmp3
    bpl @zpos
    jmp @hide
@zpos:
    clc
    adc CamDist
    bcs @hide
    cmp #NEAR_Z
    bcc @hide
    tay
    lda RecipTable,y
    sta RecVal

    lda Tmp2
    jsr ScaleByRecip
    lda AccLo
    clc
    adc #128
    sta Tmp4
    lda AccHi
    adc #0
    bne @hide

    lda RotY
    jsr ScaleByRecip
    lda #120
    sec
    sbc AccLo
    sta Tmp5
    lda #0
    sbc AccHi
    bne @hide
    cmp #VIEW_TOP
    bcc @hide
    cmp #VIEW_BOTTOM
    bcs @hide

    lda VertIdx
    asl a
    asl a
    tax
    lda Tmp5
    sec
    sbc #1
    sta OAM_BUF,x
    lda #0
    sta OAM_BUF+1,x
    lda VertIdx
    and #3
    sta OAM_BUF+2,x
    lda Tmp4
    sta OAM_BUF+3,x
    jmp @next
@hide:
    lda VertIdx
    asl a
    asl a
    tax
    lda #$FF
    sta OAM_BUF,x
@next:
    inc VertIdx
    jmp @loop
.endproc

; ---------------------------------------------------------------------------
; NMI -- fixed-size PPU batches, never overruns NTSC vblank
; ---------------------------------------------------------------------------
.proc NMI
    pha
    txa
    pha
    tya
    pha

    inc FrameCount
    inc NmiDone

    lda NmiBusy
    beq @dma

    lda UploadPhase
    cmp #PHASE_PAT
    beq @pat
    cmp #PHASE_NT
    beq @nt
    cmp #PHASE_FLIP
    beq @flip
    jmp @dma

@pat:
    jsr SendPatBatch
    jmp @scroll
@nt:
    jsr SendNtBatch
    jmp @scroll
@flip:
    jsr DoFlip
    jmp @scroll

@dma:
    lda #$02
    sta OAMDMA
@scroll:
    lda #0
    sta PPUSCROLL
    sta PPUSCROLL
    lda SoftPPUCTRL
    sta PPUCTRL
    lda SoftPPUMASK
    sta PPUMASK

    pla
    tay
    pla
    tax
    pla
    rti
.endproc

.proc IRQ
    rti
.endproc

; ---------------------------------------------------------------------------
; SendPatBatch -- PAT_PER_NMI hidden-bitplane tiles, no OAM DMA.
; ---------------------------------------------------------------------------
.proc SendPatBatch
    bit PPUSTATUS
    lda TilesThisFrame
    bne @work
    jmp @to_nt
@work:
    lda UploadPlane
    jsr UsePlane

    lda UploadIndex
    cmp TilesThisFrame
    bcc @more
    jmp @to_nt
@more:
    jsr PackedToPpuAddr
    ; Ptr = PatBuf + UploadIndex*8
    lda UploadIndex
    sta Tmp0
    lda #0
    sta Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1
    lda Tmp0
    clc
    adc PatBufPtrLo
    sta PtrLo
    lda Tmp1
    adc PatBufPtrHi
    sta PtrHi

    lda #PAT_PER_NMI
    sta Tmp5
@tile:
    lda UploadIndex
    cmp TilesThisFrame
    bcs @to_nt
    lda PpuHi
    sta PPUADDR
    lda PpuLo
    sta PPUADDR
    jsr Send8
    lda PtrLo
    clc
    adc #8
    sta PtrLo
    bcc @s8
    inc PtrHi
@s8:
    lda UploadPlane
    bne @back
    lda PpuLo
    clc
    adc #16
    sta PpuLo
    lda PpuHi
    adc #0
    sta PpuHi
    jmp @nexti
@back:
    lda PpuLo
    sec
    sbc #16
    sta PpuLo
    lda PpuHi
    sbc #0
    sta PpuHi
@nexti:
    inc UploadIndex
    dec Tmp5
    bne @tile
    rts

@to_nt:
    lda #0
    sta UploadIndex
    sta UploadIndexHi
    lda #PHASE_NT
    sta UploadPhase
    rts
.endproc

; Packed index UploadIndex -> PPU address of that tile's hidden bitplane.
; Plane 0 grows up from tile 48; plane 1 grows down from tile 255.
.proc PackedToPpuAddr
    lda UploadPlane
    bne @hi
    lda UploadIndex
    clc
    adc #FIRST_3D_TILE
    jmp @mul
@hi:
    lda #255
    sec
    sbc UploadIndex
@mul:
    sta Tmp0
    lda #0
    sta Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1                ; *16
    lda UploadPlane
    asl a
    asl a
    asl a                   ; bitplane * 8
    clc
    adc Tmp0
    sta PpuLo
    lda Tmp1
    adc #0
    sta PpuHi
    rts
.endproc

.proc Send8
    ldy #0
    .repeat 8
        lda (PtrLo),y
        sta PPUDATA
        iny
    .endrepeat
    rts
.endproc

; ---------------------------------------------------------------------------
; SendNtBatch -- 96 sequential nametable bytes. DMA already done by NMI.
; ---------------------------------------------------------------------------
.proc SendNtBatch
    lda UploadPlane
    jsr UsePlane

    lda UploadPlane
    asl a
    asl a                   ; plane * $400 in the high byte
    clc
    adc #>NT_3D_PPU
    adc UploadIndexHi
    sta PpuHi
    lda #<NT_3D_PPU
    clc
    adc UploadIndex
    sta PpuLo
    bcc @ntnc
    inc PpuHi
@ntnc:
    lda PpuHi
    sta PPUADDR
    lda PpuLo
    sta PPUADDR

    lda NtBufPtrLo
    clc
    adc UploadIndex
    sta PtrLo
    lda NtBufPtrHi
    adc UploadIndexHi
    sta PtrHi

    ldy #0
@copy:
    lda (PtrLo),y
    sta PPUDATA
    iny
    cpy #NT_PER_NMI
    bne @copy

    lda UploadIndex
    clc
    adc #NT_PER_NMI
    sta UploadIndex
    lda UploadIndexHi
    adc #0
    sta UploadIndexHi

    lda UploadIndexHi
    cmp #>NT_3D_BYTES
    bcc @more
    lda UploadIndex
    cmp #<NT_3D_BYTES
    bcc @more
    lda #PHASE_FLIP
    sta UploadPhase
@more:
    rts
.endproc

; ---------------------------------------------------------------------------
; DoFlip -- palette swap = the double-buffer
; ---------------------------------------------------------------------------
.proc DoFlip
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    lda UploadPlane
    bne @p1
    ldx #0
@c0:
    lda PalShow0,x
    sta PPUDATA
    inx
    cpx #32
    bne @c0
    jmp @hud
@p1:
    ldx #0
@c1:
    lda PalShow1,x
    sta PPUDATA
    inx
    cpx #32
    bne @c1
@hud:
    jsr UpdateHud
    lda #CTRL_BASE
    ldx UploadPlane
    beq @nt0
    ora #CTRL_NT_X
@nt0:
    sta SoftPPUCTRL
    lda UploadPlane
    eor #1
    sta HiddenPlane
    lda #0
    sta NmiBusy
    sta UploadPhase
    rts
.endproc

; ---------------------------------------------------------------------------
; UpdateHud -- model name + flags on row 1 (32 bytes, cheap)
; ---------------------------------------------------------------------------
.proc UpdateHud
    lda HudDirty
    bne @go
    rts
@go:
    lda #$20
    jsr HudRow1
    lda #$24
    jsr HudRow1
    lda #0
    sta HudDirty
    rts
.endproc

.proc HudRow1
    sta PPUADDR
    lda #$20                ; row 1
    sta PPUADDR
    lda ModelId
    asl a
    asl a
    asl a
    tax
    ldy #8
@name:
    lda ModelNames,x
    sta PPUDATA
    inx
    dey
    bne @name

    lda #' '
    jsr PutGlyph
    lda Flags
    and #FLAG_HSR
    beq @hsroff
    lda #'H'
    jsr PutGlyph
    lda #'S'
    jsr PutGlyph
    lda #'R'
    jsr PutGlyph
    jmp @auto
@hsroff:
    lda #' '
    jsr PutGlyph
    jsr PutGlyph
    jsr PutGlyph
@auto:
    lda #' '
    jsr PutGlyph
    lda Flags
    and #FLAG_AUTO
    beq @off
    lda #'A'
    jsr PutGlyph
    lda #'U'
    jsr PutGlyph
    lda #'T'
    jsr PutGlyph
    lda #'O'
    jsr PutGlyph
    lda #0
    sta HudDirty
    rts
@off:
    ldx #4
@sp:
    lda #' '
    jsr PutGlyph
    dex
    bne @sp
    lda #0
    sta HudDirty
    rts
.endproc

.proc PutGlyph
    stx Tmp1
    sec
    sbc #32
    bcs @ok
    lda #0
    sta PPUDATA
    ldx Tmp1
    rts
@ok:
    tay
    lda GlyphLut,y
    sta PPUDATA
    ldx Tmp1
    rts
.endproc

; ---------------------------------------------------------------------------
; InitPPU -- rendering off. Clear CHR/nametables, upload font, HUD, palette.
; ---------------------------------------------------------------------------
.proc InitPPU
    bit PPUSTATUS
    lda #$3F
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #0
@pal:
    lda PalShow0,x
    sta PPUDATA
    inx
    cpx #32
    bne @pal

    ; Clear CHR-RAM (8 KB)
    lda #0
    sta PPUADDR
    sta PPUADDR
    ldx #$20
    ldy #0
@chr:
    sta PPUDATA
    iny
    bne @chr
    dex
    bne @chr

    ; Font: both bitplanes so HUD survives the palette flip
    lda #0
    sta PPUADDR
    sta PPUADDR
    lda #<FontTiles
    sta PtrLo
    lda #>FontTiles
    sta PtrHi
    ldx #NUM_GLYPHS
@glyph:
    jsr WriteGlyphBothPlanes
    dex
    bne @glyph

    ; Star sprite at $1000
    lda #$10
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #0
@st:
    lda StarTile,x
    sta PPUDATA
    inx
    cpx #8
    bne @st
    lda #0
    ldx #8
@st1:
    sta PPUDATA
    dex
    bne @st1

    ; Clear both nametables + attributes ($2000 and $2400)
    lda #$20
    sta PPUADDR
    lda #0
    sta PPUADDR
    ldx #8
    ldy #0
    lda #0
@nt:
    sta PPUDATA
    iny
    bne @nt
    dex
    bne @nt

    lda #$20
    jsr DrawStaticHud
    lda #$24
    jsr DrawStaticHud
    rts
.endproc

.proc WriteGlyphBothPlanes
    ldy #0
@p0:
    lda (PtrLo),y
    sta PPUDATA
    iny
    cpy #8
    bne @p0
    ldy #0
@p1:
    lda (PtrLo),y
    sta PPUDATA
    iny
    cpy #8
    bne @p1
    lda PtrLo
    clc
    adc #8
    sta PtrLo
    bcc @ok
    inc PtrHi
@ok:
    rts
.endproc

.proc DrawStaticHud
    sta Tmp2                ; nametable high ($20 or $24)
    sta PPUADDR
    lda #$00
    sta PPUADDR
    ldx #0
@r0:
    lda HudRow0,x
    jsr PutGlyph
    inx
    cpx #32
    bne @r0

    lda Tmp2
    clc
    adc #3                  ; $23A0 / $27A0 = row 29
    sta PPUADDR
    lda #$A0
    sta PPUADDR
    ldx #0
@r29:
    lda HudRow29,x
    jsr PutGlyph
    inx
    cpx #32
    bne @r29
    rts
.endproc

.segment "VECTORS"
    .word NMI
    .word Reset
    .word IRQ
