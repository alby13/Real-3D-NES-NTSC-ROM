; ============================================================================
; math.asm -- signed multiply, rotation, projection
; ============================================================================
;
; Angles are 256 units per turn. Sine is a 127-scaled table; cosine is
; sine of (angle + 64). A vertex is rotated yaw (Y), then pitch (X), then
; roll (Z), translated by CamDist along Z, then perspective-divided with
; a reciprocal table: xs = CX + (x * FOCAL / z), ys = CY - (y * FOCAL / z).

.include "constants.inc"
.include "zeropage.inc"

.export MulS8, MulU8, Asr7, BuildTrig, TransformAll, ProjectAll, LoadModel, ScaleByRecip
.import SinTable, RecipTable, ModelTable
.import CamX, CamY, CamZ, ScrXLo, ScrXHi, ScrYLo, ScrYHi, VertOk
.import FaceVis

.segment "CODE"

; ---------------------------------------------------------------------------
; MulS8 -- signed 8 x 8 -> 16 in ProdLo/ProdHi
; In: MulA, MulB
; ---------------------------------------------------------------------------
.proc MulS8
    lda #0
    sta Sign
    lda MulA
    bpl @aok
    eor #$FF
    clc
    adc #1
    sta MulA
    inc Sign
@aok:
    lda MulB
    bpl @bok
    eor #$FF
    clc
    adc #1
    sta MulB
    inc Sign
@bok:
    lda #0
    sta ProdLo
    sta ProdHi
    sta Tmp1                ; MulB high while shifting
    lda MulB
    sta Tmp0
    ldx #8
@loop:
    lsr MulA
    bcc @noadd
    lda ProdLo
    clc
    adc Tmp0
    sta ProdLo
    lda ProdHi
    adc Tmp1
    sta ProdHi
@noadd:
    asl Tmp0
    rol Tmp1
    dex
    bne @loop

    lda Sign
    lsr a
    bcc @done
    lda #0
    sec
    sbc ProdLo
    sta ProdLo
    lda #0
    sbc ProdHi
    sta ProdHi
@done:
    rts
.endproc

; ---------------------------------------------------------------------------
; MulU8 -- unsigned 8 x 8 -> 16 in ProdLo/ProdHi
; In: MulA, MulB
; ---------------------------------------------------------------------------
.proc MulU8
    lda #0
    sta ProdLo
    sta ProdHi
    sta Tmp1
    lda MulB
    sta Tmp0
    ldx #8
@loop:
    lsr MulA
    bcc @noadd
    lda ProdLo
    clc
    adc Tmp0
    sta ProdLo
    lda ProdHi
    adc Tmp1
    sta ProdHi
@noadd:
    asl Tmp0
    rol Tmp1
    dex
    bne @loop
    rts
.endproc

; ---------------------------------------------------------------------------
; Asr7 -- signed Prod >> 7 into A (fits for |a|,|b| <= 127)
; ---------------------------------------------------------------------------
.proc Asr7
    lda ProdLo
    asl a                   ; bit 7 -> C
    lda ProdHi
    rol a                   ; (hi<<1) | old_lo.7
    rts
.endproc

; ---------------------------------------------------------------------------
; Asr7_16 -- signed Prod >> 7 into AccLo/AccHi (16-bit)
; ---------------------------------------------------------------------------
.proc Asr7_16
    lda ProdLo
    asl a
    lda ProdHi
    rol a
    sta AccLo
    lda ProdHi
    and #$80
    beq @pos
    lda #$FF
    sta AccHi
    rts
@pos:
    lda #0
    sta AccHi
    rts
.endproc

; ---------------------------------------------------------------------------
; BuildTrig -- cache sin/cos for the three angles
; ---------------------------------------------------------------------------
.proc BuildTrig
    ldx AngX
    lda SinTable,x
    sta SinX
    txa
    clc
    adc #64
    tax
    lda SinTable,x
    sta CosX

    ldx AngY
    lda SinTable,x
    sta SinY
    txa
    clc
    adc #64
    tax
    lda SinTable,x
    sta CosY

    ldx AngZ
    lda SinTable,x
    sta SinZ
    txa
    clc
    adc #64
    tax
    lda SinTable,x
    sta CosZ
    rts
.endproc

; ---------------------------------------------------------------------------
; RotXZ -- yaw: rotate RotX/RotZ by SinY/CosY
; x' = x*c - z*s, z' = x*s + z*c
; ---------------------------------------------------------------------------
.proc RotXZ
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
    sta Tmp6                ; x'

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
    sta RotZ
    lda Tmp6
    sta RotX
    rts
.endproc

; ---------------------------------------------------------------------------
; RotYZ -- pitch: rotate RotY/RotZ by SinX/CosX
; y' = y*c - z*s, z' = y*s + z*c
; ---------------------------------------------------------------------------
.proc RotYZ
    lda RotY
    sta MulA
    lda CosX
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi

    lda RotZ
    sta MulA
    lda SinX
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
    sta Tmp6                ; y'

    lda RotY
    sta MulA
    lda SinX
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi

    lda RotZ
    sta MulA
    lda CosX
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
    sta RotZ
    lda Tmp6
    sta RotY
    rts
.endproc

; ---------------------------------------------------------------------------
; RotXY -- roll: rotate RotX/RotY by SinZ/CosZ
; ---------------------------------------------------------------------------
.proc RotXY
    lda RotX
    sta MulA
    lda CosZ
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi

    lda RotY
    sta MulA
    lda SinZ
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
    sta Tmp6

    lda RotX
    sta MulA
    lda SinZ
    sta MulB
    jsr MulS8
    lda ProdLo
    sta AccLo
    lda ProdHi
    sta AccHi

    lda RotY
    sta MulA
    lda CosZ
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
    sta RotY
    lda Tmp6
    sta RotX
    rts
