; ============================================================================
; zeropage.asm -- zero page allocation
; ============================================================================

.include "zeropage.inc"

.segment "ZEROPAGE"

FrameCount:     .res 1
NmiDone:        .res 1

Tmp0:           .res 1
Tmp1:           .res 1
Tmp2:           .res 1
Tmp3:           .res 1
Tmp4:           .res 1
Tmp5:           .res 1
Tmp6:           .res 1
Tmp7:           .res 1

PtrLo:          .res 1
PtrHi:          .res 1
Ptr2Lo:         .res 1
Ptr2Hi:         .res 1

Btn:            .res 1
BtnPrev:        .res 1
BtnNew:         .res 1

CtrlShadow:     .res 1
PrgShadow:      .res 1
SoftPPUCTRL:    .res 1
SoftPPUMASK:    .res 1

AngX:           .res 1
AngY:           .res 1
AngZ:           .res 1
SinX:           .res 1
CosX:           .res 1
SinY:           .res 1
CosY:           .res 1
SinZ:           .res 1
CosZ:           .res 1
CamDist:        .res 1
ModelId:        .res 1
Flags:          .res 1

VertCount:      .res 1
FaceCount:      .res 1
EdgeCount:      .res 1
VertsPtrLo:     .res 1
VertsPtrHi:     .res 1
FacesPtrLo:     .res 1
FacesPtrHi:     .res 1
NormsPtrLo:     .res 1
NormsPtrHi:     .res 1
EdgesPtrLo:     .res 1
EdgesPtrHi:     .res 1

VX:             .res 1
VY:             .res 1
VZ:             .res 1
MulA:           .res 1
MulB:           .res 1
ProdLo:         .res 1
ProdHi:         .res 1
Sign:           .res 1
AccLo:          .res 1
AccHi:          .res 1
RotX:           .res 1
RotY:           .res 1
RotZ:           .res 1

PlotX:          .res 1
PlotY:          .res 1
X0:             .res 1
Y0:             .res 1
X1:             .res 1
Y1:             .res 1
X0Hi:           .res 1
Y0Hi:           .res 1
X1Hi:           .res 1
Y1Hi:           .res 1
LineDX:         .res 1
LineDY:         .res 1
LineSX:         .res 1
LineSY:         .res 1
LineErr:        .res 1
LineErrHi:      .res 1
LineDXHi:       .res 1
LineDYHi:       .res 1

NextTile:       .res 1
DrawPlane:      .res 1
HiddenPlane:    .res 1
UploadPhase:    .res 1
UploadIndex:    .res 1
UploadIndexHi:  .res 1
UploadReady:    .res 1
UploadPlane:    .res 1
TilesThisFrame: .res 1
NmiBusy:        .res 1
HudDirty:       .res 1

NtBufPtrLo:     .res 1
NtBufPtrHi:     .res 1
PatBufPtrLo:    .res 1
PatBufPtrHi:    .res 1
PpuLo:          .res 1
PpuHi:          .res 1
AllocIdx:       .res 1
VertIdx:        .res 1
FaceIdx:        .res 1
EdgeIdx:        .res 1
RecVal:         .res 1
StarPtrLo:      .res 1
StarPtrHi:      .res 1
