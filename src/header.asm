; ============================================================================
; header.asm -- NES 2.0 header for mapper 1 (MMC1, SNROM)
; ============================================================================
;
; 128 KB PRG, 8 KB CHR-RAM, 8 KB WRAM, NTSC.
; Battery bit is set so emulators that only map $6000 on iNES battery
; still give us the pattern buffers. The RAM is volatile; nothing is saved.

.segment "HEADER"

    .byte "NES", $1A

    .byte 8             ; 4: PRG-ROM = 8 x 16 KB = 128 KB
    .byte 0             ; 5: CHR-ROM = 0 (CHR-RAM)

    ; 6: mapper low | 4-screen | trainer | battery | mirroring
    ;    $10 | battery | vertical-on-power-on (bit 0 set)
    .byte $13

    ; 7: mapper mid | NES 2.0 id (%10) | console type (0)
    .byte $08

    .byte $00           ; 8: submapper | mapper high
    .byte $00           ; 9: PRG/CHR-ROM size MSB
    .byte $07           ; 10: PRG-RAM = 64 << 7 = 8 KB
    .byte $07           ; 11: CHR-RAM = 64 << 7 = 8 KB

    .byte $00           ; 12: CPU/PPU timing -- 0 = NTSC
    .byte $00           ; 13: vs. system
    .byte $00           ; 14: misc ROMs
    .byte $00           ; 15: default expansion device
