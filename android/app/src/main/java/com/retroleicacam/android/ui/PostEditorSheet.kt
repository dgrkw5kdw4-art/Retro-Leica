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
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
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
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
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
import com.retroleicacam.android.camera.PhotoMetadataLoader
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.GalleryPrintFrameStyle
import com.retroleicacam.android.core.GalleryPrintMetadata
import com.retroleicacam.android.core.ManualExposure
import com.retroleicacam.android.core.PhotoEXIFMetadata
import com.retroleicacam.android.core.PolaroidFrameMetadata
import com.retroleicacam.android.core.StampFormatter
import com.retroleicacam.android.imaging.OverlayRenderer
import com.retroleicacam.android.imaging.RetroFilterEngine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Calendar
import java.util.Date
import java.util.Locale

@Composable
fun PostEditorSheet(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var sourceBitmap by remember { mutableStateOf<Bitmap?>(vm.pendingPostImage) }
    var sourceVersion by remember { mutableStateOf(0) }
    var selectedLook by remember { mutableStateOf(vm.pendingPostLook ?: vm.settings.resolvedFilmLook) }
    var intensity by remember { mutableStateOf(100f) }
    var frameEnabled by remember { mutableStateOf(true) }
    var frameStyle by remember { mutableStateOf(GalleryPrintFrameStyle.WHITE) }
    var caption by remember { mutableStateOf("") }
    var focalField by remember { mutableStateOf("") }
    var apertureField by remember { mutableStateOf("") }
    var shutterField by remember { mutableStateOf("") }
    var isoField by remember { mutableStateOf("") }
    var captureDateMillis by remember { mutableStateOf<Long?>(null) }
    var locationField by remember { mutableStateOf("") }
    var locationLoading by remember { mutableStateOf(false) }
    var stampTimeEnabled by remember { mutableStateOf(vm.settings.timeStampEnabled) }
    var stampLocationEnabled by remember { mutableStateOf(vm.settings.locationStampEnabled) }
    var previewBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var isRendering by remember { mutableStateOf(false) }
    var isSaving by remember { mutableStateOf(false) }
    var didSave by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }
    var isLoadingSource by remember { mutableStateOf(false) }

    fun applyLoaded(bmp: Bitmap, exif: PhotoEXIFMetadata, lat: Double?, lon: Double?) {
        sourceBitmap = bmp
        sourceVersion++
        focalField = exif.focalLengthMM?.let { v ->
            if (kotlin.math.abs(v - v.toInt()) < 0.05) "${v.toInt()}" else String.format(Locale.US, "%.1f", v)
        } ?: ""
        apertureField = exif.aperture?.let { v -> PhotoEXIFMetadata(aperture = v).apertureText?.replace("f/", "") ?: "" } ?: ""
        shutterField = exif.exposureSeconds?.let { s -> ManualExposure.shutterLabel(s).replace("s", "") } ?: ""
        isoField = exif.iso?.toString() ?: ""
        captureDateMillis = exif.captureDate?.time
        if (lat != null && lon != null) {
            locationLoading = true
            vm.locationProvider.resolvePlaceAsync(lat, lon) { label ->
                locationLoading = false
                if (label != null) locationField = label
            }
        }
        didSave = false
        errorMessage = null
        isLoadingSource = false
    }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        if (uri != null) {
            scope.launch {
                isLoadingSource = true
                errorMessage = null
                didSave = false
                val loaded = withContext(Dispatchers.IO) {
                    runCatching {
                        val bytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                        val bmp = bytes?.let { CameraViewModel.decodeWithOrientation(it) }
                        val info = PhotoMetadataLoader.load(context, uri)
                        bmp to info
                    }.getOrNull()
                }
                val bmp = loaded?.first
                if (bmp == null) {
                    isLoadingSource = false
                    errorMessage = "사진을 불러오지 못했습니다."
                } else {
                    val info = loaded.second
                    applyLoaded(bmp, info.metadata, info.latitude, info.longitude)
                }
            }
        }
    }

    LaunchedEffect(sourceVersion, selectedLook, intensity, frameEnabled, frameStyle, caption,
        focalField, apertureField, shutterField, isoField, captureDateMillis, locationField,
        stampTimeEnabled, stampLocationEnabled) {
        val src = sourceBitmap ?: return@LaunchedEffect
        isRendering = true
        delay(120)
        val exif = PhotoEXIFMetadata(
            focalLengthMM = PhotoEXIFMetadata.parseFocalLength(focalField),
            aperture = PhotoEXIFMetadata.parseAperture(apertureField),
            exposureSeconds = PhotoEXIFMetadata.parseShutter(shutterField),
            iso = PhotoEXIFMetadata.parseISO(isoField),
            captureDate = captureDateMillis?.let { Date(it) },
            locationName = StampFormatter.normalizePlace(locationField)
        )
        val calendar = DateStampFormatter.defaultCalendar()
        val date = captureDateMillis?.let { Date(it) } ?: Date()
        val stampLine = StampFormatter.line(date, calendar, locationField, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
        val look = selectedLook
        val style = frameStyle
        val cap = caption
        val grain = vm.settings.ccdGrainStrength
        val vignette = vm.settings.ccdVignetteStrength
        val rendered = withContext(Dispatchers.Default) {
            runCatching {
                val edited = RetroFilterEngine.renderEdited(
                    image = src,
                    look = look,
                    intensity = intensity / 100.0,
                    grainStrength = grain,
                    vignetteStrength = vignette,
                    exposureEV = 0.0,
                    maxDimension = 1400
                )
                if (!frameEnabled) edited
                else if (look.isInstantFilm) {
                    OverlayRenderer.composePolaroidFrame(
                        edited,
                        PolaroidFrameMetadata.make(caption = cap, date = date, calendar = calendar, stampLine = stampLine)
                    )
                } else {
                    OverlayRenderer.composeGalleryPrint(
                        edited,
                        GalleryPrintMetadata.make(exif, look, cap, date, calendar, stampLine),
                        style
                    )
                }
            }.getOrNull()
        }
        previewBitmap = rendered
        isRendering = false
        if (rendered == null) errorMessage = "미리보기 렌더링에 실패했습니다."
    }

    FullScreenSheet(onDismiss = { vm.closeSheet() }) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(14.dp)) {
            SheetTopBar("POST EDITOR", onClose = { vm.closeSheet() })
            Spacer(Modifier.height(10.dp))

            // 사진 불러오기
            Text(
                if (sourceBitmap == null) "▣  사진첩에서 사진 불러오기" else "▣  다른 사진 고르기",
                color = p.bodyBlack, fontSize = 12.sp, fontWeight = FontWeight.Bold, fontFamily = mono, textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(8.dp))
                    .background(p.amber)
                    .clickable { picker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) }
                    .padding(vertical = 12.dp)
            )
            Spacer(Modifier.height(10.dp))

            if (isLoadingSource) {
                Text("사진과 EXIF 정보를 읽는 중…", color = p.textDim, fontSize = 11.sp, fontFamily = mono, modifier = Modifier.fillMaxWidth().padding(vertical = 30.dp), textAlign = TextAlign.Center)
            } else if (sourceBitmap != null) {
                // 미리보기
                Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                    val prev = previewBitmap
                    if (prev != null) {
                        Image(
                            bitmap = prev.asImageBitmap(),
                            contentDescription = "post editor preview",
                            contentScale = ContentScale.Fit,
                            modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(6.dp)).border(1.dp, colorOf(0x2B2C30), RoundedCornerShape(6.dp))
                        )
                    } else {
                        Text(
                            if (isRendering) "미리보기 렌더링 중…" else "사진을 고르면 미리보기가 표시됩니다",
                            color = p.textDim, fontSize = 11.sp, fontFamily = mono, modifier = Modifier.fillMaxWidth().padding(vertical = 50.dp), textAlign = TextAlign.Center
                        )
                    }
                }
                Spacer(Modifier.height(8.dp))
                FilterIntensitySlider(intensity) { intensity = it }
                Spacer(Modifier.height(8.dp))

                // 필름 룩 선택
                Text("FILM LOOK · ${selectedLook.brandLabel} · ${selectedLook.captionText}", color = p.textDim, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                Spacer(Modifier.height(4.dp))
                FilmLookChipStrip(selectedLook) { selectedLook = it; didSave = false }
                Spacer(Modifier.height(10.dp))

                // EXIF 촬영 스펙
                val exifNow = PhotoEXIFMetadata(
                    focalLengthMM = PhotoEXIFMetadata.parseFocalLength(focalField),
                    aperture = PhotoEXIFMetadata.parseAperture(apertureField),
                    exposureSeconds = PhotoEXIFMetadata.parseShutter(shutterField),
                    iso = PhotoEXIFMetadata.parseISO(isoField)
                )
                SectionCard {
                    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                        Text("EXIF 촬영 스펙", color = p.textDim, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
                        Spacer(Modifier.weight(1f))
                        Text(exifNow.specLine.ifEmpty { "직접 입력" }, color = p.amber, fontSize = 8.5.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
                    }
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        ExifField("초점거리 (mm)", "예: 50", focalField, Modifier.weight(1f)) { focalField = it }
                        ExifField("조리개 (f/)", "예: 1.8", apertureField, Modifier.weight(1f)) { apertureField = it }
                    }
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        ExifField("셔터 (예: 1/125)", "예: 1/125", shutterField, Modifier.weight(1f)) { shutterField = it }
                        ExifField("ISO", "예: 400", isoField, Modifier.weight(1f)) { isoField = it }
                    }
                    Spacer(Modifier.height(6.dp))
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        val date = captureDateMillis?.let { Date(it) }
                        Text(
                            if (date != null) "촬영일 ${DateStampFormatter.leicaDateText(date, DateStampFormatter.defaultCalendar())}"
                            else "촬영일 없음",
                            color = if (date != null) p.lcdBright else p.textDim, fontSize = 10.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono
                        )
                        Spacer(Modifier.weight(1f))
                        Text(
                            if (date != null) "오늘로 변경" else "오늘 날짜로 넣기",
                            color = p.amber, fontSize = 9.sp, fontWeight = FontWeight.Bold, fontFamily = mono,
                            modifier = Modifier.clip(RoundedCornerShape(5.dp)).background(p.panel).clickable { captureDateMillis = System.currentTimeMillis() }.padding(horizontal = 8.dp, vertical = 5.dp)
                        )
                    }
                    Spacer(Modifier.height(6.dp))
                    // 장소 — EXIF GPS로 자동 조회되며 직접 수정 가능
                    OutlinedTextField(
                        value = locationField,
                        onValueChange = { locationField = it; didSave = false },
                        label = { Text(if (locationLoading) "장소 (GPS 위치 확인 중…)" else "장소 (예: 부산 광안리)", fontSize = 9.sp) },
                        singleLine = true,
                        textStyle = androidx.compose.ui.text.TextStyle(color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedBorderColor = p.amber, unfocusedBorderColor = p.amber.copy(alpha = 0.3f),
                            focusedLabelColor = p.amber, unfocusedLabelColor = p.textDim, cursorColor = p.amber
                        ),
                        modifier = Modifier.fillMaxWidth().height(52.dp)
                    )
                    Spacer(Modifier.height(4.dp))
                    Text("사진 EXIF에 GPS 좌표가 있으면 지역명을 자동으로 읽어오고, 직접 고쳐도 됩니다.", color = p.textDim, fontSize = 8.5.sp)
                }
                Spacer(Modifier.height(8.dp))

                // 프레임 · 각인 옵션
                SectionCard {
                    ToggleRow("라이카 갤러리 인화 프레임", frameEnabled) { frameEnabled = it; didSave = false }
                    if (frameEnabled) {
                        Spacer(Modifier.height(6.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            GalleryPrintFrameStyle.entries.forEach { style ->
                                val sel = frameStyle == style
                                Row(
                                    Modifier
                                        .weight(1f)
                                        .clip(RoundedCornerShape(6.dp))
                                        .background(if (sel) p.amber else p.panel)
                                        .border(0.8.dp, if (sel) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(6.dp))
                                        .clickable { frameStyle = style; didSave = false }
                                        .padding(horizontal = 8.dp, vertical = 7.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Box(Modifier.clip(RoundedCornerShape(2.dp)).background(colorOf(style.backgroundHex)).border(0.6.dp, p.amber.copy(alpha = 0.5f), RoundedCornerShape(2.dp)).padding(6.dp))
                                    Spacer(Modifier.width(5.dp))
                                    Text(style.displayTitle, color = if (sel) p.bodyBlack else p.lcdBright, fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                                }
                            }
                        }
                        Spacer(Modifier.height(6.dp))
                    }
                    // 시간/날짜 · 장소 각인 옵션
                    ToggleRow("시간/날짜 각인 (2026.12.18 22:35)", stampTimeEnabled) { stampTimeEnabled = it; didSave = false }
                    ToggleRow("장소 각인 (예: 부산 광안리)", stampLocationEnabled) { stampLocationEnabled = it; didSave = false }
                    Spacer(Modifier.height(4.dp))
                    val sampleDate = captureDateMillis?.let { Date(it) } ?: Date()
                    val sampleStamp = StampFormatter.line(sampleDate, DateStampFormatter.defaultCalendar(), locationField, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
                    Text(
                        "하단 각인 미리보기: ${sampleStamp.ifEmpty { "없음 (옵션 꺼짐)" }}",
                        color = if (sampleStamp.isEmpty()) p.textDim else p.amber, fontSize = 8.5.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono
                    )
                    if (frameEnabled) {
                        Spacer(Modifier.height(6.dp))
                        OutlinedTextField(
                            value = caption,
                            onValueChange = { caption = it; didSave = false },
                            placeholder = { Text("인화 문구 (선택) — 예: 2026 겨울, 부산", fontSize = 10.sp, color = p.textDim) },
                            singleLine = true,
                            textStyle = androidx.compose.ui.text.TextStyle(color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.SemiBold),
                            colors = OutlinedTextFieldDefaults.colors(
                                focusedBorderColor = p.amber, unfocusedBorderColor = p.amber.copy(alpha = 0.3f), cursorColor = p.amber
                            ),
                            modifier = Modifier.fillMaxWidth().height(52.dp)
                        )
                        Spacer(Modifier.height(4.dp))
                        Text(
                            "하단 여백에 LEICA LUX · ${exifNow.specLine.ifEmpty { selectedLook.englishName }} · 날짜${if (caption.isEmpty()) "" else " · 문구"}${if (sampleStamp.isEmpty()) "" else " · $sampleStamp"}가 각인됩니다.",
                            color = p.textDim, fontSize = 8.5.sp
                        )
                    }
                }
                Spacer(Modifier.height(10.dp))

                // 저장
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
                        .background(if (didSave) colorOf(0x2E5B34) else p.leicaRed)
                        .clickable(enabled = !didSave && !isSaving) {
                            val src = sourceBitmap ?: return@clickable
                            scope.launch {
                                isSaving = true
                                errorMessage = null
                                val exif = PhotoEXIFMetadata(
                                    focalLengthMM = PhotoEXIFMetadata.parseFocalLength(focalField),
                                    aperture = PhotoEXIFMetadata.parseAperture(apertureField),
                                    exposureSeconds = PhotoEXIFMetadata.parseShutter(shutterField),
                                    iso = PhotoEXIFMetadata.parseISO(isoField),
                                    captureDate = captureDateMillis?.let { Date(it) },
                                    locationName = StampFormatter.normalizePlace(locationField)
                                )
                                val calendar = DateStampFormatter.defaultCalendar()
                                val date = captureDateMillis?.let { Date(it) } ?: Date()
                                val stampLine = StampFormatter.line(date, calendar, locationField, includeTime = stampTimeEnabled, includeLocation = stampLocationEnabled)
                                val look = selectedLook
                                val finalBitmap = withContext(Dispatchers.Default) {
                                    runCatching {
                                        val edited = RetroFilterEngine.renderEdited(
                                            src, look, intensity / 100.0, vm.settings.ccdGrainStrength, vm.settings.ccdVignetteStrength, 0.0, maxDimension = 3200
                                        )
                                        if (!frameEnabled) edited
                                        else if (look.isInstantFilm) OverlayRenderer.composePolaroidFrame(edited, PolaroidFrameMetadata.make(caption, date, calendar, stampLine))
                                        else OverlayRenderer.composeGalleryPrint(edited, GalleryPrintMetadata.make(exif, look, caption, date, calendar, stampLine), frameStyle)
                                    }.getOrNull()
                                }
                                val ok = if (finalBitmap != null) vm.saveBitmapToGallery(finalBitmap) else false
                                isSaving = false
                                if (ok) { didSave = true; vm.setStatus("사진첩에 저장됨", 2.0) } else errorMessage = "사진첩에 저장하지 못했습니다."
                            }
                        }
                        .padding(vertical = 13.dp)
                )
            } else {
                Text(
                    "사진을 고르면 필름 룩을 0~100% 강도로 입히고\nEXIF 스펙·시간·장소가 적힌 라이카 인화 프레임으로 저장합니다.",
                    color = p.textDim, fontSize = 10.5.sp, textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().padding(vertical = 36.dp)
                )
            }
            errorMessage?.let {
                Spacer(Modifier.height(8.dp))
                Text(it, color = colorOf(0xFF7A6E), fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
            }
            Spacer(Modifier.height(20.dp))
        }
    }
}

