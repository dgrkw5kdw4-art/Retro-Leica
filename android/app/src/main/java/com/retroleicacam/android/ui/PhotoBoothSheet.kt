package com.retroleicacam.android.ui

import android.graphics.Bitmap
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.PhotoBoothFrameStyle
import com.retroleicacam.android.core.PhotoBoothLayoutMode
import com.retroleicacam.android.core.PhotoBoothMetadata
import com.retroleicacam.android.core.StampFormatter
import com.retroleicacam.android.imaging.OverlayRenderer
import com.retroleicacam.android.imaging.RetroFilterEngine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Date

@Composable
fun PhotoBoothSheet(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var selectedImages by remember { mutableStateOf(listOfNotNull(vm.pendingBoothImage)) }
    var selectionVersion by remember { mutableStateOf(0) }
    var sourceAlbum by remember { mutableStateOf(true) }
    var boothLook by remember { mutableStateOf(vm.pendingBoothLook ?: vm.settings.resolvedFilmLook) }
    var intensity by remember { mutableStateOf(100f) }
    var layoutMode by remember { mutableStateOf(PhotoBoothLayoutMode.GRID_2X2) }
    var frameStyle by remember { mutableStateOf(PhotoBoothFrameStyle.WHITE) }
    var caption by remember { mutableStateOf("") }
    var stampTimeEnabled by remember { mutableStateOf(vm.settings.timeStampEnabled) }
    var stampLocationEnabled by remember { mutableStateOf(vm.settings.locationStampEnabled) }
    var previewBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var isRendering by remember { mutableStateOf(false) }
    var isSaving by remember { mutableStateOf(false) }
    var didSave by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.PickMultipleVisualMedia(4)) { uris: List<Uri> ->
        if (uris.isNotEmpty()) {
            scope.launch {
                val loaded = withContext(Dispatchers.IO) {
                    uris.take(4).mapNotNull { uri ->
                        runCatching {
                            val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                            bytes?.let { CameraViewModel.decodeWithOrientation(it) }
                        }.getOrNull()
                    }
                }
                if (loaded.isNotEmpty()) {
                    selectedImages = (selectedImages + loaded).take(4)
                    selectionVersion++
                    didSave = false
                }
            }
        }
    }

    val rollItems = remember(vm.filmRollVersion) { vm.filmRollItems(false).filter { it.kind == com.retroleicacam.android.core.FilmRollMediaKind.PHOTO } }

    LaunchedEffect(selectionVersion, boothLook, intensity, layoutMode, frameStyle, caption, stampTimeEnabled, stampLocationEnabled) {
        if (selectedImages.size < 4) {
            previewBitmap = null
            return@LaunchedEffect
        }
        isRendering = true
        delay(120)
        val images = selectedImages
        val look = boothLook
        val mode = layoutMode
        val style = frameStyle
        val cap = caption
        val calendar = DateStampFormatter.defaultCalendar()
        val now = Date()
        val stampLine = StampFormatter.line(now, calendar, vm.settings.locationLabel, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
        val grain = vm.settings.ccdGrainStrength
        val vignette = vm.settings.ccdVignetteStrength
        val rendered = withContext(Dispatchers.Default) {
            runCatching {
                val edited = images.map {
                    RetroFilterEngine.renderEdited(it, look, intensity / 100.0, grain, vignette, 0.0, maxDimension = 900)
                }
                val meta = PhotoBoothMetadata.make(now, cap, look, calendar, stampLine)
                OverlayRenderer.composePhotoBooth(edited, mode, style, meta, cellWidth = 540, cellHeight = 675)
            }.getOrNull()
        }
        previewBitmap = rendered
        isRendering = false
        if (rendered == null) errorMessage = "미리보기 합성에 실패했습니다."
    }

    FullScreenSheet(onDismiss = { vm.closeSheet() }) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(14.dp)) {
            SheetTopBar(
                "4-CUT PHOTO BOOTH",
                onClose = { vm.closeSheet() },
                actionText = "비우기",
                actionEnabled = selectedImages.isNotEmpty(),
                onAction = { selectedImages = emptyList(); selectionVersion++; didSave = false }
            )
            Spacer(Modifier.height(8.dp))

            // 네 컷 슬롯
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("네 컷 선택", color = p.textDim, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
                Spacer(Modifier.weight(1f))
                Text("${selectedImages.size} / 4", color = if (selectedImages.size == 4) p.amber else p.textDim, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
            }
            Spacer(Modifier.height(5.dp))
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                for (index in 0 until 4) {
                    Box(
                        Modifier
                            .weight(1f)
                            .height(88.dp)
                            .clip(RoundedCornerShape(6.dp))
                            .background(colorOf(0x1B1C1F))
                            .border(1.dp, if (index < selectedImages.size) p.amber.copy(alpha = 0.55f) else colorOf(0x33353A), RoundedCornerShape(6.dp))
                    ) {
                        if (index < selectedImages.size) {
                            Image(
                                bitmap = selectedImages[index].asImageBitmap(),
                                contentDescription = "slot $index",
                                contentScale = ContentScale.Crop,
                                modifier = Modifier.fillMaxSize()
                            )
                            Box(
                                Modifier
                                    .align(Alignment.TopEnd)
                                    .padding(3.dp)
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(Color.Black.copy(alpha = 0.65f))
                                    .clickable {
                                        selectedImages = selectedImages.toMutableList().also { it.removeAt(index) }
                                        selectionVersion++
                                        didSave = false
                                    }
                                    .padding(horizontal = 5.dp, vertical = 1.dp)
                            ) { Text("✕", color = Color.White, fontSize = 10.sp, fontWeight = FontWeight.Bold) }
                        } else {
                            Text("${index + 1}", color = colorOf(0x44464B), fontSize = 20.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.align(Alignment.Center))
                        }
                    }
                }
            }
            Spacer(Modifier.height(8.dp))

            // 소스 선택
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                SourceChip("앨범에서 4장 고르기", sourceAlbum, Modifier.weight(1f)) {
                    sourceAlbum = true
                    picker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
                }
                SourceChip("필름 롤에서 고르기", !sourceAlbum, Modifier.weight(1f)) { sourceAlbum = false }
            }
            if (!sourceAlbum) {
                Spacer(Modifier.height(6.dp))
                if (rollItems.isEmpty()) {
                    Text("필름 롤이 비어 있습니다.", color = p.textDim, fontSize = 10.sp)
                } else {
                    Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                        rollItems.forEach { item ->
                            val thumb by produceState<Bitmap?>(null, item.id, vm.filmRollVersion) {
                                value = withContext(Dispatchers.IO) { vm.loadThumbnail(item) }
                            }
                            Box(
                                Modifier
                                    .width(72.dp)
                                    .aspectRatio(1f)
                                    .clip(RoundedCornerShape(5.dp))
                                    .background(p.panel)
                                    .border(0.8.dp, p.amber.copy(alpha = 0.4f), RoundedCornerShape(5.dp))
                                    .clickable(enabled = selectedImages.size < 4) {
                                        val bmp = thumb
                                        if (bmp != null && selectedImages.size < 4) {
                                            selectedImages = selectedImages + bmp
                                            selectionVersion++
                                            didSave = false
                                        }
                                    }
                            ) {
                                thumb?.let {
                                    Image(it.asImageBitmap(), null, contentScale = ContentScale.Crop, modifier = Modifier.fillMaxSize())
                                }
                                Text(item.filterName, color = p.lcdBright, fontSize = 6.5.sp, fontFamily = mono, maxLines = 1, modifier = Modifier.align(Alignment.BottomCenter).background(Color.Black.copy(alpha = 0.55f)).padding(horizontal = 2.dp))
                            }
                        }
                    }
                }
            }
            Spacer(Modifier.height(10.dp))

            // 레이아웃 · 프레임 스타일
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                PhotoBoothLayoutMode.entries.forEach { mode ->
                    val sel = layoutMode == mode
                    Text(
                        mode.displayTitle,
                        color = if (sel) p.bodyBlack else p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (sel) p.amber else p.panel)
                            .border(0.8.dp, if (sel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(6.dp))
                            .clickable { layoutMode = mode; didSave = false }
                            .padding(vertical = 7.dp)
                    )
                }
                PhotoBoothFrameStyle.entries.forEach { style ->
                    val sel = frameStyle == style
                    Text(
                        style.displayTitle,
                        color = if (sel) p.bodyBlack else p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(if (sel) p.amber else p.panel)
                            .border(0.8.dp, if (sel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(6.dp))
                            .clickable { frameStyle = style; didSave = false }
                            .padding(vertical = 7.dp)
                    )
                }
            }
            Spacer(Modifier.height(8.dp))

            FilterIntensitySlider(intensity) { intensity = it; didSave = false }
            Spacer(Modifier.height(8.dp))
            Text("FILM LOOK · ${boothLook.brandLabel} · ${boothLook.captionText}", color = p.textDim, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
            Spacer(Modifier.height(4.dp))
            FilmLookChipStrip(boothLook) { boothLook = it; didSave = false }
            Spacer(Modifier.height(8.dp))

            // 문구 · 각인 옵션
            Column(
                Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(colorOf(0x121316))
                    .border(0.8.dp, p.amber.copy(alpha = 0.25f), RoundedCornerShape(8.dp))
                    .padding(10.dp)
            ) {
                OutlinedTextField(
                    value = caption,
                    onValueChange = { caption = it; didSave = false },
                    placeholder = { Text("하단 문구 (선택) — 예: 2026 겨울, 부산", fontSize = 10.sp, color = p.textDim) },
                    singleLine = true,
                    textStyle = androidx.compose.ui.text.TextStyle(color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.SemiBold),
                    colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = p.amber, unfocusedBorderColor = p.amber.copy(alpha = 0.3f), cursorColor = p.amber),
                    modifier = Modifier.fillMaxWidth().height(52.dp)
                )
                Spacer(Modifier.height(4.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("시간/날짜 각인", color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = mono, modifier = Modifier.weight(1f))
                    androidx.compose.material3.Switch(
                        checked = stampTimeEnabled, onCheckedChange = { stampTimeEnabled = it; didSave = false },
                        colors = androidx.compose.material3.SwitchDefaults.colors(checkedThumbColor = p.bodyBlack, checkedTrackColor = p.amber, uncheckedThumbColor = p.textDim, uncheckedTrackColor = p.panel)
                    )
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("장소 각인", color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = mono, modifier = Modifier.weight(1f))
                    androidx.compose.material3.Switch(
                        checked = stampLocationEnabled, onCheckedChange = { stampLocationEnabled = it; didSave = false },
                        colors = androidx.compose.material3.SwitchDefaults.colors(checkedThumbColor = p.bodyBlack, checkedTrackColor = p.amber, uncheckedThumbColor = p.textDim, uncheckedTrackColor = p.panel)
                    )
                }
                val sample = StampFormatter.line(Date(), DateStampFormatter.defaultCalendar(), vm.settings.locationLabel, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
                Text("하단 각인: ${sample.ifEmpty { "없음 (옵션 꺼짐)" }}", color = if (sample.isEmpty()) p.textDim else p.amber, fontSize = 8.5.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono)
            }
            Spacer(Modifier.height(10.dp))

            // 미리보기
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                when {
                    previewBitmap != null -> Image(
                        bitmap = previewBitmap!!.asImageBitmap(),
                        contentDescription = "booth preview",
                        contentScale = ContentScale.Fit,
                        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(6.dp)).border(1.dp, colorOf(0x2B2C30), RoundedCornerShape(6.dp))
                    )
                    selectedImages.size < 4 -> Text(
                        "네 컷을 모두 고르면 4컷 레이아웃 미리보기가 표시됩니다. (${selectedImages.size}/4)",
                        color = p.textDim, fontSize = 10.5.sp, textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().padding(vertical = 30.dp)
                    )
                    isRendering -> Text("미리보기 합성 중…", color = p.textDim, fontSize = 11.sp, fontFamily = mono, modifier = Modifier.padding(vertical = 30.dp))
                }
            }
            Spacer(Modifier.height(10.dp))

            // 저장
            val ready = selectedImages.size == 4
            Text(
                when {
                    didSave -> "✓ 사진첩에 저장됨"
                    isSaving -> "저장 중…"
                    else -> "▣  사진첩에 저장"
                },
                color = p.paperWhite, fontSize = 13.sp, fontWeight = FontWeight.Bold, fontFamily = mono, textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(if (didSave) colorOf(0x2E5B34) else if (ready) p.leicaRed else p.panel)
                    .clickable(enabled = ready && !didSave && !isSaving) {
                        scope.launch {
                            isSaving = true
                            errorMessage = null
                            val images = selectedImages
                            val look = boothLook
                            val mode = layoutMode
                            val style = frameStyle
                            val cap = caption
                            val calendar = DateStampFormatter.defaultCalendar()
                            val now = Date()
                            val stampLine = StampFormatter.line(now, calendar, vm.settings.locationLabel, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
                            val finalBitmap = withContext(Dispatchers.Default) {
                                runCatching {
                                    val edited = images.map {
                                        RetroFilterEngine.renderEdited(it, look, intensity / 100.0, vm.settings.ccdGrainStrength, vm.settings.ccdVignetteStrength, 0.0, maxDimension = 1350)
                                    }
                                    val meta = PhotoBoothMetadata.make(now, cap, look, calendar, stampLine)
                                    OverlayRenderer.composePhotoBooth(edited, mode, style, meta, cellWidth = 1080, cellHeight = 1350)
                                }.getOrNull()
                            }
                            val ok = if (finalBitmap != null) vm.saveBitmapToGallery(finalBitmap) else false
                            isSaving = false
                            if (ok) { didSave = true; vm.setStatus("4컷 사진첩에 저장됨", 2.0) } else errorMessage = "4컷 이미지를 합성·저장하지 못했습니다."
                        }
                    }
                    .padding(vertical = 13.dp)
            )
            errorMessage?.let {
                Spacer(Modifier.height(8.dp))
                Text(it, color = colorOf(0xFF7A6E), fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            }
            Spacer(Modifier.height(20.dp))
        }
    }
}

@Composable
private fun SourceChip(label: String, selected: Boolean, modifier: Modifier = Modifier, onClick: () -> Unit) {
    val p = LocalRetroPalette.current
    Text(
        label,
        color = if (selected) p.bodyBlack else p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
        modifier = modifier
            .clip(RoundedCornerShape(6.dp))
            .background(if (selected) p.amber else p.panel)
            .border(0.8.dp, if (selected) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(6.dp))
            .clickable { onClick() }
            .padding(vertical = 8.dp)
    )
}
