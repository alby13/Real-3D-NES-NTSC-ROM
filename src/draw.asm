; ============================================================================
; draw.asm -- tile allocator, Bresenham, hidden-surface edges
; ============================================================================
;
; Lines are poked into a monochrome pattern buffer in WRAM. Each 8x8 cell
; that a line touches gets a unique CHR tile (Elite's sparse-tile approach).
; The nametable for the 3D viewport is rebuilt every frame in RAM; NMI
; copies the hidden bitplane into the PPU and palette-flips when done.

.include "constants.inc"
.include "zeropage.inc"

.export ClearDrawBuf, UsePlane, DrawEdges, PlotPixel
.export PatBuf0, PatBuf1, NtBuf0, NtBuf1
.export CamX, CamY, CamZ, ScrXLo, ScrXHi, ScrYLo, ScrYHi, VertOk, FaceVis

.import BitMask

.segment "WRAM"
PatBuf0:    .res MAX_3D_TILES * 8
PatBuf1:    .res MAX_3D_TILES * 8
NtBuf0:     .res NT_3D_BYTES
NtBuf1:     .res NT_3D_BYTES

.segment "BSS"
CamX:       .res MAX_VERTS
CamY:       .res MAX_VERTS
CamZ:       .res MAX_VERTS
ScrXLo:     .res MAX_VERTS
ScrXHi:     .res MAX_VERTS
ScrYLo:     .res MAX_VERTS
ScrYHi:     .res MAX_VERTS
VertOk:     .res MAX_VERTS
FaceVis:    .res MAX_FACES

.segment "CODE"

; ---------------------------------------------------------------------------
; UsePlane -- A = 0 or 1, point Pat/Nt pointers at that RAM buffer
; ---------------------------------------------------------------------------
.proc UsePlane
    cmp #0
    bne @p1
    lda #<PatBuf0
    sta PatBufPtrLo
    lda #>PatBuf0
    sta PatBufPtrHi
    lda #<NtBuf0
    sta NtBufPtrLo
    lda #>NtBuf0
    sta NtBufPtrHi
    rts
@p1:
    lda #<PatBuf1
    sta PatBufPtrLo
    lda #>PatBuf1
    sta PatBufPtrHi
    lda #<NtBuf1
    sta NtBufPtrLo
    lda #>NtBuf1
    sta NtBufPtrHi
    rts
.endproc

; ---------------------------------------------------------------------------
; ClearDrawBuf -- zero the nametable buffer and reset the tile allocator
; ---------------------------------------------------------------------------
.proc ClearDrawBuf
    lda DrawPlane
    jsr UsePlane
    lda NtBufPtrLo
    sta PtrLo
    lda NtBufPtrHi
    sta PtrHi
    lda #0
    tay
    ldx #3                  ; 3 x 256 = 768
@page:
    sta (PtrLo),y
    iny
    bne @page
    inc PtrHi
    dex
    bne @page
    ldy #0
@rest:
    sta (PtrLo),y
    iny
    cpy #<(NT_3D_BYTES - 768)
    bne @rest
    lda #0
    sta NextTile
    rts
.endproc

; ---------------------------------------------------------------------------
; PlotPixel -- PlotX, PlotY already in 0..255 / VIEW_TOP..VIEW_BOTTOM
; ---------------------------------------------------------------------------
.proc PlotPixel
    lda PlotY
    sec
    sbc #VIEW_TOP
    lsr a
    lsr a
    lsr a                   ; row 0..26
    sta Tmp0
    lda #0
    sta Tmp1
    lda Tmp0
    asl a
    rol Tmp1
    asl a
    rol Tmp1
    asl a
    rol Tmp1
    asl a
    rol Tmp1
    asl a
    rol Tmp1                ; *32
    sta Tmp0
    lda PlotX
    lsr a
    lsr a
    lsr a
    ora Tmp0
    sta Tmp0

    lda Tmp0
    clc
    adc NtBufPtrLo
    sta PtrLo
    lda Tmp1
    adc NtBufPtrHi
    sta PtrHi

    ldy #0
    lda (PtrLo),y
    bne @have

    lda NextTile
    cmp #MAX_3D_TILES
    bcc @alloc
    rts
@alloc:
    sta AllocIdx
    lda DrawPlane
    bne @top
    lda AllocIdx
    clc
    adc #FIRST_3D_TILE
    jmp @put
@top:
    lda #255
    sec
    sbc AllocIdx
@put:
    sta (PtrLo),y
    inc NextTile
    jsr ClearPatTile
    jmp @mark

@have:
    ; A = CHR tile id. Packed index grows up from 48 on plane 0
    ; and down from 255 on plane 1, so the two frames share as
    ; few pattern slots as possible while one of them is on-screen.
    sta AllocIdx
    lda DrawPlane
    bne @fromtop
    lda AllocIdx
    sec
    sbc #FIRST_3D_TILE
    sta AllocIdx
    jmp @mark
@fromtop:
    lda #255
    sec
    sbc AllocIdx
    sta AllocIdx

@mark:
    lda AllocIdx
    sta Tmp0
    lda #0
    sta Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1
    asl Tmp0
    rol Tmp1                ; *8
    lda PlotY
    and #7
    clc
    adc Tmp0
    sta Tmp0
    bcc @nc
    inc Tmp1
@nc:
    lda Tmp0
    clc
    adc PatBufPtrLo
    sta PtrLo
    lda Tmp1
    adc PatBufPtrHi
    sta PtrHi

    lda PlotX
    and #7
    tax
    lda BitMask,x
    ldy #0
    ora (PtrLo),y
    sta (PtrLo),y
    rts
.endproc

; ---------------------------------------------------------------------------
; ClearPatTile -- zero 8 bytes at PatBuf + AllocIdx*8
; ---------------------------------------------------------------------------
.proc ClearPatTile
    lda AllocIdx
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
    sta Ptr2Lo
    lda Tmp1
    adc PatBufPtrHi
    sta Ptr2Hi
    lda #0
    tay
    .repeat 8
        sta (Ptr2Lo),y
        iny
    .endrepeat
    rts
.endproc

; ---------------------------------------------------------------------------
; DrawLine -- 16-bit Bresenham. Endpoints stay unclamped; pixels outside
; the viewport are skipped so we don't paint fake edges along the border.
; ---------------------------------------------------------------------------
.proc DrawLine
    lda X1
    sec
    sbc X0
    sta LineDX
    lda X1Hi
    sbc X0Hi
    sta LineDXHi
    bpl @xpos
    lda #0
    sec
    sbc LineDX
    sta LineDX
    lda #0
    sbc LineDXHi
    sta LineDXHi
    lda #$FF
    sta LineSX
    jmp @dy
@xpos:
    lda #1
    sta LineSX
@dy:
    lda Y1
    sec
    sbc Y0
    sta LineDY
    lda Y1Hi
    sbc Y0Hi
    sta LineDYHi
    bpl @ypos
    lda #0
    sec
    sbc LineDY
    sta LineDY
    lda #0
    sbc LineDYHi
    sta LineDYHi
    lda #$FF
    sta LineSY
    jmp @pick
@ypos:
    lda #1
    sta LineSY
@pick:
    lda LineDXHi
    cmp LineDYHi
    bne @cmp
    lda LineDX
    cmp LineDY
@cmp:
    bcc @ydrive

    lda LineDXHi
    lsr a
    sta LineErrHi
    lda LineDX
    ror a
    sta LineErr
@xloop:
    jsr PlotIfVisible
    lda X0
    cmp X1
    bne @xstep
    lda X0Hi
    cmp X1Hi
    beq @done
@xstep:
    jsr StepX
    lda LineErr
    sec
    sbc LineDY
    sta LineErr
    lda LineErrHi
    sbc LineDYHi
    sta LineErrHi
    bpl @xloop
    jsr StepY
    lda LineErr
    clc
    adc LineDX
    sta LineErr
    lda LineErrHi
    adc LineDXHi
    sta LineErrHi
    jmp @xloop

@ydrive:
    lda LineDYHi
    lsr a
    sta LineErrHi
    lda LineDY
    ror a
    sta LineErr
@yloop:
    jsr PlotIfVisible
    lda Y0
    cmp Y1
    bne @ystep
    lda Y0Hi
    cmp Y1Hi
    beq @done
@ystep:
    jsr StepY
    lda LineErr
    sec
    sbc LineDX
    sta LineErr
    lda LineErrHi
    sbc LineDXHi
    sta LineErrHi
    bpl @yloop
    jsr StepX
    lda LineErr
    clc
    adc LineDY
    sta LineErr
    lda LineErrHi
    adc LineDYHi
    sta LineErrHi
    jmp @yloop

@done:
    rts
.endproc

.proc PlotIfVisible
    lda X0Hi
    bne @no
    lda Y0Hi
    bne @no
    lda Y0
    cmp #VIEW_TOP
    bcc @no
    cmp #VIEW_BOTTOM+1
    bcs @no
    lda X0
    sta PlotX
    lda Y0
    sta PlotY
    jmp PlotPixel
@no:
    rts
.endproc

.proc StepX
    lda LineSX
    bmi @dec
    inc X0
    bne @ok
    inc X0Hi
@ok:
    rts
@dec:
    lda X0
    bne @dlo
    dec X0Hi
@dlo:
    dec X0
    rts
.endproc

.proc StepY
    lda LineSY
    bmi @dec
    inc Y0
    bne @ok
    inc Y0Hi
@ok:
    rts
@dec:
    lda Y0
    bne @dlo
    dec Y0Hi
@dlo:
    dec Y0
    rts
.endproc


; ---------------------------------------------------------------------------
; DrawEdges -- walk the model edge list, HSR, clip, rasterise
; ---------------------------------------------------------------------------
.proc DrawEdges
    lda #0
    sta EdgeIdx
@loop:
    lda EdgeIdx
    cmp EdgeCount
    bcc @go
    lda NextTile
    sta TilesThisFrame
    rts
@go:
    asl a
    asl a
    tay
    lda (EdgesPtrLo),y
    sta Tmp2                ; v0
    iny
    lda (EdgesPtrLo),y
    sta Tmp3                ; v1
    iny
    lda (EdgesPtrLo),y
    sta Tmp4                ; f0
    iny
    lda (EdgesPtrLo),y
    sta Tmp5                ; f1

    lda Flags
    and #FLAG_HSR
    beq @hsrok
    ldy Tmp4
    lda FaceVis,y
    bne @hsrok
    lda Tmp5
    cmp #$FF
    beq @next
    tay
    lda FaceVis,y
    beq @next
@hsrok:
    ldx Tmp2
    lda VertOk,x
    beq @next
    ldx Tmp3
    lda VertOk,x
    beq @next

    ldx Tmp2
    lda ScrXLo,x
    sta X0
    lda ScrXHi,x
    sta X0Hi
    lda ScrYLo,x
    sta Y0
    lda ScrYHi,x
    sta Y0Hi
    ldx Tmp3
    lda ScrXLo,x
    sta X1
    lda ScrXHi,x
    sta X1Hi
    lda ScrYLo,x
    sta Y1
    lda ScrYHi,x
    sta Y1Hi

    jsr TrivialReject
    bcs @next
    jsr DrawLine

@next:
    inc EdgeIdx
    jmp @loop
.endproc

; ---------------------------------------------------------------------------
; TrivialReject -- C=1 if the 16-bit segment misses the viewport
; ---------------------------------------------------------------------------
.proc TrivialReject
    lda X0Hi
    bpl @noleft
    lda X1Hi
    bmi @rej
@noleft:
    lda X0Hi
    beq @noright0
    bmi @noright0
    lda X1Hi
    beq @noright0
    bmi @noright0
    jmp @rej
@noright0:
    ; both above (y < VIEW_TOP): both signed y < 16
    ; skip sophisticated y; clamp will handle. Reject if both hi negative
    ; and both lo would still be off the bottom? Keep it simple:
    lda Y0Hi
    bpl @notop
    lda Y1Hi
    bmi @rej                ; both y < 0, definitely above
@notop:
    ; both below: hi > 0 (y >= 256) 
    lda Y0Hi
    beq @nobot
    bmi @nobot
    lda Y1Hi
    beq @nobot
    bmi @nobot
    jmp @rej
@nobot:
    clc
    rts
@rej:
    sec
    rts
.endproc
