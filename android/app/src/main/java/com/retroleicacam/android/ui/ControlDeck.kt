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
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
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
import com.retroleicacam.android.core.TorchSetting
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt


@Composable
fun ControlDeck(vm: CameraViewModel, isLandscape: Boolean = false, modifier: Modifier = Modifier) {
    val p = LocalRetroPalette.current
    var showQuickMenu by remember { mutableStateOf(false) }
    val view = LocalView.current

    Box(
        modifier
            .clip(RoundedCornerShape(14.dp))
            .background(Brush.verticalGradient(listOf(p.deckTop, p.deckBottom)))
            .border(1.dp, p.deckBorder, RoundedCornerShape(14.dp))
    ) {
        Column(
            Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = if (isLandscape) 8.dp else 10.dp, vertical = 6.dp),
            verticalArrangement = Arrangement.spacedBy(if (isLandscape) 5.dp else 6.dp)
        ) {
            // 1) 바디 모드 스위치 + Q 버튼
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                BodyModeSwitch(vm, Modifier.weight(1f, fill = false))
                Spacer(Modifier.weight(1f))
                Row(
                    Modifier
                        .clip(RoundedCornerShape(5.dp))
                        .background(if (showQuickMenu) p.amber else colorOf(0x2A2B2E))
                        .border(1.dp, if (showQuickMenu) Color.Transparent else p.amber.copy(alpha = 0.55f), RoundedCornerShape(5.dp))
                        .clickable {
                            showQuickMenu = !showQuickMenu
                            vm.playDialClickWithHaptic(view)
                        }
                        .padding(horizontal = 9.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text("Q", color = if (showQuickMenu) p.bodyBlack else p.lcdBright, fontSize = 12.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                    Spacer(Modifier.width(4.dp))
                    Text("MENU", color = if (showQuickMenu) p.bodyBlack else p.lcdBright, fontSize = 7.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
                }
            }

            // 2) EV 노출 보정 눈금 룰러
            EVRuler(vm)

            // 2.4) 물리 가변 조리개 선택 바 (SIM 폴백)
            PhysicalApertureSelector(vm)

            // 2.5) 아웃포커싱 F값 선택 바
            ApertureSelector(vm)

            // 2.6) 수동 노출 · 해상도 · 히스토그램
            HardwareExposureStrip(vm)

            // 3) 모드/필름 프리셋 휠
            PresetWheel(vm)

            // 4) 썸네일 / 대형 메탈 셔터 / 갤러리·전후면
            ShutterRow(vm, isLandscape, view)
        }

        if (showQuickMenu) {
            QuickMenuOverlay(vm, Modifier.fillMaxSize()) { showQuickMenu = false }
        }
    }
}

@Composable
private fun BodyModeSwitch(vm: CameraViewModel, modifier: Modifier = Modifier) {
    val p = LocalRetroPalette.current
    val selected = vm.settings.bodyMode
    Row(
        modifier
            .clip(RoundedCornerShape(6.dp))
            .background(colorOf(0x08080A))
            .border(1.dp, colorOf(0x3A3C41), RoundedCornerShape(6.dp))
            .horizontalScroll(rememberScrollState())
            .padding(2.dp),
        horizontalArrangement = Arrangement.spacedBy(2.dp)
    ) {
        BodyMode.entries.forEach { item ->
            val isSel = selected == item
            Text(
                item.shortTitle,
                color = if (isSel) p.paperWhite else colorOf(0x8D8F94),
                fontSize = 8.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                maxLines = 1,
                modifier = Modifier
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (isSel) p.amber.copy(alpha = 0.95f) else Color.Transparent)
                    .clickable {
                        vm.updateSettings { it.copy().apply { setBodyMode(item) } }
                        vm.playDialClick()
                    }
                    .padding(horizontal = 6.dp, vertical = 5.dp)
            )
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
            .background(colorOf(0x0E0F11))
            .border(1.dp, colorOf(0x2E3034), RoundedCornerShape(6.dp))
            .padding(horizontal = 8.dp, vertical = 4.dp)
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text("EXPOSURE COMP", color = p.textDim, fontSize = 7.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, letterSpacing = 0.8.sp)
            Spacer(Modifier.weight(1f))
            Text(ExposureDial.label(ev), color = if (abs(ev) > 0.001) p.amber else p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
        }
        Canvas(
            Modifier
                .fillMaxWidth()
                .height(30.dp)
                .pointerInput(Unit) {
                    detectTapGestures { pos ->
                        val inset = 12.dp.toPx()
                        val usable = max(1f, size.width - inset * 2)
                        val newEv = ExposureDial.evForNormalizedPosition(((pos.x - inset) / usable).toDouble())
                        vm.updateSettings { it.copy(exposureEV = newEv) }
                        vm.playDialClickWithHaptic(view)
                    }
                }
                .pointerInput(Unit) {
                    detectDragGestures { change, _ ->
                        change.consume()
                        val inset = 12.dp.toPx()
                        val usable = max(1f, size.width - inset * 2)
                        val newEv = ExposureDial.evForNormalizedPosition(((change.position.x - inset) / usable).toDouble())
                        if (newEv != vm.settings.exposureEV) {
                            vm.updateSettings { it.copy(exposureEV = newEv) }
                            vm.playDialClick()
                        }
                    }
                }
        ) {
            val inset = 12.dp.toPx()
            val usable = max(1f, size.width - inset * 2)
            val centerY = 8.dp.toPx()
            // 1/3 스톱 눈금 13개
            ExposureDial.stops.forEach { stop ->
                val px = inset + ExposureDial.normalizedPosition(stop).toFloat() * usable
                val isMajor = abs(stop - stop.roundToInt()) < 0.01
                val isCenter = abs(stop) < 0.01
                val color = when {
                    isCenter -> p.leicaRed.copy(alpha = 0.95f)
                    isMajor -> Color.White.copy(alpha = 0.75f)
                    else -> Color.White.copy(alpha = 0.35f)
                }
                val h = if (isMajor) 13.dp.toPx() else 8.dp.toPx()
                val cy = if (isCenter) 9.dp.toPx() else 8.dp.toPx()
                drawLine(color, Offset(px, cy - h / 2), Offset(px, cy + h / 2), if (isMajor) 1.4.dp.toPx() else 1.dp.toPx())
            }
            // -2, -1, 0, +1, +2 라벨 (도형 대신 짧은 선 + tick 표시)
            listOf(-2, -1, 0, 1, 2).forEach { tick ->
                val px = inset + ExposureDial.normalizedPosition(tick.toDouble()).toFloat() * usable
                drawCircle(colorOf(0x9A9C9F), 1.4.dp.toPx(), Offset(px, 24.dp.toPx()))
            }
            // 인디케이터
            val indicatorX = inset + ExposureDial.normalizedPosition(ev).toFloat() * usable
            val indicatorColor = if (abs(ev) > 0.001) p.amber else p.leicaRed
            val tri = Path().apply {
                moveTo(indicatorX - 5.dp.toPx(), 1.dp.toPx())
                lineTo(indicatorX + 5.dp.toPx(), 1.dp.toPx())
                lineTo(indicatorX, 6.dp.toPx())
                close()
            }
            drawPath(tri, indicatorColor)
            drawLine(indicatorColor, Offset(indicatorX, 8.dp.toPx()), Offset(indicatorX, 26.dp.toPx()), 2.dp.toPx())
        }
        Row(Modifier.fillMaxWidth().padding(horizontal = 6.dp), horizontalArrangement = Arrangement.SpaceBetween) {
            listOf("-2", "-1", "0", "+1", "+2").forEach {
                Text(it, color = colorOf(0x9A9C9F), fontSize = 7.sp, fontFamily = mono)
            }
        }
    }
}

@Composable
private fun PhysicalApertureSelector(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val selected = vm.settings.physicalAperture
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(6.dp))
            .background(colorOf(0x0E0F11))
            .border(1.dp, colorOf(0x2E3034), RoundedCornerShape(6.dp))
            .padding(horizontal = 6.dp, vertical = 3.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(3.dp)
    ) {
        Text("PHYS", color = if (selected == PhysicalAperture.AUTO) p.textDim else p.leicaRed, fontSize = 7.sp, fontWeight = FontWeight.Black, fontFamily = mono)
        PhysicalAperture.entries.forEach { item ->
            val isSel = selected == item
            Text(
                item.shortTitle,
                color = if (isSel) p.bodyBlack else p.lcdBright,
                fontSize = 7.5.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                textAlign = TextAlign.Center,
                maxLines = 1,
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (isSel) p.amber else colorOf(0x1B1C1F))
                    .border(0.8.dp, if (isSel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(4.dp))
                    .clickable {
                        vm.updateSettings { it.copy(physicalAperture = item) }
                        vm.playDialClick()
                    }
                    .padding(vertical = 4.dp)
            )
        }
    }
}

