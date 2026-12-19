package com.retroleicacam.android.ui

import android.view.View
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.retroleicacam.android.core.ApertureBlur
import com.retroleicacam.android.core.BodyMode
import com.retroleicacam.android.core.CCDPreset
import com.retroleicacam.android.core.CameraPosition
import com.retroleicacam.android.core.CanonPreset
import com.retroleicacam.android.core.CaptureMode
import com.retroleicacam.android.core.ContaxPreset
import com.retroleicacam.android.core.ExposureControlMode
import com.retroleicacam.android.core.ExposureDial
import com.retroleicacam.android.core.FujiPreset
import com.retroleicacam.android.core.HasselbladPreset
import com.retroleicacam.android.core.KodakPreset
import com.retroleicacam.android.core.LeicaPreset
import com.retroleicacam.android.core.ManualExposure
import com.retroleicacam.android.core.NikonPreset
import com.retroleicacam.android.core.PhysicalAperture
import com.retroleicacam.android.core.PolaroidPreset
import com.retroleicacam.android.core.RetroSettings
import com.retroleicacam.android.core.ShutterStyle
import com.retroleicacam.android.core.TorchSetting
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * 하단 DSLR 컨트롤 데크 (v2 브랜드 스킨).
 * 1) 상판 모델 플레이트(LEICA M6 · CANON AE-1 · NIKON FM2 …) + Q/GUIDE
 * 2) 카메라 모델 다이얼 (바디 모드 전환)
 * 3) 필름 프리셋 다이얼
 * 4) EV LED 노출계 (-2..0..+2)
 * 5) 노출 모드/셔터/ISO/해상도/히스토그램 스트립
 * 6) 기계식 PHYS/SIM 다이얼 + 브랜드 셔터 버튼
 * 7) 하단 조작부: 필름롤 · 4컷 · 캠코더 · 갤러리 · 전/후면
 */
@Composable
fun ControlDeck(vm: CameraViewModel, isLandscape: Boolean = false, modifier: Modifier = Modifier) {
    val p = LocalRetroPalette.current
    var showQuickMenu by remember { mutableStateOf(false) }
    val view = LocalView.current

    Box(
        modifier
            .clip(RoundedCornerShape(14.dp))
            .brandSkin(p)
            .border(1.dp, if (p.isLightPlate) colorOf(0x6A6E6C) else p.deckBorder, RoundedCornerShape(14.dp))
    ) {
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = if (isLandscape) 7.dp else 8.dp, vertical = 5.dp),
            verticalArrangement = Arrangement.spacedBy(if (isLandscape) 4.dp else 5.dp)
        ) {
            // 1) 상판 모델 플레이트 + Q / GUIDE / ?
            DeckHeader(vm, showQuickMenu, view) { showQuickMenu = !showQuickMenu }

            // 2) 카메라 모델 다이얼 (LEICA M6 · CANON AE-1 · NIKON FM2 · HB 500C/M · CONTAX T2 · SX-70 …)
            CameraModelDial(vm, isLandscape)

            // 3) 필름 프리셋 다이얼
            PresetWheel(vm)

            // 4) EV 노출 보정 LED 눈금 룰러
            EVRuler(vm)

            // 5) 노출 모드 · 셔터 · ISO · 해상도 · 히스토그램
            HardwareExposureStrip(vm)

            // 6) 기계식 PHYS/SIM 다이얼 + 브랜드 셔터 버튼
            DialShutterRow(vm, view, isLandscape)

            // 7) 하단 조작부: 필름롤 · 4컷 포토부스 · 캠코더 · 갤러리 · 전/후면
            DeckActionBar(vm, view, isLandscape)
        }

        if (showQuickMenu) {
            QuickMenuOverlay(vm, Modifier.fillMaxSize()) { showQuickMenu = false }
        }
    }
}

