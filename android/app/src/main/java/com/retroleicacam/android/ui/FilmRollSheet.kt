package com.retroleicacam.android.ui

import android.graphics.Bitmap
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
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
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.retroleicacam.android.core.CamcorderTimecode
import com.retroleicacam.android.core.DateStampFormatter
import com.retroleicacam.android.core.FilmLook
import com.retroleicacam.android.core.FilmRollItem
import com.retroleicacam.android.core.FilmRollMediaKind
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Date

@Composable
fun FilmRollSheet(vm: CameraViewModel) {
    val p = LocalRetroPalette.current
    val scope = rememberCoroutineScope()
    var favoritesOnly by remember { mutableStateOf(false) }
    var selectedItemId by remember { mutableStateOf<String?>(null) }
    val version = vm.filmRollVersion
    val allItems = remember(version) { vm.filmRollItems(false) }
    val visibleItems = if (favoritesOnly) allItems.filter { it.isFavorite } else allItems
    val selectedItem = selectedItemId?.let { id -> allItems.firstOrNull { it.id == id } }

    FullScreenSheet(onDismiss = { vm.closeSheet() }) {
        Box(Modifier.fillMaxSize()) {
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(14.dp)) {
                SheetTopBar("FILM ROLL", onClose = { vm.closeSheet() })
                Spacer(Modifier.height(8.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text("ROLL 001 · 35mm CONTACT SHEET", color = p.lcdBright, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
                        Text("${allItems.size} CUTS · BEST ★ ${allItems.count { it.isFavorite }}", color = p.amber, fontSize = 8.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
                    }
                    Text(
                        if (favoritesOnly) "★ 베스트만" else "☆ 전체",
                        color = if (favoritesOnly) p.bodyBlack else p.lcdBright,
                        fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono,
                        modifier = Modifier
                            .clip(RoundedCornerShape(5.dp))
                            .background(if (favoritesOnly) p.amber else p.panel)
                            .border(0.8.dp, if (favoritesOnly) Color.Transparent else p.amber.copy(alpha = 0.45f), RoundedCornerShape(5.dp))
                            .clickable { favoritesOnly = !favoritesOnly }
                            .padding(horizontal = 8.dp, vertical = 6.dp)
                    )
                }
                Spacer(Modifier.height(8.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        "✎ 후편집",
                        color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(p.panel)
                            .border(0.8.dp, p.amber.copy(alpha = 0.45f), RoundedCornerShape(6.dp))
                            .clickable { vm.openPostEditor(null, vm.settings.resolvedFilmLook) }
                            .padding(vertical = 8.dp)
                    )
                    Text(
                        "▦ 4컷 포토부스",
                        color = p.bodyBlack, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(6.dp))
                            .background(p.amber)
                            .clickable { vm.openPhotoBooth(null, vm.settings.resolvedFilmLook) }
                            .padding(vertical = 8.dp)
                    )
                }
                Spacer(Modifier.height(10.dp))

                if (visibleItems.isEmpty()) {
                    Text(
                        if (favoritesOnly) "★ 표시한 베스트 컷이 아직 없습니다." else "아직 필름 롤이 비어 있습니다.\n카메라로 사진이나 동영상을 찍으면 스펙과 함께 여기에 모입니다.",
                        color = p.textDim, fontSize = 10.5.sp, textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().padding(vertical = 50.dp)
                    )
                } else {
                    // 35mm 퍼포레이션 밀착 인화지
                    FilmPerforationStrip()
                    visibleItems.chunked(2).forEachIndexed { rowIndex, rowItems ->
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            rowItems.forEachIndexed { colIndex, item ->
                                val index = rowIndex * 2 + colIndex
                                ContactSheetCell(vm, item, index) { selectedItemId = item.id }
                            }
                            if (rowItems.size == 1) Spacer(Modifier.weight(1f))
                        }
                        Spacer(Modifier.height(4.dp))
                        FilmPerforationStrip()
                    }
                }
                Spacer(Modifier.height(20.dp))
            }

            if (selectedItem != null) {
                FilmRollDetail(vm, selectedItem, onClose = { selectedItemId = null })
            }
        }
    }
}

