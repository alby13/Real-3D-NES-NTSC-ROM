; ============================================================================
; zeropage.inc -- names only. Storage is in zeropage.asm.
; ============================================================================

.ifndef ZEROPAGE_INC
ZEROPAGE_INC = 1

.globalzp FrameCount, NmiDone
.globalzp Tmp0, Tmp1, Tmp2, Tmp3, Tmp4, Tmp5, Tmp6, Tmp7
.globalzp PtrLo, PtrHi, Ptr2Lo, Ptr2Hi
.globalzp Btn, BtnPrev, BtnNew
.globalzp CtrlShadow, PrgShadow
.globalzp SoftPPUCTRL, SoftPPUMASK

.globalzp AngX, AngY, AngZ
.globalzp SinX, CosX, SinY, CosY, SinZ, CosZ
.globalzp CamDist, ModelId, Flags
.globalzp VertCount, FaceCount, EdgeCount
.globalzp VertsPtrLo, VertsPtrHi
.globalzp FacesPtrLo, FacesPtrHi
.globalzp NormsPtrLo, NormsPtrHi
.globalzp EdgesPtrLo, EdgesPtrHi

.globalzp VX, VY, VZ
.globalzp MulA, MulB, ProdLo, ProdHi, Sign
.globalzp AccLo, AccHi
.globalzp RotX, RotY, RotZ

.globalzp PlotX, PlotY
.globalzp X0, Y0, X1, Y1
.globalzp X0Hi, Y0Hi, X1Hi, Y1Hi
.globalzp LineDX, LineDY, LineSX, LineSY, LineErr, LineErrHi
.globalzp LineDXHi, LineDYHi

.globalzp NextTile, DrawPlane, HiddenPlane
.globalzp UploadPhase, UploadIndex, UploadIndexHi
.globalzp UploadReady, UploadPlane, TilesThisFrame
.globalzp NmiBusy, HudDirty
.globalzp NtBufPtrLo, NtBufPtrHi
.globalzp PatBufPtrLo, PatBufPtrHi
.globalzp PpuLo, PpuHi
.globalzp AllocIdx
.globalzp VertIdx, FaceIdx, EdgeIdx
.globalzp RecVal
.globalzp StarPtrLo, StarPtrHi

.endif