@Composable
private fun SectionCard(content: @Composable () -> Unit) {
    val p = LocalRetroPalette.current
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(8.dp))
            .background(colorOf(0x121316))
            .border(0.8.dp, p.amber.copy(alpha = 0.25f), RoundedCornerShape(8.dp))
            .padding(10.dp)
    ) { content() }
}

@Composable
private fun ToggleRow(label: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    val p = LocalRetroPalette.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(label, color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = mono, modifier = Modifier.weight(1f))
        Switch(
            checked = checked,
            onCheckedChange = onChange,
            colors = SwitchDefaults.colors(checkedThumbColor = p.bodyBlack, checkedTrackColor = p.amber, uncheckedThumbColor = p.textDim, uncheckedTrackColor = p.panel)
        )
    }
}

@Composable
private fun ExifField(title: String, placeholder: String, value: String, modifier: Modifier = Modifier, onChange: (String) -> Unit) {
    val p = LocalRetroPalette.current
    Column(modifier) {
        Text(title, color = p.textDim, fontSize = 8.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
        Spacer(Modifier.height(2.dp))
        OutlinedTextField(
            value = value,
            onValueChange = onChange,
            placeholder = { Text(placeholder, fontSize = 10.sp, color = p.textDim) },
            singleLine = true,
            textStyle = androidx.compose.ui.text.TextStyle(color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono),
            colors = OutlinedTextFieldDefaults.colors(
                focusedBorderColor = p.amber, unfocusedBorderColor = p.amber.copy(alpha = 0.3f), cursorColor = p.amber
            ),
            modifier = Modifier.fillMaxWidth().height(50.dp)
        )
    }
}