@Composable
private fun DeckHeader(vm: CameraViewModel, showQuickMenu: Boolean, view: View, onToggleQuick: () -> Unit) {
    val p = LocalRetroPalette.current
    Column(Modifier.fillMaxWidth()) {
        Row(
            Modifier.fillMaxWidth().padding(horizontal = 2.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            BrandModelPlate(p, Modifier.weight(1f, fill = false), compact = true)
            Spacer(Modifier.weight(1f))
            Text(
                "GUIDE",
                color = if (vm.isGuideEnabled) p.bodyBlack else p.plateText,
                fontSize = 7.sp, fontWeight = FontWeight.Black, fontFamily = mono,
                modifier = Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (vm.isGuideEnabled) p.amber else Color.Black.copy(alpha = 0.42f))
                    .border(0.8.dp, if (vm.isGuideEnabled) Color.Transparent else p.amber.copy(alpha = 0.7f), RoundedCornerShape(4.dp))
                    .clickable { vm.isGuideEnabled = !vm.isGuideEnabled }
                    .padding(horizontal = 6.dp, vertical = 5.dp)
            )
            Spacer(Modifier.width(4.dp))
            Box(
                Modifier
                    .size(24.dp)
                    .clip(RoundedCornerShape(4.dp))
                    .background(Color.Black.copy(alpha = 0.42f))
                    .border(0.8.dp, p.amber.copy(alpha = 0.7f), RoundedCornerShape(4.dp))
                    .clickable { vm.showCheatSheet = true },
                contentAlignment = Alignment.Center
            ) {
                Text("?", color = p.plateText, fontSize = 11.sp, fontWeight = FontWeight.Black, fontFamily = mono)
            }
            Spacer(Modifier.width(4.dp))
            Row(
                Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (showQuickMenu) p.amber else Color.Black.copy(alpha = 0.42f))
                    .border(0.8.dp, if (showQuickMenu) Color.Transparent else p.amber.copy(alpha = 0.7f), RoundedCornerShape(4.dp))
                    .clickable { onToggleQuick(); vm.playDialClickWithHaptic(view) }
                    .padding(horizontal = 7.dp, vertical = 5.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Q", color = if (showQuickMenu) p.bodyBlack else p.plateText, fontSize = 11.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                Spacer(Modifier.width(3.dp))
                Text("MENU", color = if (showQuickMenu) p.bodyBlack else p.plateText, fontSize = 6.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
            }
        }
        Spacer(Modifier.height(3.dp))
        BrandStripeBar(p, Modifier.fillMaxWidth().height(if (p.theme.stripeStyle == com.retroleicacam.android.core.BrandStripe.POLAROID_RAINBOW) 10.dp else 3.dp).clip(RoundedCornerShape(2.dp)))
    }
}

@Composable
private fun CameraModelDial(vm: CameraViewModel, isLandscape: Boolean) {
    val p = LocalRetroPalette.current
    val view = LocalView.current
    val selected = vm.settings.bodyMode
    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        BodyMode.entries.forEach { mode ->
            val isSel = mode == selected
            val theme = mode.brandTheme
            val chipBrush: Brush = if (isSel) {
                Brush.verticalGradient(listOf(p.plateTop, p.plateBottom))
            } else {
                Brush.verticalGradient(listOf(colorOf(0x74777A), colorOf(0x3A3C3F)))
            }
            val titleColor = if (isSel) p.plateText else colorOf(0xEDECE6)
            val subColor = if (isSel) p.plateText.copy(alpha = 0.78f) else colorOf(0xBEBDB7)
            Column(
                Modifier
                    .clip(RoundedCornerShape(5.dp))
                    .background(chipBrush)
                    .border(if (isSel) 2.dp else 1.dp, if (isSel) p.amber else Color.Black.copy(alpha = 0.38f), RoundedCornerShape(5.dp))
                    .clickable {
                        vm.updateSettings { it.copy().apply { setBodyMode(mode) } }
                        vm.playDialClickWithHaptic(view)
                    }
                    .padding(horizontal = 8.dp, vertical = if (isLandscape) 2.dp else 3.dp),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Text(
                    mode.dialTitle,
                    color = titleColor,
                    fontSize = 8.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1
                )
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(4.dp).clip(CircleShape).background(colorOf(theme.accentHex)))
                    Spacer(Modifier.width(3.dp))
                    Text(
                        theme.shortModel,
                        color = subColor,
                        fontSize = 6.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1
                    )
                }
                Canvas(Modifier.width(42.dp).height(3.dp)) {
                    val n = 9
                    for (i in 0 until n) {
                        val x = size.width * i / (n - 1)
                        val th = if (i == 0 || i == n - 1 || i == n / 2) size.height else size.height * 0.55f
                        drawLine(Color.Black.copy(alpha = 0.45f), Offset(x, 0f), Offset(x, th), 1f)
                    }
                }
            }
        }
    }
}

