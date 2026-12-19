package com.retroleicacam.android.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.camera.view.PreviewView
import com.retroleicacam.android.core.ApertureBlur
import com.retroleicacam.android.core.BodyMode
import com.retroleicacam.android.core.CameraBrandTheme
import com.retroleicacam.android.core.CameraPosition
import com.retroleicacam.android.core.CamcorderOverlayFormatter
import com.retroleicacam.android.core.CamcorderTimecode
import com.retroleicacam.android.core.CaptureMode
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.ExposureControlMode
import com.retroleicacam.android.core.ExposureDial
import com.retroleicacam.android.core.FakeExposureMeter
import com.retroleicacam.android.core.FlashMode
import com.retroleicacam.android.core.LeicaFocalLength
import com.retroleicacam.android.core.LeicaFrameMetadataFactory
import com.retroleicacam.android.core.LevelMath
import com.retroleicacam.android.core.LuminanceHistogram
import com.retroleicacam.android.core.OpticalZoomLevel
import com.retroleicacam.android.core.ProGuideScene
import com.retroleicacam.android.core.RetroSettings
import com.retroleicacam.android.core.ShutterTimer
import kotlinx.coroutines.delay
import java.util.Date
import kotlin.math.max
import kotlin.math.min


// MARK: - Top DSLR Info LCD Bar