.endproc

; ---------------------------------------------------------------------------
; TransformAll -- object space -> camera space for every vertex, then
; rotate each face normal and mark FaceVis.
; ---------------------------------------------------------------------------
.proc TransformAll
    ldx #0
@vloop:
    cpx VertCount
    bne @vgo
    jmp @faces
@vgo:
    stx VertIdx
    txa
    sta Tmp0
    asl a
    clc
    adc Tmp0                ; *3
    tay
    lda (VertsPtrLo),y
    sta RotX
    iny
    lda (VertsPtrLo),y
    sta RotY
    iny
    lda (VertsPtrLo),y
    sta RotZ

    jsr RotXZ
    jsr RotYZ
    jsr RotXY

    ldx VertIdx
    lda RotX
    sta CamX,x
    lda RotY
    sta CamY,x

    ; z_eye = RotZ + CamDist, signed
    lda RotZ
    bpl @zpos
    eor #$FF
    clc
    adc #1
    sta Tmp0
    lda CamDist
    sec
    sbc Tmp0
    bcc @behind
    sta CamZ,x
    jmp @zok
@zpos:
    clc
    adc CamDist
    bcs @far
    sta CamZ,x
    jmp @zok
@far:
    lda #255
    sta CamZ,x
@zok:
    lda CamZ,x
    cmp #NEAR_Z
    bcc @behind
    lda #1
    sta VertOk,x
    jmp @vnext
@behind:
    lda #0
    sta VertOk,x
    lda #NEAR_Z
    sta CamZ,x
@vnext:
    ldx VertIdx
    inx
    jmp @vloop

@faces:
    ldx #0
@floop:
    cpx FaceCount
    bne @fgo
    rts
@fgo:
    stx FaceIdx
    txa
    sta Tmp0
    asl a
    clc
    adc Tmp0
    tay
    lda (NormsPtrLo),y
    sta RotX
    iny
    lda (NormsPtrLo),y
    sta RotY
    iny
    lda (NormsPtrLo),y
    sta RotZ

    jsr RotXZ
    jsr RotYZ
    jsr RotXY

    ; Visible if the rotated normal points toward the camera (n_z < 0).
    ldx FaceIdx
    lda RotZ
    bmi @vis
    lda #0
    sta FaceVis,x
    jmp @fnext
@vis:
    lda #1
    sta FaceVis,x
@fnext:
    ldx FaceIdx
    inx
    jmp @floop
.endproc

; ---------------------------------------------------------------------------
; ProjectAll -- camera space -> 16-bit screen pixels
; ---------------------------------------------------------------------------
.proc ProjectAll
    ldx #0
@loop:
    cpx VertCount
    beq @done
    stx VertIdx
    lda VertOk,x
    bne @proj
    lda #0
    sta ScrXLo,x
    sta ScrXHi,x
    sta ScrYLo,x
    sta ScrYHi,x
    jmp @next
@proj:
    ldy CamZ,x
    lda RecipTable,y
    sta RecVal

    lda CamX,x
    jsr ScaleByRecip
    lda AccLo
    clc
    adc #128                ; CX
    ldx VertIdx
    sta ScrXLo,x
    lda AccHi
    adc #0
    sta ScrXHi,x

    ldx VertIdx
    lda CamY,x
    jsr ScaleByRecip
    lda #120
    sec
    sbc AccLo
    ldx VertIdx
    sta ScrYLo,x
    lda #0
    sbc AccHi
    sta ScrYHi,x

@next:
    ldx VertIdx
    inx
    jmp @loop
@done:
    rts
.endproc

; ---------------------------------------------------------------------------
; ScaleByRecip -- signed A * unsigned RecVal >> 7 -> Acc (16-bit)
; Reciprocal values are 0..255 and must not go through signed multiply.
; ---------------------------------------------------------------------------
.proc ScaleByRecip
    sta Tmp7
    bpl @pos
    eor #$FF
    clc
    adc #1
@pos:
    sta MulA
    lda RecVal
    sta MulB
    jsr MulU8
    jsr Asr7_16
    lda Tmp7
    bpl @ok
    lda #0
    sec
    sbc AccLo
    sta AccLo
    lda #0
    sbc AccHi
    sta AccHi
@ok:
    rts
.endproc

; ---------------------------------------------------------------------------
; LoadModel -- A = model index
; ---------------------------------------------------------------------------
.proc LoadModel
    asl a
    tax
    lda ModelTable,x
    sta PtrLo
    lda ModelTable+1,x
    sta PtrHi
    ldy #0
    lda (PtrLo),y
    sta VertCount
    iny
    lda (PtrLo),y
    sta FaceCount
    iny
    lda (PtrLo),y
    sta EdgeCount
    iny
    lda (PtrLo),y
    sta VertsPtrLo
    iny
    lda (PtrLo),y
    sta VertsPtrHi
    iny
    lda (PtrLo),y
    sta FacesPtrLo
    iny
    lda (PtrLo),y
    sta FacesPtrHi
    iny
    lda (PtrLo),y
    sta NormsPtrLo
    iny
    lda (PtrLo),y
    sta NormsPtrHi
    iny
    lda (PtrLo),y
    sta EdgesPtrLo
    iny
    lda (PtrLo),y
    sta EdgesPtrHi
    rts
.endproc