@Composable
private fun EVRuler(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val ev = vm.settings.exposureEV
    val view = LocalView.current
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(6.dp))
            .background(colorOf(0x0C0D0F))
            .border(1.dp, p.deckBorder, RoundedCornerShape(6.dp))
            .padding(horizontal = 8.dp, vertical = 3.dp)
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text("EXPOSURE METER", color = p.textDim, fontSize = 7.sp, fontWeight = FontWeight.Bold, fontFamily = mono, letterSpacing = 0.8.sp)
            Spacer(Modifier.weight(1f))
            Text(
                ExposureDial.label(ev),
                color = if (abs(ev) > 0.001) p.lcdAmber else p.lcdBright,
                fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono
            )
        }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            listOf("-2", "-1", "0", "+1", "+2").forEachIndexed { i, label ->
                Text(
                    label,
                    color = if (i == 2) p.lcdAmber else p.lcdDim,
                    fontSize = 7.sp, fontWeight = FontWeight.Bold, fontFamily = mono
                )
            }
        }
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(24.dp)
                .pointerInput(Unit) {
                    detectTapGestures { pos ->
                        val inset = 10.dp.toPx()
                        val usable = max(1f, size.width - inset * 2)
                        val newEv = ExposureDial.evForNormalizedPosition(((pos.x - inset) / usable).toDouble())
                        vm.updateSettings { it.copy(exposureEV = newEv) }
                        vm.playDialClickWithHaptic(view)
                    }
                }
                .pointerInput(Unit) {
                    detectDragGestures { change, _ ->
                        change.consume()
                        val inset = 10.dp.toPx()
                        val usable = max(1f, size.width - inset * 2)
                        val newEv = ExposureDial.evForNormalizedPosition(((change.position.x - inset) / usable).toDouble())
                        if (newEv != vm.settings.exposureEV) {
                            vm.updateSettings { it.copy(exposureEV = newEv) }
                            vm.playDialClick()
                        }
                    }
                }
        ) {
            val inset = 10.dp.toPx()
            val usable = max(1f, size.width - inset * 2)
            val centerY = size.height * 0.5f
            val snapped = ExposureDial.snapped(ev)
            ExposureDial.stops.forEach { stop ->
                val px = inset + ExposureDial.normalizedPosition(stop).toFloat() * usable
                val isMajor = abs(stop - stop.roundToInt()) < 0.01
                val isCenter = abs(stop) < 0.01
                val active = abs(stop - snapped) < 0.17
                val color = when {
                    active -> p.lcdAmber
                    isCenter -> p.lcdAmber.copy(alpha = 0.9f)
                    isMajor -> Color.White.copy(alpha = 0.78f)
                    else -> Color.White.copy(alpha = 0.36f)
                }
                val h = if (isMajor) 14.dp.toPx() else 8.dp.toPx()
                drawLine(color, Offset(px, centerY - h / 2), Offset(px, centerY + h / 2), if (isMajor) 2.dp.toPx() else 1.2.dp.toPx(), cap = StrokeCap.Round)
            }
            val indicatorX = inset + ExposureDial.normalizedPosition(ev).toFloat() * usable
            val indicatorColor = if (abs(ev) > 0.001) p.lcdAmber else p.leicaRed
            val tri = Path().apply {
                moveTo(indicatorX - 5.dp.toPx(), size.height - 5.dp.toPx())
                lineTo(indicatorX + 5.dp.toPx(), size.height - 5.dp.toPx())
                lineTo(indicatorX, size.height - 0.5.dp.toPx())
                close()
            }
            drawPath(tri, indicatorColor)
            drawLine(indicatorColor, Offset(indicatorX, 1.dp.toPx()), Offset(indicatorX, size.height - 6.dp.toPx()), 1.8.dp.toPx(), cap = StrokeCap.Round)
        }
    }
}