@Composable
fun DslrTopLcdBar(
    vm: CameraViewModel,
    modifier: Modifier = Modifier,
    compact: Boolean = false
) {
    val p = LocalRetroPalette.current
    val settings = vm.settings
    val readout = FakeExposureMeter.readout(settings, liveExposure = null, physicalApertureSupported = false)
    val theme = p.theme

    Row(
        modifier
            .clip(RoundedCornerShape(8.dp))
            .brandSkin(p)
            .border(1.dp, if (p.isLightPlate) colorOf(0x5A5E5C) else p.deckBorder, RoundedCornerShape(8.dp))
            .padding(horizontal = 5.dp, vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        // 1) 브랜드 엠블럼 + 모델 배지 (LEICA M6 / CANON AE-1 / NIKON FM2 / HASSELBLAD 500C/M …)
        Column(
            Modifier.width(if (compact) 62.dp else 72.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            BrandEmblem(p, size = if (compact) 24.dp else 30.dp)
            Spacer(Modifier.height(if (compact) 1.dp else 2.dp))
            Text(
                theme.modelBadge,
                color = p.plateText,
                fontSize = if (compact) 6.5.sp else 8.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                textAlign = TextAlign.Center,
                maxLines = 2,
                lineHeight = if (compact) 7.5.sp else 9.sp
            )
            Text(
                theme.plateSubtitle,
                color = p.plateText.copy(alpha = 0.72f),
                fontSize = if (compact) 4.8.sp else 5.5.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = mono,
                letterSpacing = 0.4.sp,
                maxLines = 1
            )
        }

        // 2) 백라이트 LCD 화면 — 조리개 · 셔터 · ISO + EV 눈금바(-2..0..+2)
        Column(
            Modifier
                .weight(1f)
                .fillMaxHeight()
                .clip(RoundedCornerShape(4.dp))
                .background(Brush.verticalGradient(listOf(p.lcdTop, p.lcdBottom)))
                .border(1.2.dp, p.lcdBorder, RoundedCornerShape(4.dp))
                .padding(horizontal = 6.dp, vertical = if (compact) 2.dp else 3.dp),
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // Row 1: 큰 노출 정보 + 상태 아이콘
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text(
                    readout.apertureText,
                    color = p.lcdInk,
                    fontSize = if (compact) 11.sp else 13.5.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = mono,
                    maxLines = 1
                )
                Spacer(Modifier.width(5.dp))
                Text(
                    readout.shutterText,
                    color = p.lcdInk,
                    fontSize = if (compact) 11.sp else 13.5.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = mono,
                    maxLines = 1
                )
                Spacer(Modifier.width(5.dp))
                Text(
                    readout.isoText,
                    color = p.lcdAmber,
                    fontSize = if (compact) 9.sp else 11.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = mono,
                    maxLines = 1
                )
                Spacer(Modifier.weight(1f))
                Text(
                    (if (settings.timer == ShutterTimer.OFF) "⏱" else "⏱${settings.timer.lcdText}") +
                        (if (settings.flashMode == FlashMode.AUTO) " ⚡A" else if (settings.flashMode == FlashMode.ON) " ⚡" else " ⚡✕") +
                        (if (settings.isTorchActive) " 🔦" else "") +
                        (if (settings.overlayStampEnabled) " ▣" else " ▢"),
                    color = p.lcdDim,
                    fontSize = if (compact) 6.5.sp else 7.5.sp,
                    fontWeight = FontWeight.Bold,
                    fontFamily = mono,
                    maxLines = 1
                )
            }

            // Row 2: EV 눈금바 + 필름/초점 + 모델 태그
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                EvScaleBar(
                    ev = settings.exposureEV,
                    p = p,
                    modifier = Modifier.weight(1f).height(if (compact) 15.dp else 19.dp),
                    labelSize = if (compact) 5.5.sp else 6.5.sp
                )
                Spacer(Modifier.width(5.dp))
                Text(
                    readout.filterText + if (settings.bodyMode == BodyMode.LEICA) " · ${readout.focalText}" else "",
                    color = p.lcdAmber,
                    fontSize = if (compact) 6.5.sp else 7.5.sp,
                    fontWeight = FontWeight.Bold,
                    fontFamily = mono,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.widthIn(max = 78.dp)
                )
                Spacer(Modifier.width(4.dp))
                Box(
                    Modifier
                        .clip(RoundedCornerShape(2.5.dp))
                        .border(1.dp, p.lcdAmber, RoundedCornerShape(2.5.dp))
                        .padding(horizontal = 3.dp, vertical = 0.5.dp)
                ) {
                    Text(
                        theme.shortModel,
                        color = p.lcdAmber,
                        fontSize = if (compact) 6.5.sp else 7.5.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = mono,
                        maxLines = 1
                    )
                }
            }

            // Row 3: 수동 M · 비율 · 해상도 · EV 수치 · (라이카 초점거리 / CCD 날짜) · 배터리
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                if (settings.exposureMode == ExposureControlMode.MANUAL) {
                    Text(
                        "M",
                        color = p.bodyBlack,
                        fontSize = if (compact) 6.5.sp else 7.5.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = mono,
                        modifier = Modifier
                            .clip(RoundedCornerShape(2.dp))
                            .background(p.lcdAmber)
                            .padding(horizontal = 3.dp, vertical = 0.5.dp)
                    )
                    Spacer(Modifier.width(4.dp))
                }
                Text(
                    "▭ ${readout.ratioText} · ${settings.photoResolution.shortTitle} · ${readout.evText}",
                    color = p.lcdDim,
                    fontSize = if (compact) 6.5.sp else 7.5.sp,
                    fontWeight = FontWeight.Bold,
                    fontFamily = mono,
                    maxLines = 1
                )
                if (settings.bodyMode == BodyMode.LEICA) {
                    Spacer(Modifier.width(5.dp))
                    LeicaFocalLength.entries.forEach { focal ->
                        val selected = settings.focalLength == focal
                        Text(
                            "${focal.mm}",
                            color = if (selected) p.bodyBlack else p.lcdDim,
                            fontSize = if (compact) 6.sp else 6.5.sp,
                            fontWeight = if (selected) FontWeight.Black else FontWeight.Medium,
                            fontFamily = mono,
                            modifier = Modifier
                                .padding(horizontal = 0.5.dp)
                                .clip(RoundedCornerShape(2.dp))
                                .background(if (selected) p.lcdAmber else Color.Transparent)
                                .clickable { vm.updateSettings { it.copy(focalLength = focal) } }
                                .padding(horizontal = 2.5.dp, vertical = 0.5.dp)
                        )
                    }
                } else if (settings.bodyMode == BodyMode.CCD) {
                    Spacer(Modifier.width(5.dp))
                    Text(
                        if (settings.ccdDateStampEnabled) "DATE" else "DATE OFF",
                        color = if (settings.ccdDateStampEnabled) p.lcdAmber else p.lcdDim,
                        fontSize = if (compact) 6.sp else 6.5.sp,
                        fontWeight = FontWeight.Bold,
                        fontFamily = mono
                    )
                } else if (theme.usesEmeraldFilmWindow) {
                    Spacer(Modifier.width(5.dp))
                    Box(Modifier.size(width = 12.dp, height = 6.dp).clip(RoundedCornerShape(1.5.dp)).background(p.amber))
                }
                Spacer(Modifier.weight(1f))
                // 배터리 게이지
                Text(
                    "▮▮▮",
                    color = p.lcdInk.copy(alpha = 0.85f),
                    fontSize = if (compact) 6.sp else 7.sp,
                    fontWeight = FontWeight.Black,
                    fontFamily = mono,
                    letterSpacing = (-1).sp,
                    maxLines = 1
                )
            }
        }

        // 3) 우측 연직 스트립: 플래시 · 비율 · 모델/녹화 상태
        Column(
            Modifier.width(if (compact) 30.dp else 35.dp),
            verticalArrangement = Arrangement.spacedBy(3.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text(
                if (settings.flashMode == FlashMode.AUTO) "⚡A" else if (settings.flashMode == FlashMode.ON) "⚡" else "⚡✕",
                color = if (settings.flashMode == FlashMode.OFF) p.plateText.copy(alpha = 0.55f) else p.plateText,
                fontSize = if (compact) 8.sp else 9.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                maxLines = 1
            )
            Text(
                "▭ ${readout.ratioText}",
                color = p.plateText.copy(alpha = 0.88f),
                fontSize = if (compact) 6.5.sp else 7.5.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = mono,
                maxLines = 1
            )
            Text(
                if (vm.isRecording) "● REC" else p.theme.shortModel,
                color = if (vm.isRecording) colorOf(0xFF3B30) else p.plateText.copy(alpha = 0.85f),
                fontSize = if (compact) 5.5.sp else 6.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                maxLines = 1
            )
        }
    }
}

@Composable
private fun rememberNow(): Date {
    val now by produceState(initialValue = Date()) {
        while (true) {
            value = Date()
            delay(1000)
        }
    }
    return now
}

// MARK: - Viewfinder