@Composable
private fun FilmPerforationStrip() {
    val p = LocalRetroPalette.current
    Canvas(
        Modifier
            .fillMaxWidth()
            .height(14.dp)
            .background(colorOf(0x0A0A0B))
    ) {
        val holeW = 9.dp.toPx()
        val holeH = 6.dp.toPx()
        val gap = 6.dp.toPx()
        val y = (size.height - holeH) / 2f
        var x = gap
        while (x + holeW < size.width) {
            drawRoundRect(
                Color.White.copy(alpha = 0.82f),
                Offset(x, y), Size(holeW, holeH),
                cornerRadius = CornerRadius(1.5.dp.toPx())
            )
            x += holeW + gap
        }
    }
}

@Composable
private fun RowScope.ContactSheetCell(vm: CameraViewModel, item: FilmRollItem, index: Int, onOpen: () -> Unit) {
    val p = LocalRetroPalette.current
    val thumb by produceState<Bitmap?>(null, item.id, vm.filmRollVersion) {
        value = withContext(Dispatchers.IO) { vm.loadThumbnail(item) }
    }
    Column(
        Modifier
            .weight(1f)
            .clip(RoundedCornerShape(4.dp))
            .background(colorOf(0x121314))
            .border(0.8.dp, colorOf(0x2A2C30), RoundedCornerShape(4.dp))
            .clickable { onOpen() }
            .padding(5.dp)
    ) {
        Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(3.dp)).background(colorOf(0x1A1B1D))) {
            thumb?.let {
                Image(
                    bitmap = it.asImageBitmap(),
                    contentDescription = item.filterName,
                    contentScale = ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
            }
            if (item.kind == FilmRollMediaKind.VIDEO) {
                Text(
                    "▶ ${CamcorderTimecode.format(item.durationSeconds ?: 0.0)}",
                    color = Color.White, fontSize = 7.5.sp, fontWeight = FontWeight.Black, fontFamily = mono,
                    modifier = Modifier.align(Alignment.BottomStart).background(Color.Black.copy(alpha = 0.65f)).padding(horizontal = 3.dp, vertical = 1.dp)
                )
            }
            // ★ 베스트 컷 토글
            Text(
                if (item.isFavorite) "★" else "☆",
                color = if (item.isFavorite) p.amber else Color.White.copy(alpha = 0.85f),
                fontSize = 13.sp, fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .align(Alignment.TopEnd)
                    .clickable { vm.toggleFavorite(item.id); vm.playDialClick() }
                    .padding(4.dp)
            )
        }
        Spacer(Modifier.height(4.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(String.format("%02dA", index + 1), color = p.textDim, fontSize = 7.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
            Spacer(Modifier.weight(1f))
            Text(item.filterName, color = p.lcdBright, fontSize = 8.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Text("${item.focalLengthMM}mm · ${item.apertureLabel}", color = p.textDim, fontSize = 7.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1)
        Text("${item.shutterLabel} · ${item.isoLabel}", color = p.textDim, fontSize = 7.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono, maxLines = 1)
    }
}

@Composable
private fun FilmRollDetail(vm: CameraViewModel, item: FilmRollItem, onClose: () -> Unit) {
    val p = LocalRetroPalette.current
    val scope = rememberCoroutineScope()
    val full by produceState<Bitmap?>(null, item.id) {
        value = withContext(Dispatchers.IO) { vm.loadFullBitmap(item) }
    }
    val calendar = DateStampFormatter.defaultCalendar()
    val look = FilmLook.entries.firstOrNull { it.raw == item.lookID }

    Box(
        Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.86f))
            .clickable { onClose() },
        contentAlignment = Alignment.Center
    ) {
        Column(
            Modifier
                .fillMaxWidth()
                .padding(14.dp)
                .clip(RoundedCornerShape(10.dp))
                .background(colorOf(0x141517))
                .border(1.dp, p.amber.copy(alpha = 0.4f), RoundedCornerShape(10.dp))
                .clickable(enabled = false) {}
                .verticalScroll(rememberScrollState())
                .padding(12.dp)
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    if (item.kind == FilmRollMediaKind.VIDEO) "VIDEO · ${CamcorderTimecode.format(item.durationSeconds ?: 0.0)}" else "PHOTO",
                    color = p.amber, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.weight(1f)
                )
                Text("닫기", color = p.lcdBright, fontSize = 11.sp, fontWeight = FontWeight.Bold, fontFamily = mono, modifier = Modifier.clip(RoundedCornerShape(4.dp)).background(p.panel).clickable { onClose() }.padding(horizontal = 8.dp, vertical = 4.dp))
            }
            Spacer(Modifier.height(8.dp))
            Box(Modifier.fillMaxWidth().clip(RoundedCornerShape(6.dp)).background(Color.Black), contentAlignment = Alignment.Center) {
                full?.let {
                    Image(
                        bitmap = it.asImageBitmap(),
                        contentDescription = item.lookName,
                        contentScale = ContentScale.Fit,
                        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(6.dp))
                    )
                } ?: Text(if (item.kind == FilmRollMediaKind.VIDEO) "▶ ${CamcorderTimecode.format(item.durationSeconds ?: 0.0)}" else "불러오는 중…", color = p.textDim, fontSize = 12.sp, fontFamily = mono, modifier = Modifier.padding(vertical = 60.dp))
            }
            Spacer(Modifier.height(8.dp))
            Text("${item.lookName} · ${item.lensName}", color = p.lcdBright, fontSize = 10.5.sp, fontWeight = FontWeight.Black, fontFamily = mono)
            Text("${item.focalLengthMM}mm · ${item.apertureLabel} · ${item.shutterLabel} · ${item.isoLabel}", color = p.paperWhite, fontSize = 10.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
            Text(
                DateStampFormatter.leicaDateText(item.createdAt, calendar) + " " + DateStampFormatter.leicaTimeText(item.createdAt, calendar),
                color = p.textDim, fontSize = 9.sp, fontWeight = FontWeight.SemiBold, fontFamily = mono
            )
            Spacer(Modifier.height(8.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(
                    if (item.isFavorite) "★ 베스트" else "☆ ★ 표시",
                    color = if (item.isFavorite) p.bodyBlack else p.lcdBright, fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(if (item.isFavorite) p.amber else p.panel)
                        .border(0.8.dp, p.amber.copy(alpha = 0.45f), RoundedCornerShape(6.dp))
                        .clickable { vm.toggleFavorite(item.id) }
                        .padding(vertical = 8.dp)
                )
                Text(
                    "✎ 후편집",
                    color = p.bodyBlack, fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(p.amber)
                        .clickable {
                            scope.launch {
                                val bmp = withContext(Dispatchers.IO) { vm.loadFullBitmap(item) }
                                if (bmp != null) {
                                    onClose()
                                    vm.openPostEditor(bmp, look ?: vm.settings.resolvedFilmLook)
                                }
                            }
                        }
                        .padding(vertical = 8.dp)
                )
                Text(
                    "▦ 4컷에 넣기",
                    color = p.lcdBright, fontSize = 9.5.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(6.dp))
                        .background(p.panel)
                        .border(0.8.dp, p.amber.copy(alpha = 0.45f), RoundedCornerShape(6.dp))
                        .clickable(enabled = item.kind == FilmRollMediaKind.PHOTO) {
                            scope.launch {
                                val bmp = withContext(Dispatchers.IO) { vm.loadFullBitmap(item) }
                                if (bmp != null) {
                                    onClose()
                                    vm.openPhotoBooth(bmp, look ?: vm.settings.resolvedFilmLook)
                                }
                            }
                        }
                        .padding(vertical = 8.dp)
                )
            }
            Spacer(Modifier.height(6.dp))
            Text(
                "이 컷 삭제",
                color = colorOf(0xFF7A6E), fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, textAlign = TextAlign.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(6.dp))
                    .background(colorOf(0x2A1515))
                    .clickable {
                        vm.deleteFilmRollItem(item.id)
                        onClose()
                    }
                    .padding(vertical = 8.dp)
            )
        }
    }
}