@Composable
private fun HardwareExposureStrip(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val s = vm.settings
    val view = LocalView.current
    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        // AUTO / M 토글
        Text(
            s.exposureMode.lcdText,
            color = if (s.exposureMode == ExposureControlMode.MANUAL) p.bodyBlack else p.lcdBright,
            fontSize = 8.5.sp, fontWeight = FontWeight.Black, fontFamily = mono,
            modifier = Modifier
                .clip(RoundedCornerShape(4.dp))
                .background(if (s.exposureMode == ExposureControlMode.MANUAL) p.amber else colorOf(0x1B1C1F))
                .border(0.8.dp, if (s.exposureMode == ExposureControlMode.MANUAL) Color.Transparent else p.amber.copy(alpha = 0.45f), RoundedCornerShape(4.dp))
                .clickable {
                    vm.updateSettings { it.copy(exposureMode = it.exposureMode.next) }
                    vm.playDialClickWithHaptic(view)
                }
                .padding(horizontal = 7.dp, vertical = 5.dp)
        )

        if (s.exposureMode == ExposureControlMode.MANUAL) {
            StepperChip(
                title = "SHUTTER",
                value = ManualExposure.shutterLabel(s.manualShutterSeconds),
                onDecrement = { vm.updateSettings { it.copy(manualShutterSeconds = ManualExposure.steppedShutter(it.manualShutterSeconds, -1)) }; vm.playDialClick() },
                onIncrement = { vm.updateSettings { it.copy(manualShutterSeconds = ManualExposure.steppedShutter(it.manualShutterSeconds, 1)) }; vm.playDialClick() }
            )
            StepperChip(
                title = "ISO",
                value = "${s.manualISO.roundToInt()}",
                onDecrement = { vm.updateSettings { it.copy(manualISO = ManualExposure.steppedISO(it.manualISO, -1)) }; vm.playDialClick() },
                onIncrement = { vm.updateSettings { it.copy(manualISO = ManualExposure.steppedISO(it.manualISO, 1)) }; vm.playDialClick() }
            )
        } else {
            Text(
                "LIVE 1/125s · ISO 200",
                color = p.textDim, fontSize = 8.sp, fontWeight = FontWeight.Bold, fontFamily = mono,
                modifier = Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(colorOf(0x1B1C1F))
                    .border(0.8.dp, p.deckBorder, RoundedCornerShape(4.dp))
                    .clickable { vm.updateSettings { it.copy(exposureMode = ExposureControlMode.MANUAL) } }
                    .padding(horizontal = 6.dp, vertical = 5.dp)
            )
        }

        // 해상도
        Column(
            Modifier
                .clip(RoundedCornerShape(4.dp))
                .background(colorOf(0x1B1C1F))
                .border(0.8.dp, p.deckBorder, RoundedCornerShape(4.dp))
                .clickable {
                    vm.updateSettings { it.copy(photoResolution = it.photoResolution.nextClamped(vm.maxPhotoMegapixels)) }
                    vm.playDialClick()
                }
                .padding(horizontal = 6.dp, vertical = 2.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text("RES", color = p.textDim, fontSize = 6.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
            Text(s.photoResolution.shortTitle, color = if (s.photoResolution == com.retroleicacam.android.core.PhotoResolution.MP12) p.lcdBright else p.amber, fontSize = 8.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
        }

        // 히스토그램 토글
        Text(
            "HIST",
            color = if (s.histogramEnabled) p.bodyBlack else p.lcdBright,
            fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono,
            modifier = Modifier
                .clip(RoundedCornerShape(4.dp))
                .background(if (s.histogramEnabled) p.amber else colorOf(0x1B1C1F))
                .border(0.8.dp, if (s.histogramEnabled) Color.Transparent else p.amber.copy(alpha = 0.45f), RoundedCornerShape(4.dp))
                .clickable { vm.updateSettings { it.copy(histogramEnabled = !it.histogramEnabled) } }
                .padding(horizontal = 6.dp, vertical = 5.dp)
        )

        // 물리 가변 조리개 지원 표시 (SIM 폴백)
        Text(
            if (s.physicalAperture == PhysicalAperture.AUTO) "PHYS AUTO" else "PHYS ${s.physicalAperture.lcdText}",
            color = if (s.physicalAperture == PhysicalAperture.AUTO) p.textDim else p.leicaRed,
            fontSize = 7.sp, fontWeight = FontWeight.Black, fontFamily = mono,
            modifier = Modifier
                .clip(RoundedCornerShape(4.dp))
                .background(colorOf(0x1B1C1F))
                .border(0.8.dp, p.deckBorder, RoundedCornerShape(4.dp))
                .padding(horizontal = 5.dp, vertical = 5.dp)
        )
    }
}

@Composable
private fun StepperChip(title: String, value: String, onDecrement: () -> Unit, onIncrement: () -> Unit) {
    val p = LocalRetroPalette.current
    Row(
        Modifier
            .clip(RoundedCornerShape(4.dp))
            .background(colorOf(0x1B1C1F))
            .border(0.8.dp, p.deckBorder, RoundedCornerShape(4.dp))
            .padding(horizontal = 2.dp, vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text("−", color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.clip(RoundedCornerShape(3.dp)).background(colorOf(0x24262A)).clickable { onDecrement() }.padding(horizontal = 5.dp, vertical = 1.dp))
        Column(Modifier.padding(horizontal = 4.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(title, color = p.textDim, fontSize = 5.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
            Text(value, color = p.amber, fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
        }
        Text("+", color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.clip(RoundedCornerShape(3.dp)).background(colorOf(0x24262A)).clickable { onIncrement() }.padding(horizontal = 5.dp, vertical = 1.dp))
    }
}

@Composable
private fun PresetWheel(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val s = vm.settings
    val view = LocalView.current
    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(5.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        when (s.bodyMode) {
            BodyMode.LEICA -> LeicaPreset.entries.forEach { preset ->
                DialChipButton(preset.raw, preset.shortKorean, s.leicaPreset == preset, p.leicaRed) {
                    vm.updateSettings { it.copy(leicaPreset = preset) }; vm.playDialClickWithHaptic(view)
                }
            }
            BodyMode.CCD -> CCDPreset.entries.forEach { preset ->
                DialChipButton(preset.wheelTitle, preset.shortKorean, s.ccdPreset == preset, p.amber) {
                    vm.updateSettings { it.copy(ccdPreset = preset) }; vm.playDialClick()
                }
            }
            BodyMode.CANON -> CanonPreset.entries.forEach { preset ->
                DialChipButton(preset.displayTitle, preset.shortKorean, s.canonPreset == preset, p.amber) {
                    vm.updateSettings { it.copy(canonPreset = preset) }; vm.playDialClick()
                }
            }
            BodyMode.NIKON -> NikonPreset.entries.forEach { preset ->
                DialChipButton(preset.displayTitle, preset.shortKorean, s.nikonPreset == preset, p.amber) {
                    vm.updateSettings { it.copy(nikonPreset = preset) }; vm.playDialClick()
                }
            }
            BodyMode.FUJI -> FujiPreset.entries.forEach { preset ->
                DialChipButton(preset.displayTitle, preset.shortKorean, s.fujiPreset == preset, p.amber) {
                    vm.updateSettings { it.copy(fujiPreset = preset) }; vm.playDialClick()
                }
            }
            BodyMode.KODAK -> DialChipButton(KodakPreset.GOLD200.displayTitle, KodakPreset.GOLD200.shortKorean, true, p.amber) {}
            BodyMode.HASSELBLAD -> DialChipButton(HasselbladPreset.MEDIUM_FORMAT.displayTitle, HasselbladPreset.MEDIUM_FORMAT.shortKorean, true, p.amber) {}
            BodyMode.CONTAX -> DialChipButton(ContaxPreset.T_STAR.displayTitle, ContaxPreset.T_STAR.shortKorean, true, p.amber) {}
            BodyMode.POLAROID -> DialChipButton(PolaroidPreset.SX70.displayTitle, PolaroidPreset.SX70.shortKorean, true, p.amber) {}
        }
    }
}

@Composable
private fun DialChipButton(title: String, caption: String, selected: Boolean, accent: Color, onClick: () -> Unit) {
    val p = LocalRetroPalette.current
    val gradient = if (selected) listOf(colorOf(0xB4B4B0), colorOf(0x63635F)) else listOf(colorOf(0xE8E8E3), colorOf(0xA6A6A1))
    Column(
        Modifier
            .clip(RoundedCornerShape(6.dp))
            .background(Brush.verticalGradient(gradient))
            .border(if (selected) 2.dp else 1.dp, if (selected) accent else Color.Black.copy(alpha = 0.32f), RoundedCornerShape(6.dp))
            .clickable { onClick() }
            .padding(horizontal = 10.dp, vertical = 5.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(title, color = if (selected) p.paperWhite else colorOf(0x1B1C1E), fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
        Text(caption, color = if (selected) p.paperWhite.copy(alpha = 0.88f) else colorOf(0x3B3D40), fontSize = 7.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

@Composable
private fun DialShutterRow(vm: CameraViewModel, view: View, isLandscape: Boolean) {
    val p = LocalRetroPalette.current
    val s = vm.settings
    Row(
        Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceEvenly
    ) {
        BrandDial(
            p = p,
            title = "PHYS F",
            value = s.physicalAperture.lcdText,
            activeIndex = s.physicalAperture.ordinal,
            optionCount = PhysicalAperture.entries.size,
            size = if (isLandscape) 66.dp else 74.dp,
            onClick = {
                vm.updateSettings { it.copy(physicalAperture = it.physicalAperture.next) }
                vm.playDialClickWithHaptic(view)
            }
        )
        ShutterButton(vm, view, size = if (isLandscape) 80.dp else 92.dp)
        BrandDial(
            p = p,
            title = "SIM F",
            value = s.apertureBlur.shortTitle,
            activeIndex = s.apertureBlur.ordinal,
            optionCount = ApertureBlur.entries.size,
            size = if (isLandscape) 66.dp else 74.dp,
            onClick = {
                vm.updateSettings { it.copy(apertureBlur = it.apertureBlur.next) }
                vm.playDialClickWithHaptic(view)
            }
        )
    }
}

@Composable
private fun DeckActionBar(vm: CameraViewModel, view: View, isLandscape: Boolean) {
    val p = LocalRetroPalette.current
    val s = vm.settings
    Row(
        Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        // 필름 롤 썸네일
        Box(
            Modifier
                .size(if (isLandscape) 38.dp else 44.dp)
                .clip(RoundedCornerShape(5.dp))
                .background(colorOf(0x1A1B1D))
                .border(1.6.dp, p.amber.copy(alpha = 0.85f), RoundedCornerShape(5.dp))
                .clickable { vm.activeSheet = AppSheet.FilmRoll },
            contentAlignment = Alignment.Center
        ) {
            vm.lastPhoto?.let { bmp ->
                Image(
                    bitmap = bmp.asImageBitmap(),
                    contentDescription = "film roll",
                    contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                    modifier = Modifier.fillMaxSize().clip(RoundedCornerShape(4.dp))
                )
            } ?: Text("▣", color = p.textDim, fontSize = 16.sp)
        }

        DeckActionButton("▦", "4컷", accent = p.amber, active = false, compact = isLandscape) {
            vm.openPhotoBooth(null, s.resolvedFilmLook)
        }
        DeckActionButton(
            if (s.captureMode == CaptureMode.VIDEO) "●" else "▶",
            if (s.captureMode == CaptureMode.VIDEO) "CAM" else "PHOTO",
            accent = if (s.captureMode == CaptureMode.VIDEO) colorOf(0xFF3B30) else p.amber,
            active = s.captureMode == CaptureMode.VIDEO,
            compact = isLandscape
        ) {
            if (!vm.isRecording) {
                vm.updateSettings { it.copy(captureMode = it.captureMode.next) }
                vm.playDialClick()
            }
        }
        DeckActionButton("▤", "GALLERY", accent = p.lcdAmber, active = false, compact = isLandscape) {
            vm.activeSheet = AppSheet.Gallery
        }
        DeckActionButton(
            "⟲",
            if (s.cameraPosition == CameraPosition.BACK) "FRONT" else "BACK",
            accent = p.leicaRed,
            active = false,
            compact = isLandscape
        ) {
            val next = if (vm.settings.cameraPosition == CameraPosition.BACK) CameraPosition.FRONT else CameraPosition.BACK
            vm.clearFocusPoint()
            vm.updateSettings { it.copy(cameraPosition = next, torch = if (next == CameraPosition.FRONT) TorchSetting.OFF else it.torch) }
            vm.playDialClickWithHaptic(view)
        }
    }
}

@Composable
private fun DeckActionButton(
    icon: String,
    caption: String,
    accent: Color,
    active: Boolean,
    compact: Boolean,
    onClick: () -> Unit
) {
    val p = LocalRetroPalette.current
    val sz = if (compact) 32.dp else 36.dp
    Column(
        Modifier.clickable { onClick() }.widthIn(min = if (compact) 38.dp else 44.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            Modifier
                .size(sz)
                .clip(CircleShape)
                .background(
                    if (active) Brush.linearGradient(listOf(p.amber, p.amber.copy(alpha = 0.72f)))
                    else Brush.linearGradient(listOf(colorOf(0x4C4F53), colorOf(0x161719)))
                )
                .border(1.5.dp, accent.copy(alpha = 0.85f), CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Text(icon, color = if (active) p.bodyBlack else p.paperWhite, fontSize = if (compact) 11.sp else 13.sp, fontWeight = FontWeight.Black)
        }
        Text(caption, color = p.textDim, fontSize = 6.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1)
    }
}

@Composable
private fun ShutterButton(vm: CameraViewModel, view: View, size: Dp = 92.dp) {
    val p = LocalRetroPalette.current
    val settings = vm.settings
    val isVideoMode = settings.captureMode == CaptureMode.VIDEO
    val isRecording = vm.isRecording
    val counting = vm.countdownRemaining != null
    val busy = vm.isProcessing || vm.isProcessingVideo

    Canvas(
        Modifier
            .size(size)
            .clickable { vm.shutterTapped(view) }
    ) {
        val c = Offset(this.size.width / 2f, this.size.height / 2f)
        val R = this.size.width / 2f
        val silver = Brush.linearGradient(
            listOf(colorOf(0xEDEDE8), colorOf(0x8B8B86), colorOf(0xD5D5D0)),
            start = Offset(0f, 0f), end = Offset(this.size.width, this.size.height)
        )
        val dark = Brush.verticalGradient(listOf(colorOf(0x2C2D30), colorOf(0x0A0A0B)))
        val innerSilver = Brush.linearGradient(
            listOf(colorOf(0xF4F4EF), colorOf(0x9C9C97), colorOf(0xD8D8D2)),
            start = Offset(0f, 0f), end = Offset(this.size.width, this.size.height)
        )
        val gold = Brush.linearGradient(
            listOf(colorOf(0xF0DFAE), colorOf(0xA58E55), colorOf(0xDCC890)),
            start = Offset(0f, 0f), end = Offset(this.size.width, this.size.height)
        )
        val gunmetal = Brush.linearGradient(
            listOf(colorOf(0x707473), colorOf(0x242625), colorOf(0x4E5150)),
            start = Offset(0f, 0f), end = Offset(this.size.width, this.size.height)
        )

        when (p.theme.shutterStyle) {
            ShutterStyle.POLAROID_RED -> {
                drawCircle(colorOf(0xEDE7DA), R, c)
                drawKnurledRing(c, R, Color.Black.copy(alpha = 0.18f))
                drawCircle(colorOf(0xD93B2B), R * 0.88f, c)
                drawCircle(Color.White.copy(alpha = 0.55f), R * 0.88f, c, style = Stroke(2.dp.toPx()))
                drawCircle(Color.White.copy(alpha = 0.9f), R * 0.40f, c, style = Stroke(3.dp.toPx()))
                drawCircle(colorOf(0x8F1F14), R * 0.17f, c)
            }
            ShutterStyle.NIKON_BLACK_DOME -> {
                drawCircle(gunmetal, R, c)
                drawKnurledRing(c, R, Color.Black.copy(alpha = 0.45f))
                drawCircle(dark, R * 0.80f, c)
                drawCircle(p.amber.copy(alpha = 0.9f), R * 0.80f, c, style = Stroke(2.5.dp.toPx()))
                drawCircle(innerSilver, R * 0.60f, c)
                drawCircle(colorOf(0x1B1C1E), R * 0.32f, c)
                drawCircle(p.amber, R * 0.32f, c, style = Stroke(2.dp.toPx()))
            }
            ShutterStyle.CONTAX_GOLD -> {
                drawCircle(gold, R, c)
                drawKnurledRing(c, R, colorOf(0x6E5C2E).copy(alpha = 0.55f))
                drawCircle(colorOf(0x2A2013), R * 0.82f, c)
                drawCircle(gold, R * 0.66f, c)
                drawCircle(colorOf(0x5E1B1E), R * 0.30f, c)
                drawCircle(colorOf(0xF0DFAE).copy(alpha = 0.8f), R * 0.30f, c, style = Stroke(2.dp.toPx()))
            }
            ShutterStyle.HASSELBLAD_CHROME -> {
                drawCircle(silver, R, c)
                drawKnurledRing(c, R, Color.Black.copy(alpha = 0.25f))
                drawCircle(colorOf(0x1E1F20), R * 0.82f, c)
                drawCircle(gunmetal, R * 0.66f, c)
                drawCircle(colorOf(0x0F1011), R * 0.28f, c)
                drawCircle(p.amber.copy(alpha = 0.85f), R * 0.28f, c, style = Stroke(2.5.dp.toPx()))
            }
            else -> {
                drawCircle(silver, R, c)
                drawKnurledRing(c, R, Color.Black.copy(alpha = 0.22f))
                if (p.theme.usesRedRingAccent) {
                    drawCircle(p.amber, R * 0.93f, c, style = Stroke(3.dp.toPx()))
                }
                drawCircle(dark, R * 0.82f, c)
                drawCircle(innerSilver, R * 0.68f, c)
                val dotColor = when (p.theme.shutterStyle) {
                    ShutterStyle.CANON_RED_RING -> colorOf(0xE0281E)
                    ShutterStyle.FUJI_EMERALD -> colorOf(0x27D18F)
                    ShutterStyle.KODAK_GOLD -> colorOf(0xFFC928)
                    ShutterStyle.CCD_BLUE -> colorOf(0x5BC8FF)
                    else -> p.leicaRed
                }
                drawCircle(dotColor.copy(alpha = 0.92f), R * 0.20f, c, style = Stroke(2.5.dp.toPx()))
                drawCircle(dotColor, R * 0.11f, c)
            }
        }

        if (isVideoMode) {
            val red = colorOf(0xFF3B30)
            drawCircle(red.copy(alpha = 0.9f), R * 0.30f, c, style = Stroke(2.5.dp.toPx()))
            if (isRecording) {
                drawRoundRect(
                    red,
                    topLeft = Offset(c.x - 12.dp.toPx(), c.y - 12.dp.toPx()),
                    size = Size(24.dp.toPx(), 24.dp.toPx()),
                    cornerRadius = androidx.compose.ui.geometry.CornerRadius(5.dp.toPx())
                )
            } else {
                drawCircle(red, R * 0.18f, c)
            }
        }
        if (counting) {
            drawCircle(p.amber, R * 0.66f, c, style = Stroke(3.dp.toPx()))
        }
        if (busy) {
            drawArc(
                p.bodyBlack, 0f, 270f, false,
                topLeft = Offset(c.x - 14.dp.toPx(), c.y - 14.dp.toPx()),
                size = Size(28.dp.toPx(), 28.dp.toPx()),
                style = Stroke(2.5.dp.toPx())
            )
        }
    }
}

private fun DrawScope.drawKnurledRing(c: Offset, R: Float, color: Color, teeth: Int = 48) {
    for (i in 0 until teeth) {
        val a = (i * 360f / teeth) * (Math.PI.toFloat() / 180f)
        val r1 = R * 0.90f
        val r2 = R * 0.995f
        drawLine(
            color,
            Offset(c.x + cos(a) * r1, c.y + sin(a) * r1),
            Offset(c.x + cos(a) * r2, c.y + sin(a) * r2),
            1.5.dp.toPx(),
            cap = StrokeCap.Round
        )
    }
}

// MARK: - Q Quick Menu

private data class QuickTileSpec(val title: String, val value: String, val active: Boolean, val dimmed: Boolean = false, val onClick: () -> Unit)

@Composable
private fun QuickMenuOverlay(vm: CameraViewModel, modifier: Modifier = Modifier, onClose: () -> Unit) {
    val p = LocalRetroPalette.current
    val s = vm.settings
    val place = com.retroleicacam.android.core.StampFormatter.normalizePlace(s.locationLabel)

    val tiles = listOf(
        QuickTileSpec("비율", s.aspectRatio.raw, true) { vm.updateSettings { it.copy(aspectRatio = it.aspectRatio.next) }; vm.playDialClick() },
        QuickTileSpec("플래시", s.flashMode.displayTitle, s.flashMode != com.retroleicacam.android.core.FlashMode.OFF) { vm.updateSettings { it.copy(flashMode = it.flashMode.next) }; vm.playDialClick() },
        QuickTileSpec("라이트", if (s.cameraPosition == CameraPosition.FRONT) "OFF" else s.torch.lcdText, s.isTorchActive, s.cameraPosition == CameraPosition.FRONT) {
            if (vm.settings.cameraPosition == CameraPosition.BACK) { vm.updateSettings { it.copy(torch = it.torch.next) }; vm.playDialClick() }
        },
        QuickTileSpec("타이머", s.timer.displayTitle, s.timer != com.retroleicacam.android.core.ShutterTimer.OFF) { vm.updateSettings { it.copy(timer = it.timer.next) }; vm.playDialClick() },
        QuickTileSpec("F값", s.apertureBlur.shortTitle, s.apertureBlur != ApertureBlur.OFF) { vm.updateSettings { it.copy(apertureBlur = it.apertureBlur.next) }; vm.playDialClick() },
        QuickTileSpec(overlayStampTitle(s.bodyMode), if (s.overlayStampEnabled) "ON" else "OFF", s.overlayStampEnabled) { vm.updateSettings { it.copy().apply { overlayStampEnabled = !overlayStampEnabled } } },
        QuickTileSpec("그레인", "${(s.ccdGrainStrength * 100).roundToInt()}%", s.ccdGrainStrength > 0.01, s.bodyMode == BodyMode.LEICA) { vm.updateSettings { it.copy(ccdGrainStrength = nextStrength(it.ccdGrainStrength)) } },
        QuickTileSpec("비네팅", "${(s.ccdVignetteStrength * 100).roundToInt()}%", s.ccdVignetteStrength > 0.01, s.bodyMode == BodyMode.LEICA) { vm.updateSettings { it.copy(ccdVignetteStrength = nextStrength(it.ccdVignetteStrength)) } },
        QuickTileSpec(
            "프레임라인",
            if (s.bodyMode == BodyMode.LEICA) (if (s.leicaFrameLinesEnabled) s.focalLength.label else "OFF") else "—",
            s.bodyMode == BodyMode.LEICA && s.leicaFrameLinesEnabled,
            s.bodyMode != BodyMode.LEICA
        ) {
            if (vm.settings.bodyMode == BodyMode.LEICA) {
                vm.updateSettings { cur ->
                    val next = cur.copy()
                    if (!cur.leicaFrameLinesEnabled) { next.leicaFrameLinesEnabled = true; next.focalLength = com.retroleicacam.android.core.LeicaFocalLength.MM28 }
                    else if (cur.focalLength == com.retroleicacam.android.core.LeicaFocalLength.MM50) next.leicaFrameLinesEnabled = false
                    else next.focalLength = cur.focalLength.next
                    next
                }
                vm.playDialClick()
            }
        },
        QuickTileSpec("그리드", if (s.leicaGridEnabled) "ON" else "OFF", s.leicaGridEnabled) { vm.updateSettings { it.copy(leicaGridEnabled = !it.leicaGridEnabled) } },
        QuickTileSpec("물리F", s.physicalAperture.shortTitle, s.physicalAperture != PhysicalAperture.AUTO) { vm.updateSettings { it.copy(physicalAperture = it.physicalAperture.next) }; vm.playDialClick() },
        QuickTileSpec("수동노출", s.exposureMode.lcdText, s.exposureMode == ExposureControlMode.MANUAL) { vm.updateSettings { it.copy(exposureMode = it.exposureMode.next) } },
        QuickTileSpec("해상도", s.photoResolution.shortTitle, s.photoResolution != com.retroleicacam.android.core.PhotoResolution.MP12) { vm.updateSettings { it.copy(photoResolution = it.photoResolution.nextClamped(vm.maxPhotoMegapixels)) } },
        QuickTileSpec("히스토그램", if (s.histogramEnabled) "ON" else "OFF", s.histogramEnabled) { vm.updateSettings { it.copy(histogramEnabled = !it.histogramEnabled) } },
        QuickTileSpec("사운드", if (s.soundEffectsEnabled) "ON" else "OFF", s.soundEffectsEnabled) {
            vm.updateSettings { it.copy(soundEffectsEnabled = !it.soundEffectsEnabled) }
            if (vm.settings.soundEffectsEnabled) vm.playSoundTogglePreview()
        },
        QuickTileSpec("시간각인", if (s.timeStampEnabled) "ON" else "OFF", s.timeStampEnabled) { vm.updateSettings { it.copy(timeStampEnabled = !it.timeStampEnabled) } },
        QuickTileSpec("장소각인", if (s.locationStampEnabled) "ON" else "OFF", s.locationStampEnabled) {
            vm.updateSettings { it.copy(locationStampEnabled = !it.locationStampEnabled) }
            if (vm.settings.locationStampEnabled) vm.refreshLocation()
        }
    )

    Column(
        modifier
            .clip(RoundedCornerShape(12.dp))
            .background(colorOf(0x111214).copy(alpha = 0.97f))
            .border(1.dp, p.amber.copy(alpha = 0.5f), RoundedCornerShape(12.dp))
            .verticalScroll(rememberScrollState())
            .padding(8.dp)
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text("Q · QUICK MENU", color = p.amber, fontSize = 9.sp, fontWeight = FontWeight.Bold, fontFamily = mono, letterSpacing = 1.sp)
                Text(
                    "장소: ${place ?: if (s.locationStampEnabled) "위치 확인 중…" else "장소각인 OFF"}",
                    color = p.textDim, fontSize = 8.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1, overflow = TextOverflow.Ellipsis
                )
            }
            Text("✕", color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.Bold, modifier = Modifier.clickable { onClose() }.padding(4.dp))
        }
        Spacer(Modifier.height(5.dp))
        tiles.chunked(4).forEach { rowTiles ->
            Row(Modifier.fillMaxWidth().padding(bottom = 5.dp), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                rowTiles.forEach { tile ->
                    QuickTile(tile, Modifier.weight(1f))
                }
                repeat(4 - rowTiles.size) { Spacer(Modifier.weight(1f)) }
            }
        }
    }
}

@Composable
private fun QuickTile(tile: QuickTileSpec, modifier: Modifier = Modifier) {
    val p = LocalRetroPalette.current
    val bg = if (tile.active && !tile.dimmed) colorOf(0x232420) else colorOf(0x1B1C1F)
    val border = if (tile.active && !tile.dimmed) p.amber.copy(alpha = 0.75f) else colorOf(0x33353A)
    Column(
        modifier
            .height(52.dp)
            .clip(RoundedCornerShape(6.dp))
            .background(bg)
            .border(1.dp, border, RoundedCornerShape(6.dp))
            .clickable { tile.onClick() }
            .padding(5.dp)
    ) {
        Text(tile.title, color = if (tile.active) p.amber else p.textDim, fontSize = 7.5.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Spacer(Modifier.weight(1f))
        Text(
            tile.value,
            color = if (tile.dimmed) p.textDim.copy(alpha = 0.55f) else p.lcdBright,
            fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1, overflow = TextOverflow.Ellipsis
        )
    }
}

private fun nextStrength(current: Double): Double {
    val steps = listOf(0.0, 0.25, 0.5, 0.75, 1.0)
    val normalized = current.coerceIn(0.0, 1.0)
    return steps.firstOrNull { it > normalized + 0.001 } ?: 0.0
}

private fun overlayStampTitle(mode: BodyMode): String = when (mode) {
    BodyMode.LEICA -> "워터마크"
    BodyMode.CCD -> "날짜스탬프"
    BodyMode.POLAROID -> "인화프레임"
    else -> "브랜드 프레임"
}