@Composable
private fun ApertureSelector(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val selected = vm.settings.apertureBlur
    Row(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(6.dp))
            .background(colorOf(0x0E0F11))
            .border(1.dp, colorOf(0x2E3034), RoundedCornerShape(6.dp))
            .padding(horizontal = 6.dp, vertical = 3.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(3.dp)
    ) {
        Text("SIM", color = if (selected == ApertureBlur.OFF) p.textDim else p.amber, fontSize = 7.sp, fontWeight = FontWeight.Black, fontFamily = mono)
        ApertureBlur.entries.forEach { item ->
            val isSel = selected == item
            Text(
                item.shortTitle,
                color = if (isSel) p.bodyBlack else p.lcdBright,
                fontSize = 7.5.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                textAlign = TextAlign.Center,
                maxLines = 1,
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(4.dp))
                    .background(if (isSel) p.amber else colorOf(0x1B1C1F))
                    .border(0.8.dp, if (isSel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(4.dp))
                    .clickable {
                        vm.updateSettings { it.copy(apertureBlur = item) }
                        vm.playDialClick()
                    }
                    .padding(vertical = 4.dp)
            )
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
                    .border(0.8.dp, colorOf(0x2E3034), RoundedCornerShape(4.dp))
                    .clickable { vm.updateSettings { it.copy(exposureMode = ExposureControlMode.MANUAL) } }
                    .padding(horizontal = 6.dp, vertical = 5.dp)
            )
        }

        // 해상도
        Column(
            Modifier
                .clip(RoundedCornerShape(4.dp))
                .background(colorOf(0x1B1C1F))
                .border(0.8.dp, colorOf(0x2E3034), RoundedCornerShape(4.dp))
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
    }
}

