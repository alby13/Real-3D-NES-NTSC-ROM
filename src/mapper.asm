; ============================================================================
; mapper.asm -- MMC1 banking
; ============================================================================

.include "constants.inc"
.include "zeropage.inc"

.export MapperInit, SetPRGBank

.segment "CODE"

.proc MapperInit
    lda #$80
    sta MMC1_CTRL

    lda #MMC1_CTRL_BASE
    sta CtrlShadow
    jsr WriteCtrlReg

    lda #0
    jsr WriteChr0

    lda #0
    sta PrgShadow
    jmp WritePrg
.endproc

.proc SetPRGBank
    and #MMC1_PRG_MASK
    sta PrgShadow
    jmp WritePrg
.endproc

.macro Serialise5 target
    .repeat 5
        sta target
        lsr a
    .endrepeat
    rts
.endmacro

.proc WriteCtrlReg
    lda CtrlShadow
    Serialise5 MMC1_CTRL
.endproc

.proc WriteChr0
    Serialise5 MMC1_CHR0
.endproc

.proc WritePrg
    lda PrgShadow
    Serialise5 MMC1_PRG
.endproc