@Composable
fun ViewfinderContainer(
    vm: CameraViewModel,
    previewView: PreviewView,
    isLandscape: Boolean,
    modifier: Modifier = Modifier
) {
    val p = LocalRetroPalette.current
    val settings = vm.settings
    val ratio = settings.aspectRatio.displayAspect(isLandscape)
    val now = rememberNow()

    BoxWithConstraints(
        modifier
            .fillMaxWidth()
            .background(colorOf(0x070708))
            .clip(RoundedCornerShape(6.dp))
            .border(1.5.dp, Brush.verticalGradient(listOf(p.plateTop, p.plateBottom)), RoundedCornerShape(6.dp))
    ) {
        val cw = maxWidth
        val ch = maxHeight
        val fittedW: Dp
        val fittedH: Dp
        if (cw / ch > ratio.toFloat()) {
            fittedH = ch
            fittedW = ch * ratio.toFloat()
        } else {
            fittedW = cw
            fittedH = cw / ratio.toFloat()
        }

        Box(
            Modifier
                .size(fittedW, fittedH)
                .align(Alignment.Center)
                .clip(RoundedCornerShape(3.dp))
                .border(1.5.dp, if (p.isLightPlate) colorOf(0x1B1C1E) else colorOf(0x2B2C30), RoundedCornerShape(3.dp))
                .pointerInput(Unit) {
                    detectTapGestures { offset ->
                        vm.tapToFocus(offset.x / size.width, offset.y / size.height)
                    }
                }
        ) {
            // CameraX PreviewView (필터 프레임이 오기 전 기본 영상)
            AndroidView(
                factory = { previewView },
                modifier = Modifier.fillMaxSize()
            )
            // 실시간 필터 프리뷰
            vm.previewFrame?.let { frame ->
                Image(
                    bitmap = frame.asImageBitmap(),
                    contentDescription = "preview",
                    contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
            }
            if (vm.previewFrame == null) {
                Column(
                    Modifier.align(Alignment.Center),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("◎", color = p.amber.copy(alpha = 0.7f), fontSize = 24.sp)
                    Spacer(Modifier.height(4.dp))
                    Text(
                        if (vm.permissionDenied) "카메라 권한이 필요합니다"
                        else if (vm.cameraUnavailable) "카메라를 찾을 수 없습니다" else "VIEWFINDER READY…",
                        color = p.textDim, fontSize = 10.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, letterSpacing = 1.5.sp
                    )
                }
            }

            // 구도/가이드 오버레이
            if (settings.leicaGridEnabled) RuleOfThirdsOverlay()
            if (vm.isGuideEnabled) ProGuideCompositionOverlay(vm.guideScene)
            if (settings.bodyMode == BodyMode.LEICA && settings.leicaFrameLinesEnabled) FrameLineOverlay(settings.focalLength)
            if (p.theme.usesWaistLevelSquareFinder) WaistLevelFinderOverlay()
            // 브랜드별 뷰파인더 프레임 가이드 (라이카 측거창 · 캐논 AE-1 조리개 LED 스케일 · 니콘 스플릿 · 후지/코닥/콘탁스 코너 · 폴라로이드 1:1)
            if (p.theme.finderGuide != com.retroleicacam.android.core.FinderGuide.HASSELBLAD_WAIST_LEVEL) {
                BrandFinderOverlay(p, settings)
            }

            // 중앙 AF 측거점
            Canvas(Modifier.fillMaxSize()) {
                val cx = size.width / 2f
                val cy = size.height / 2f
                val box = 34.dp.toPx()
                val arm = 9.dp.toPx()
                val minX = cx - box / 2; val maxX = cx + box / 2
                val minY = cy - box / 2; val maxY = cy + box / 2
                val path = Path().apply {
                    moveTo(minX, minY + arm); lineTo(minX, minY); lineTo(minX + arm, minY)
                    moveTo(maxX - arm, minY); lineTo(maxX, minY); lineTo(maxX, minY + arm)
                    moveTo(maxX, maxY - arm); lineTo(maxX, maxY); lineTo(maxX - arm, maxY)
                    moveTo(minX + arm, maxY); lineTo(minX, maxY); lineTo(minX, maxY - arm)
                    moveTo(cx - 4.dp.toPx(), cy); lineTo(cx + 4.dp.toPx(), cy)
                    moveTo(cx, cy - 4.dp.toPx()); lineTo(cx, cy + 4.dp.toPx())
                }
                drawPath(path, Color.White.copy(alpha = 0.9f), style = Stroke(width = 1.2.dp.toPx(), cap = StrokeCap.Square))
            }

            // 탭 포커스 박스
            vm.focusPoint?.let { focus ->
                Canvas(Modifier.fillMaxSize()) {
                    val half = 28.dp.toPx()
                    val fx = focus.first.coerceIn(0f, 1f) * size.width
                    val fy = focus.second.coerceIn(0f, 1f) * size.height
                    val left = fx.coerceIn(min(half, size.width / 2f), max(size.width - half, size.width / 2f))
                    val top = fy.coerceIn(min(half, size.height / 2f), max(size.height - half, size.height / 2f))
                    drawRect(p.amber, Offset(left - half, top - half), Size(half * 2, half * 2), style = Stroke(1.6.dp.toPx()))
                }
            }

            // 전자 수평계
            if (settings.leicaHorizonEnabled) {
                val footerPad = when {
                    settings.bodyMode == BodyMode.LEICA && settings.leicaWatermarkEnabled -> max(28f, fittedW.value * 0.115f) + 8f
                    settings.bodyMode == BodyMode.POLAROID && settings.polaroidFrameEnabled -> max(30f, fittedW.value * 0.16f) + 8f
                    else -> fittedH.value * 0.115f
                }
                Box(Modifier.align(Alignment.BottomCenter).padding(bottom = footerPad.dp)) {
                    ElectronicLevelBar(tiltDegrees = 0.0)
                }
            }

            // 상단 모드 칩 / 가이드 칩
            if (!vm.isGuideEnabled) {
                Row(Modifier.align(Alignment.TopStart).padding(8.dp)) {
                    Row(
                        Modifier
                            .clip(RoundedCornerShape(3.dp))
                            .background(Color.Black.copy(alpha = 0.45f))
                            .padding(horizontal = 6.dp, vertical = 3.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(Modifier.size(5.dp).clip(CircleShape).background(if (settings.bodyMode == BodyMode.LEICA) p.leicaRed else p.amber))
                        Spacer(Modifier.width(4.dp))
                        Text(
                            "${p.theme.modelBadge} · ${settings.activePresetTitle}" +
                                if (settings.bodyMode == BodyMode.LEICA) " ${settings.zoomLevel.focalLabel}" else "",
                            color = p.lcdBright.copy(alpha = 0.92f), fontSize = 8.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1
                        )
                    }
                }
            } else {
                Column(Modifier.align(Alignment.TopCenter).fillMaxWidth().padding(6.dp)) {
                    ProGuideSceneChips(vm)
                    Spacer(Modifier.height(4.dp))
                    ProGuideCoachBanner(vm, isLandscape)
                }
            }

            // 하단 프레임/스탬프 실시간 미리보기
            if (settings.bodyMode == BodyMode.LEICA && settings.leicaWatermarkEnabled) {
                LeicaFooterPreview(settings, fittedW, now)
            }
            if (settings.bodyMode == BodyMode.CCD && settings.ccdDateStampEnabled) {
                CcdDateStampPreview(settings, fittedW, fittedH, now)
            }
            if (settings.bodyMode == BodyMode.POLAROID && settings.polaroidFrameEnabled) {
                PolaroidFooterPreview(settings, fittedW, now)
            }

            // 실시간 히스토그램
            if (settings.histogramEnabled) {
                Box(Modifier.align(Alignment.TopEnd).padding(top = if (vm.isGuideEnabled) 76.dp else 8.dp, end = 8.dp)) {
                    HistogramMini(vm.histogram)
                }
            }

            // 카운트다운
            vm.countdownRemaining?.let { remaining ->
                Box(
                    Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.24f)),
                    contentAlignment = Alignment.Center
                ) {
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("$remaining", color = p.amber, fontSize = 62.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                        Text("TAP SHUTTER TO CANCEL", color = p.lcdBright.copy(alpha = 0.85f), fontSize = 8.sp, fontWeight = FontWeight.Bold, fontFamily = mono, letterSpacing = 1.sp)
                    }
                }
            }

            // 처리 중 표시
            if (vm.isProcessing || vm.isProcessingVideo) {
                Text(
                    if (vm.isProcessingVideo) "PROCESSING VIDEO…" else "PROCESSING…",
                    color = p.lcdBright, fontSize = 9.sp, fontWeight = FontWeight.Bold, fontFamily = mono, letterSpacing = 1.sp,
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .padding(bottom = 76.dp)
                        .clip(RoundedCornerShape(4.dp))
                        .background(Color.Black.copy(alpha = 0.6f))
                        .padding(horizontal = 10.dp, vertical = 5.dp)
                )
            }

            // PHOTO ↔ VIDEO 토글 + REC 타이머
            Column(Modifier.align(Alignment.TopCenter).padding(top = 6.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Row(
                    Modifier
                        .clip(RoundedCornerShape(12.dp))
                        .background(Color.Black.copy(alpha = 0.55f))
                        .border(0.7.dp, p.amber.copy(alpha = 0.35f), RoundedCornerShape(12.dp))
                        .padding(2.dp),
                    horizontalArrangement = Arrangement.spacedBy(2.dp)
                ) {
                    CaptureMode.entries.forEach { item ->
                        val selected = settings.captureMode == item
                        val bg = if (selected) (if (item == CaptureMode.VIDEO) colorOf(0xFF3B30) else p.amber) else Color.Black.copy(alpha = 0.5f)
                        val fg = if (selected) (if (item == CaptureMode.VIDEO) Color.White else p.bodyBlack) else p.lcdBright.copy(alpha = 0.9f)
                        Text(
                            (if (item == CaptureMode.PHOTO) "▣ " else "● ") + item.displayTitle,
                            color = fg, fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono, letterSpacing = 0.4.sp,
                            modifier = Modifier
                                .clip(RoundedCornerShape(10.dp))
                                .background(bg)
                                .clickable(enabled = !vm.isRecording) {
                                    vm.updateSettings { it.copy(captureMode = item) }
                                }
                                .padding(horizontal = 8.dp, vertical = 4.dp)
                        )
                    }
                }
                if (vm.isRecording) {
                    Spacer(Modifier.height(4.dp))
                    Row(
                        Modifier
                            .clip(RoundedCornerShape(4.dp))
                            .background(Color.Black.copy(alpha = 0.65f))
                            .padding(horizontal = 9.dp, vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(Modifier.size(7.dp).clip(CircleShape).background(colorOf(0xFF3B30)))
                        Spacer(Modifier.width(5.dp))
                        Text(CamcorderTimecode.recLabel(vm.recordingElapsed), color = colorOf(0xFFD9D2D2), fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                    }
                }
            }

            // 90s 캠코더 오버레이 미리보기
            if (settings.captureMode == CaptureMode.VIDEO && settings.camcorderOverlayEnabled) {
                val lines = CamcorderOverlayFormatter.overlayLines(now)
                Column(
                    Modifier.align(Alignment.BottomStart).padding(start = 8.dp, bottom = zoomBarBottomPaddingDp(fittedW, fittedH, settings) + 36.dp)
                ) {
                    lines.forEach { line ->
                        Text(line, color = colorOf(0xFFC66B), fontSize = 9.sp, fontWeight = FontWeight.Black, fontFamily = mono, letterSpacing = 0.5.sp)
                    }
                }
            }

            // 멀티 렌즈 광학 줌 선택 바
            Box(Modifier.align(Alignment.BottomCenter).padding(bottom = zoomBarBottomPaddingDp(fittedW, fittedH, settings))) {
                ZoomSelector(vm)
            }
        }
    }
}

private fun zoomBarBottomPaddingDp(fittedW: Dp, fittedH: Dp, settings: RetroSettings): Dp {
    return when {
        settings.bodyMode == BodyMode.LEICA && settings.leicaWatermarkEnabled -> (max(28f, fittedW.value * 0.115f) + 6f).dp
        settings.bodyMode == BodyMode.POLAROID && settings.polaroidFrameEnabled -> (max(34f, fittedW.value * 0.16f) + 6f).dp
        else -> max(34f, fittedH.value * 0.10f).dp
    }
}

// MARK: - Overlays

@Composable
private fun RuleOfThirdsOverlay() {
    Canvas(Modifier.fillMaxSize()) {
        val stroke = Color.White.copy(alpha = 0.32f)
        for (i in 1..2) {
            val x = size.width * i / 3f
            drawLine(stroke, Offset(x, 0f), Offset(x, size.height), strokeWidth = 0.7.dp.toPx())
            val y = size.height * i / 3f
            drawLine(stroke, Offset(0f, y), Offset(size.width, y), strokeWidth = 0.7.dp.toPx())
        }
    }
}

@Composable
private fun FrameLineOverlay(focal: LeicaFocalLength) {
    Canvas(Modifier.fillMaxSize()) {
        val minSide = min(size.width, size.height)
        val inset = focal.frameLineInsetFraction.toFloat() * minSide
        val w = max(10f, size.width - inset * 2)
        val h = max(10f, size.height - inset * 2)
        drawRect(Color.White.copy(alpha = 0.36f), topLeft = Offset(inset, inset), size = Size(w, h), style = Stroke(0.8.dp.toPx()))
        val arm = min(w, h) * 0.11f
        val corner = Color.White.copy(alpha = 0.94f)
        val sw = 1.6.dp.toPx()
        val x0 = inset; val y0 = inset; val x1 = inset + w; val y1 = inset + h
        val path = Path().apply {
            moveTo(x0, y0 + arm); lineTo(x0, y0); lineTo(x0 + arm, y0)
            moveTo(x1 - arm, y0); lineTo(x1, y0); lineTo(x1, y0 + arm)
            moveTo(x1, y1 - arm); lineTo(x1, y1); lineTo(x1 - arm, y1)
            moveTo(x0 + arm, y1); lineTo(x0, y1); lineTo(x0, y1 - arm)
        }
        drawPath(path, corner, style = Stroke(sw, cap = StrokeCap.Square, join = StrokeJoin.Miter))
    }
}

@Composable
private fun WaistLevelFinderOverlay() {
    val p = LocalRetroPalette.current
    Box(Modifier.fillMaxSize()) {
        Canvas(Modifier.fillMaxSize()) {
            val side = min(size.width, size.height) * 0.80f
            val left = (size.width - side) / 2f
            val top = (size.height - side) / 2f
            val dash = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 4.dp.toPx()))
            drawRect(Color.White.copy(alpha = 0.55f), Offset(left, top), Size(side, side), style = Stroke(1.1.dp.toPx(), pathEffect = dash))
            val third = side / 3f
            for (i in 1..2) {
                drawLine(Color.White.copy(alpha = 0.55f), Offset(left + third * i, top), Offset(left + third * i, top + side), 1.1.dp.toPx(), pathEffect = dash)
                drawLine(Color.White.copy(alpha = 0.55f), Offset(left, top + third * i), Offset(left + side, top + third * i), 1.1.dp.toPx(), pathEffect = dash)
            }
            drawLine(Color.White.copy(alpha = 0.55f), Offset(left + side / 2, top + side / 2 - 14.dp.toPx()), Offset(left + side / 2, top + side / 2 + 14.dp.toPx()), 1.1.dp.toPx())
            drawLine(Color.White.copy(alpha = 0.55f), Offset(left + side / 2 - 14.dp.toPx(), top + side / 2), Offset(left + side / 2 + 14.dp.toPx(), top + side / 2), 1.1.dp.toPx())
        }
        Column(
            Modifier
                .align(Alignment.TopCenter)
                .padding(top = 14.dp)
                .clip(RoundedCornerShape(4.dp))
                .background(Color.Black.copy(alpha = 0.62f))
                .border(0.8.dp, p.amber.copy(alpha = 0.65f), RoundedCornerShape(4.dp))
                .padding(horizontal = 8.dp, vertical = 3.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text("HASSELBLAD 500C/M", color = p.amber, fontSize = 9.sp, fontWeight = FontWeight.Black, fontFamily = mono, letterSpacing = 0.5.sp)
            Text("6×6 · WAIST-LEVEL FINDER", color = p.amber, fontSize = 7.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
        }
    }
}

@Composable
private fun ElectronicLevelBar(tiltDegrees: Double) {
    val p = LocalRetroPalette.current
    val level = LevelMath.isLevel(tiltDegrees)
    val color = if (level) colorOf(0x8FE38F) else p.amber
    val fraction = LevelMath.normalizedIndicator(tiltDegrees).toFloat()
    Canvas(
        Modifier
            .width(144.dp)
            .height(16.dp)
            .clip(RoundedCornerShape(4.dp))
            .background(Color.Black.copy(alpha = 0.42f))
    ) {
        val w = size.width
        val cy = size.height / 2f
        drawRoundRect(Color.Black.copy(alpha = 0.4f), Offset(0f, cy - 2.dp.toPx()), Size(w, 4.dp.toPx()))
        for (i in 0..4) {
            val x = w / 2f + (i - 2) * w * 0.085f
            val h = if (i == 2) 12.dp.toPx() else 7.dp.toPx()
            drawLine(Color.White.copy(alpha = if (i == 2) 0.9f else 0.4f), Offset(x, cy - h / 2), Offset(x, cy + h / 2), 1.dp.toPx())
        }
        val ix = w / 2f + fraction * w * 0.5f
        drawRoundRect(color, Offset(ix - 11.dp.toPx(), cy - 1.75.dp.toPx()), Size(22.dp.toPx(), 3.5.dp.toPx()))
    }
}

@Composable
private fun BoxScope.LeicaFooterPreview(settings: RetroSettings, width: Dp, now: Date) {
    val p = LocalRetroPalette.current
    val calendar = DateStampFormatter.defaultCalendar()
    val stampLine = settings.stampLine(now, calendar)
    val meta = LeicaFrameMetadataFactory.make(
        settings.zoomLevel, settings.resolvedApertureLabel(false), settings.leicaPreset, now, calendar, stampLine
    )
    val baseFooter = max(28f, width.value * 0.115f)
    val footerHeight = baseFooter + if (stampLine.isNotEmpty()) max(14f, baseFooter * 0.24f) else 0f
    Column(
        Modifier.align(Alignment.BottomCenter)
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .height(footerHeight.dp)
                .background(colorOf(0xF4F1EA))
                .padding(horizontal = (width.value * 0.042f).dp, vertical = 3.dp),
            verticalArrangement = Arrangement.Center
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size((width.value * 0.023f).coerceAtLeast(4f).dp).clip(CircleShape).background(colorOf(0xD92B2B)))
                Spacer(Modifier.width((width.value * 0.012f).dp))
                Column(Modifier.weight(1f)) {
                    Text(meta.signature, color = colorOf(0x17181A), fontSize = max(6f, width.value * 0.026f).sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(meta.secondaryLine, color = colorOf(0x55575C), fontSize = max(4.5f, width.value * 0.0155f).sp, fontWeight = FontWeight.Medium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
                Column(horizontalAlignment = Alignment.End) {
                    Text(meta.dateText, color = colorOf(0x17181A), fontSize = max(5.5f, width.value * 0.022f).sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1)
                    Text(meta.rightBottomText, color = colorOf(0x55575C), fontSize = max(4.5f, width.value * 0.0145f).sp, fontWeight = FontWeight.Medium, fontFamily = mono, maxLines = 1)
                }
            }
            if (stampLine.isNotEmpty()) {
                Text(
                    stampLine,
                    color = colorOf(0x55575C),
                    fontSize = max(5f, width.value * 0.016f).sp,
                    fontWeight = FontWeight.SemiBold,
                    fontFamily = mono,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
    }
}

@Composable
private fun BoxScope.CcdDateStampPreview(settings: RetroSettings, width: Dp, height: Dp, now: Date) {
    val calendar = DateStampFormatter.defaultCalendar()
    val stamp = settings.ccdDateStampText(now, calendar)
    val extra = settings.stampLine(now, calendar)
    Column(Modifier.align(Alignment.BottomEnd).padding(end = (width.value * 0.035f).dp, bottom = (height.value * 0.035f).dp), horizontalAlignment = Alignment.End) {
        if (extra.isNotEmpty()) {
            Text(extra, color = colorOf(0xFFC66B), fontSize = max(8f, width.value * 0.026f).sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1)
        }
        Text(
            stamp,
            color = colorOf(0xFF8A1E),
            fontSize = max(10f, width.value * 0.052f).sp,
            fontWeight = FontWeight.Black,
            fontFamily = mono
        )
    }
}

@Composable
private fun BoxScope.PolaroidFooterPreview(settings: RetroSettings, width: Dp, now: Date) {
    val calendar = DateStampFormatter.defaultCalendar()
    val stampLine = settings.stampLine(now, calendar)
    val base = max(28f, width.value * 0.16f)
    val height = base + if (stampLine.isNotEmpty()) max(12f, base * 0.28f) else 0f
    Column(
        Modifier
            .align(Alignment.BottomCenter)
            .fillMaxWidth()
            .height(height.dp)
            .background(colorOf(0xF7F4EA))
            .padding(horizontal = max(8f, width.value * 0.05f).dp, vertical = 4.dp),
        verticalArrangement = Arrangement.Center
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text("POLAROID SX-70", color = colorOf(0x2B2620), fontSize = max(6f, width.value * 0.025f).sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.weight(1f))
            Text(DateStampFormatter.leicaDateText(now, calendar), color = colorOf(0x6E665C), fontSize = max(5f, width.value * 0.019f).sp, fontFamily = mono)
        }
        if (stampLine.isNotEmpty()) {
            Text(stampLine, color = colorOf(0x6E665C), fontSize = max(5f, width.value * 0.017f).sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
    }
}

@Composable
private fun HistogramMini(histogram: LuminanceHistogram?) {
    val p = LocalRetroPalette.current
    val heights = histogram?.displayHeights ?: List(LuminanceHistogram.BIN_COUNT) { 0.0 }
    Canvas(
        Modifier
            .size(92.dp, 32.dp)
            .clip(RoundedCornerShape(4.dp))
            .background(Color.Black.copy(alpha = 0.5f))
            .border(0.7.dp, p.amber.copy(alpha = 0.35f), RoundedCornerShape(4.dp))
            .padding(horizontal = 1.dp, vertical = 2.dp)
    ) {
        val count = heights.size
        val gap = 0.6.dp.toPx()
        val barW = max(0.5f, (size.width - (count - 1) * gap) / count)
        for (i in 0 until count) {
            val v = heights[i].coerceIn(0.0, 1.0).toFloat()
            val bh = max(1f, v * (size.height - 4.dp.toPx()))
            drawRect(p.amber.copy(alpha = 0.88f), Offset(i * (barW + gap), size.height - bh), Size(barW, bh))
        }
    }
}

@Composable
private fun ZoomSelector(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val selected = vm.settings.zoomLevel
    Row(
        Modifier
            .clip(RoundedCornerShape(17.dp))
            .background(Color.Black.copy(alpha = 0.42f))
            .padding(3.dp),
        horizontalArrangement = Arrangement.spacedBy(3.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        OpticalZoomLevel.entries.forEach { level ->
            val available = vm.availableZoomLevels.contains(level)
            val isSel = selected == level
            Column(
                Modifier
                    .width(42.dp)
                    .height(28.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(if (isSel) p.amber else Color.Black.copy(alpha = 0.55f))
                    .border(0.8.dp, if (isSel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(14.dp))
                    .clickable(enabled = available) { vm.updateSettings { it.copy(zoomLevel = level) } },
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.Center
            ) {
                Text(
                    level.raw,
                    color = if (isSel) p.bodyBlack else if (available) p.lcdBright else p.textDim.copy(alpha = 0.45f),
                    fontSize = 9.5.sp, fontWeight = if (isSel) FontWeight.Black else FontWeight.Bold, fontFamily = mono
                )
                Text(
                    level.focalLabel,
                    color = if (isSel) p.bodyBlack.copy(alpha = 0.85f) else if (available) p.lcdBright.copy(alpha = 0.85f) else p.textDim.copy(alpha = 0.4f),
                    fontSize = 6.5.sp, fontFamily = mono
                )
            }
        }
    }
}

// MARK: - Beginner Pro Guide overlays

@Composable
fun ProGuideSceneChips(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        ProGuideScene.entries.forEach { scene ->
            val selected = vm.guideScene == scene
            Text(
                scene.chipTitle,
                color = if (selected) p.bodyBlack else p.lcdBright,
                fontSize = 8.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center, maxLines = 1,
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (selected) p.amber else Color.Black.copy(alpha = 0.58f))
                    .border(0.8.dp, if (selected) Color.Transparent else p.amber.copy(alpha = 0.45f), RoundedCornerShape(4.dp))
                    .clickable { vm.guideScene = scene }
                    .padding(vertical = 4.dp)
            )
        }
    }
}

@Composable
fun ProGuideCoachBanner(vm: CameraViewModel, isLandscape: Boolean) {
    val p = LocalRetroPalette.current
    val scene = vm.guideScene
    val applied = vm.settings.matchesProGuideScene(scene)
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(6.dp))
            .background(Color.Black.copy(alpha = 0.62f))
            .border(1.dp, p.amber.copy(alpha = 0.65f), RoundedCornerShape(6.dp))
            .padding(6.dp)
    ) {
        Text("✦ ${scene.coachLine}", color = p.lcdBright, fontSize = 8.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Text(scene.tipText, color = p.lcdBright.copy(alpha = 0.92f), fontSize = 8.5.sp, fontWeight = FontWeight.SemiBold, maxLines = if (isLandscape) 1 else 2, overflow = TextOverflow.Ellipsis)
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(scene.apertureExplanation, color = p.textDim, fontSize = 7.5.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f))
            Text(
                if (applied) "✓ 적용됨" else "추천 세팅 적용",
                color = if (applied) p.paperWhite else p.bodyBlack,
                fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono,
                modifier = Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (applied) colorOf(0x2E5B34) else p.amber)
                    .clickable {
                        vm.updateSettings { it.applyProGuideScene(scene); it }
                        vm.playDialClick()
                    }
                    .padding(horizontal = 7.dp, vertical = 4.dp)
            )
        }
    }
}

@Composable
fun ProGuideCompositionOverlay(scene: ProGuideScene) {
    val accent = colorOf(0xFF8A1E)
    val soft = Color.White.copy(alpha = 0.72f)
    val faint = Color.White.copy(alpha = 0.28f)
    Canvas(Modifier.fillMaxSize()) {
        val w = size.width
        val h = size.height
        val thick = 1.5.dp.toPx()
        val thin = 1.dp.toPx()
        val dashThick = PathEffect.dashPathEffect(floatArrayOf(7.dp.toPx(), 4.dp.toPx()))
        val dashThin = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 4.dp.toPx()))
        when (scene.overlayKind) {
            com.retroleicacam.android.core.ProGuideOverlayKind.PORTRAIT_EYELINE -> {
                drawLine(accent, Offset(0f, h / 3f), Offset(w, h / 3f), thick, pathEffect = dashThick)
                drawOval(soft, Offset(w * 0.30f, h * 0.15f), Size(w * 0.40f, h * 0.36f), style = Stroke(thin, pathEffect = dashThin))
                val shoulder = Path().apply {
                    moveTo(w * 0.16f, h * 0.80f)
                    quadraticBezierTo(w * 0.50f, h * 0.58f, w * 0.84f, h * 0.80f)
                }
                drawPath(shoulder, faint, style = Stroke(thin, pathEffect = dashThin))
                drawLine(faint, Offset(w / 2f, 0f), Offset(w / 2f, h), 0.8.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 6.dp.toPx())))
            }
            com.retroleicacam.android.core.ProGuideOverlayKind.STREET_DIAGONAL -> {
                drawRect(accent, Offset(w * 0.12f, h * 0.12f), Size(w * 0.76f, h * 0.76f), style = Stroke(thick, pathEffect = dashThick))
                drawLine(faint, Offset(0f, h), Offset(w, 0f), thin, pathEffect = dashThin)
                drawLine(faint, Offset(0f, 0f), Offset(w, h), thin, pathEffect = dashThin)
                val px = w * 2f / 3f; val py = h / 3f
                drawCircle(accent, 5.dp.toPx(), Offset(px, py), style = Stroke(1.6.dp.toPx()))
                drawLine(accent, Offset(px - 11.dp.toPx(), py), Offset(px + 11.dp.toPx(), py), 1.2.dp.toPx())
                drawLine(accent, Offset(px, py - 11.dp.toPx()), Offset(px, py + 11.dp.toPx()), 1.2.dp.toPx())
            }
            com.retroleicacam.android.core.ProGuideOverlayKind.LANDSCAPE_THIRDS -> {
                for (i in 1..2) {
                    drawLine(soft, Offset(w * i / 3f, 0f), Offset(w * i / 3f, h), thin, pathEffect = dashThin)
                    drawLine(soft, Offset(0f, h * i / 3f), Offset(w, h * i / 3f), thin, pathEffect = dashThin)
                }
                drawLine(accent, Offset(0f, h / 3f), Offset(w, h / 3f), thick, pathEffect = dashThick)
                drawLine(accent, Offset(0f, h * 2f / 3f), Offset(w, h * 2f / 3f), thick, pathEffect = dashThick)
            }
            com.retroleicacam.android.core.ProGuideOverlayKind.FOOD_CAFE_ANGLES -> {
                drawLine(accent, Offset(w / 2f, h * 0.18f), Offset(w / 2f, h * 0.82f), thick, pathEffect = dashThick)
                drawLine(accent, Offset(w * 0.18f, h / 2f), Offset(w * 0.82f, h / 2f), thick, pathEffect = dashThick)
                drawOval(soft, Offset(w * 0.28f, h * 0.30f), Size(w * 0.44f, h * 0.40f), style = Stroke(thin, pathEffect = dashThin))
                drawLine(faint, Offset(w * 0.10f, h * 0.12f), Offset(w * 0.46f, h * 0.48f), thin, pathEffect = dashThin)
                drawLine(faint, Offset(w * 0.90f, h * 0.88f), Offset(w * 0.54f, h * 0.52f), thin, pathEffect = dashThin)
            }
            com.retroleicacam.android.core.ProGuideOverlayKind.NIGHT_VERTICALS -> {
                for (i in 1..2) drawLine(soft, Offset(w * i / 3f, 0f), Offset(w * i / 3f, h), thin, pathEffect = dashThin)
                drawRect(accent, Offset(w * 0.08f, h * 0.06f), Size(w * 0.84f, h * 0.22f), style = Stroke(thick, pathEffect = dashThick))
                drawLine(faint, Offset(0f, h * 0.62f), Offset(w, h * 0.62f), thin, pathEffect = dashThin)
            }
        }
    }
}