@Composable
private fun StepperChip(title: String, value: String, onDecrement: () -> Unit, onIncrement: () -> Unit) {
    val p = LocalRetroPalette.current
    Row(
        Modifier
            .clip(RoundedCornerShape(4.dp))
            .background(colorOf(0x1B1C1F))
            .border(0.8.dp, colorOf(0x2E3034), RoundedCornerShape(4.dp))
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
        horizontalArrangement = Arrangement.spacedBy(6.dp),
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
    val gradient = if (selected) listOf(colorOf(0xA9A9A5), colorOf(0x6F6F6C)) else listOf(colorOf(0xE6E6E1), colorOf(0xA9A9A4))
    Column(
        Modifier
            .clip(RoundedCornerShape(6.dp))
            .background(Brush.verticalGradient(gradient))
            .border(if (selected) 2.dp else 1.dp, if (selected) accent else Color.Black.copy(alpha = 0.3f), RoundedCornerShape(6.dp))
            .clickable { onClick() }
            .padding(horizontal = 10.dp, vertical = 5.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(title, color = if (selected) p.paperWhite else colorOf(0x1B1C1E), fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
        Text(caption, color = if (selected) p.paperWhite.copy(alpha = 0.88f) else colorOf(0x3B3D40), fontSize = 7.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

@Composable
private fun ShutterRow(vm: CameraViewModel, isLandscape: Boolean, view: View) {
    val p = LocalRetroPalette.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        // 필름 롤 썸네일
        Box(
            Modifier
                .size(46.dp)
                .clip(RoundedCornerShape(5.dp))
                .background(colorOf(0x1A1B1D))
                .border(1.5.dp, colorOf(0xB9B9B4), RoundedCornerShape(5.dp))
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
        Spacer(Modifier.weight(1f))
        ShutterButton(vm, view)
        Spacer(Modifier.weight(1f))
        Row(horizontalArrangement = Arrangement.spacedBy(if (isLandscape) 6.dp else 10.dp), verticalAlignment = Alignment.CenterVertically) {
            RoundDeckButton("▤", "GALLERY", p.amber, compact = isLandscape) { vm.activeSheet = AppSheet.Gallery }
            RoundDeckButton("⟲", if (vm.settings.cameraPosition == CameraPosition.BACK) "FRONT" else "BACK", p.leicaRed, compact = isLandscape) {
                val next = if (vm.settings.cameraPosition == CameraPosition.BACK) CameraPosition.FRONT else CameraPosition.BACK
                vm.clearFocusPoint()
                vm.updateSettings { it.copy(cameraPosition = next, torch = if (next == CameraPosition.FRONT) TorchSetting.OFF else it.torch) }
                vm.playDialClickWithHaptic(view)
            }
        }
    }
}

@Composable
private fun RoundDeckButton(icon: String, caption: String, accent: Color, compact: Boolean, onClick: () -> Unit) {
    val p = LocalRetroPalette.current
    val size = if (compact) 34.dp else 38.dp
    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.clickable { onClick() }) {
        Box(
            Modifier
                .size(size)
                .clip(CircleShape)
                .background(Brush.linearGradient(listOf(colorOf(0x3A3C40), colorOf(0x17181A))))
                .border(1.5.dp, accent.copy(alpha = 0.75f), CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Text(icon, color = p.paperWhite, fontSize = if (compact) 12.sp else 14.sp, fontWeight = FontWeight.Bold)
        }
        Text(caption, color = p.textDim, fontSize = 6.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1)
    }
}

@Composable
private fun ShutterButton(vm: CameraViewModel, view: View) {
    val p = LocalRetroPalette.current
    val settings = vm.settings
    val isVideoMode = settings.captureMode == CaptureMode.VIDEO
    val isRecording = vm.isRecording
    val counting = vm.countdownRemaining != null
    val busy = vm.isProcessing || vm.isProcessingVideo

    Canvas(
        Modifier
            .size(78.dp)
            .clickable { vm.shutterTapped(view) }
    ) {
        val c = Offset(size.width / 2f, size.height / 2f)
        val silver = Brush.linearGradient(
            listOf(colorOf(0xEDEDE8), colorOf(0x8B8B86), colorOf(0xD5D5D0)),
            start = Offset(0f, 0f), end = Offset(size.width, size.height)
        )
        val dark = Brush.verticalGradient(listOf(colorOf(0x2C2D30), colorOf(0x0A0A0B)))
        val innerSilver = Brush.linearGradient(
            listOf(colorOf(0xF4F4EF), colorOf(0x9C9C97), colorOf(0xD8D8D2)),
            start = Offset(0f, 0f), end = Offset(size.width, size.height)
        )
        drawCircle(silver, size.width * 0.5f, c)
        if (p.theme.usesRedRingAccent) {
            drawCircle(p.amber, size.width * 0.474f, c, style = Stroke(3.dp.toPx()))
        }
        drawCircle(dark, size.width * 0.423f, c)
        drawCircle(innerSilver, size.width * 0.346f, c)
        if (isVideoMode) {
            val red = colorOf(0xFF3B30)
            drawCircle(red.copy(alpha = 0.9f), size.width * 0.218f, c, style = Stroke(2.5.dp.toPx()))
            if (isRecording) {
                drawRoundRect(red, topLeft = Offset(c.x - 11.dp.toPx(), c.y - 11.dp.toPx()), size = Size(22.dp.toPx(), 22.dp.toPx()), cornerRadius = androidx.compose.ui.geometry.CornerRadius(5.dp.toPx()))
            } else {
                drawCircle(red, size.width * 0.141f, c)
            }
        } else {
            drawCircle(p.leicaRed.copy(alpha = 0.9f), size.width * 0.192f, c, style = Stroke(2.5.dp.toPx()))
            if (counting) {
                drawCircle(p.amber, size.width * 0.192f, c, style = Stroke(2.5.dp.toPx()))
            }
            drawCircle(p.leicaRed, 4.dp.toPx(), Offset(c.x + size.width * 0.30f, c.y - size.width * 0.30f))
        }
        if (busy) {
            drawArc(p.bodyBlack, 0f, 270f, false, topLeft = Offset(c.x - 12.dp.toPx(), c.y - 12.dp.toPx()), size = Size(24.dp.toPx(), 24.dp.toPx()), style = Stroke(2.5.dp.toPx()))
        }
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
