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
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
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
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.ProCheatSheetCategory
import com.retroleicacam.android.core.ProGuideCheatSheet
import com.retroleicacam.android.imaging.RetroFilterEngine
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Date


// MARK: - Common components

@Composable
fun FilmLookChipStrip(selection: FilmLook, looks: List<FilmLook> = FilmLook.entries, onSelect: (FilmLook) -> Unit) {
    val p = LocalRetroPalette.current
    Row(
        Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
        horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        looks.forEach { look ->
            val selected = selection == look
            Column(
                Modifier
                    .clip(RoundedCornerShape(6.dp))
                    .background(if (selected) p.amber else p.panel)
                    .border(0.8.dp, if (selected) Color.Transparent else p.amber.copy(alpha = 0.4f), RoundedCornerShape(6.dp))
                    .clickable { onSelect(look) }
                    .padding(horizontal = 8.dp, vertical = 4.dp)
            ) {
                Text(look.brandLabel, color = if (selected) p.bodyBlack.copy(alpha = 0.75f) else p.textDim, fontSize = 6.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, letterSpacing = 0.3.sp)
                Text(look.displayName, color = if (selected) p.bodyBlack else p.lcdBright, fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
            }
        }
    }
}

@Composable
fun FilterIntensitySlider(intensity: Float, onChange: (Float) -> Unit) {
    val p = LocalRetroPalette.current
    Column(
        Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(6.dp))
            .background(colorOf(0x0E0F11))
            .border(0.8.dp, p.amber.copy(alpha = 0.25f), RoundedCornerShape(6.dp))
            .padding(horizontal = 10.dp, vertical = 5.dp)
    ) {
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Text("필터 강도", color = p.textDim, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
            Spacer(Modifier.weight(1f))
            Text("${intensity.toInt()}%", color = p.amber, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
        }
        Slider(
            value = intensity,
            onValueChange = onChange,
            valueRange = 0f..100f,
            steps = 0,
            colors = SliderDefaults.colors(thumbColor = p.amber, activeTrackColor = p.amber, inactiveTrackColor = p.panel)
        )
    }
}

@Composable
fun SheetTopBar(title: String, onClose: () -> Unit, actionText: String? = null, actionEnabled: Boolean = true, onAction: (() -> Unit)? = null) {
    val p = LocalRetroPalette.current
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(title, color = p.lcdBright, fontSize = 14.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.weight(1f))
        if (actionText != null && onAction != null) {
            Text(
                actionText,
                color = if (actionEnabled) p.amber else p.textDim,
                fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono,
                modifier = Modifier.clip(RoundedCornerShape(5.dp)).clickable(enabled = actionEnabled) { onAction() }.padding(horizontal = 8.dp, vertical = 6.dp)
            )
            Spacer(Modifier.width(4.dp))
        }
        Text(
            "닫기",
            color = p.amber, fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono,
            modifier = Modifier.clip(RoundedCornerShape(5.dp)).background(colorOf(0x1B1C1F)).clickable { onClose() }.padding(horizontal = 10.dp, vertical = 6.dp)
        )
    }
}

@Composable
fun FullScreenSheet(onDismiss: () -> Unit, content: @Composable () -> Unit) {
    val p = LocalRetroPalette.current
    Dialog(onDismissRequest = onDismiss, properties = DialogProperties(usePlatformDefaultWidth = false, decorFitsSystemWindows = false)) {
        Box(Modifier.fillMaxSize().background(p.bodyBlack)) { content() }
    }
}

// MARK: - Beginner Cheat Sheet

