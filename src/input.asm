; ============================================================================
; input.asm -- controller 1, DPCM-safe double read
; ============================================================================

.include "constants.inc"
.include "zeropage.inc"

.export ReadInput

.segment "CODE"

.proc ReadInput
    lda Btn
    sta BtnPrev

@retry:
    lda #$01
    sta JOY1
    lda #$00
    sta JOY1

    ldx #8
@read1:
    lda JOY1
    lsr a
    rol Tmp0
    dex
    bne @read1

    lda #$01
    sta JOY1
    lda #$00
    sta JOY1

    ldx #8
@read2:
    lda JOY1
    lsr a
    rol Tmp1
    dex
    bne @read2

    lda Tmp0
    cmp Tmp1
    bne @retry

    sta Btn
    lda BtnPrev
    eor #$FF
    and Btn
    sta BtnNew
    rts
.endproc