@Composable
fun CheatSheetDialog(onClose: () -> Unit) {
    val p = LocalRetroPalette.current
    FullScreenSheet(onDismiss = onClose) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("PRO CHEAT SHEET", color = p.lcdBright, fontSize = 14.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                    Text("초보자용 1페이지 촬영 가이드", color = p.amber, fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold)
                }
                Text(
                    "닫기", color = p.amber, fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono,
                    modifier = Modifier.clip(RoundedCornerShape(5.dp)).background(colorOf(0x1B1C1F)).clickable { onClose() }.padding(horizontal = 10.dp, vertical = 6.dp)
                )
            }
            Spacer(Modifier.height(12.dp))
            Text(
                ProGuideCheatSheet.introNote,
                color = p.lcdBright.copy(alpha = 0.9f), fontSize = 11.sp, fontWeight = FontWeight.Medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(6.dp))
                    .background(colorOf(0x16181A))
                    .border(1.dp, p.amber.copy(alpha = 0.45f), RoundedCornerShape(6.dp))
                    .padding(10.dp)
            )
            ProCheatSheetCategory.entries.forEach { category ->
                Spacer(Modifier.height(12.dp))
                Text(category.title, color = p.amber, fontSize = 11.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                Spacer(Modifier.height(5.dp))
                ProGuideCheatSheet.items(category).forEach { item ->
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .padding(bottom = 5.dp)
                            .clip(RoundedCornerShape(6.dp))
                            .background(colorOf(0x131416))
                            .padding(8.dp),
                        verticalAlignment = Alignment.Top
                    ) {
                        Text(item.value, color = p.lcdBright, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.width(62.dp))
                        Column(Modifier.weight(1f)) {
                            Text(item.title, color = p.paperWhite, fontSize = 10.5.sp, fontWeight = FontWeight.Bold)
                            Text(item.explanation, color = p.textDim, fontSize = 10.sp, fontWeight = FontWeight.Medium)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Gallery Import (현재 바디/필터/프레임 설정을 앨범 사진에 입혀 저장)

@Composable
fun GalleryImportSheet(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var sourceBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var previewBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var isRendering by remember { mutableStateOf(false) }
    var isSaving by remember { mutableStateOf(false) }
    var didSave by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri: Uri? ->
        if (uri != null) {
            scope.launch {
                isRendering = true
                errorMessage = null
                didSave = false
                val bytes = withContext(Dispatchers.IO) { runCatching { context.contentResolver.openInputStream(uri)?.use { it.readBytes() } }.getOrNull() }
                val bmp = bytes?.let { CameraViewModel.decodeWithOrientation(it) }
                if (bmp == null) {
                    errorMessage = "사진을 불러오지 못했습니다."
                    isRendering = false
                } else {
                    sourceBitmap = bmp
                    vm.refreshLocation()
                }
            }
        }
    }

    LaunchedEffect(sourceBitmap, vm.settings) {
        val src = sourceBitmap ?: return@LaunchedEffect
        isRendering = true
        delay(80)
        val rendered = withContext(Dispatchers.Default) {
            runCatching {
                RetroFilterEngine.renderStill(
                    image = src,
                    settings = vm.settings,
                    timestamp = Date(),
                    applyOverlays = true,
                    maxDimension = 1400
                )
            }.getOrNull()
        }
        previewBitmap = rendered
        isRendering = false
        if (rendered == null) errorMessage = "미리보기 렌더링에 실패했습니다."
    }

    FullScreenSheet(onDismiss = { vm.closeSheet() }) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(14.dp)) {
            SheetTopBar("GALLERY IMPORT", onClose = { vm.closeSheet() })
            Spacer(Modifier.height(10.dp))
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
            when {
                isRendering && previewBitmap == null -> Text("미리보기 렌더링 중…", color = p.textDim, fontSize = 11.sp, fontFamily = mono, modifier = Modifier.fillMaxWidth().padding(vertical = 40.dp), textAlign = TextAlign.Center)
                previewBitmap != null -> {
                    val prev = previewBitmap!!
                    Image(
                        bitmap = prev.asImageBitmap(),
                        contentDescription = "import preview",
                        contentScale = ContentScale.Fit,
                        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(6.dp)).border(1.dp, colorOf(0x2B2C30), RoundedCornerShape(6.dp))
                    )
                    Spacer(Modifier.height(8.dp))
                    Text(vm.settings.summaryText(), color = p.amber, fontSize = 9.sp, fontFamily = mono, fontWeight = FontWeight.Bold)
                    Spacer(Modifier.height(4.dp))
                    Text("현재 필름 룩 · 프레임 · 각인 옵션(시간/장소)이 그대로 적용됩니다.", color = p.textDim, fontSize = 9.5.sp)
                    Spacer(Modifier.height(12.dp))
                    Text(
                        when {
                            didSave -> "✓ 사진첩에 저장됨"
                            isSaving -> "저장 중…"
                            else -> "사진첩에 저장"
                        },
                        color = p.paperWhite, fontSize = 13.sp, fontWeight = FontWeight.Bold, fontFamily = mono, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(8.dp))
                            .background(if (didSave) colorOf(0x2E5B34) else p.leicaRed)
                            .clickable(enabled = !didSave && !isSaving) {
                                scope.launch {
                                    isSaving = true
                                    val finalBitmap = withContext(Dispatchers.Default) {
                                        runCatching { sourceBitmap?.let { RetroFilterEngine.renderStill(it, vm.settings, Date(), applyOverlays = true, maxDimension = 3200) } }.getOrNull()
                                    }
                                    val ok = if (finalBitmap != null) vm.saveBitmapToGallery(finalBitmap) else false
                                    isSaving = false
                                    if (ok) { didSave = true; vm.setStatus("사진첩에 저장됨", 2.0) }
                                    else errorMessage = "사진첩에 저장하지 못했습니다."
                                }
                            }
                            .padding(vertical = 13.dp)
                    )
                }
                else -> Text(
                    "사진을 고르면 현재 필름 룩과 프레임 설정을 입혀 사진첩에 저장합니다.",
                    color = p.textDim, fontSize = 10.5.sp, textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().padding(vertical = 36.dp)
                )
            }
            errorMessage?.let {
                Spacer(Modifier.height(8.dp))
                Text(it, color = colorOf(0xFF7A6E), fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}
