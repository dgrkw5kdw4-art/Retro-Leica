package com.retroleicacam.android.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.retroleicacam.android.core.BodySkin
import com.retroleicacam.android.core.BrandStripe
import com.retroleicacam.android.core.CameraBrandTheme
import com.retroleicacam.android.core.ExposureDial
import com.retroleicacam.android.core.FinderGuide
import com.retroleicacam.android.core.RetroSettings
import kotlin.math.abs

// MARK: - Brand-Adaptive Body Skin (v2)

/**
 * 브랜드별 바디 질감을 그리는 Modifier.
 * - 매트/에메랄드/골드/브라운 가죽 → 가죽 페블 패턴
 * - 실버 크롬 · 건메탈 티타늄 · 샴페인 티타늄 · CCD 실버 · 크롬 → 브러시드 메탈 그라데이션
 * - 상단에 브랜드 시그니처 스트라이프(캐논 레드 · 니콘 옐로우 · 폴라로이드 레인보우 …)
 */
fun Modifier.brandSkin(p: RetroPalette): Modifier = this.drawWithCache {
    val theme = p.theme
    val skin = theme.bodySkin
    val base: Brush = when (skin) {
        BodySkin.SILVER_CHROME -> Brush.verticalGradient(
            listOf(colorOf(0xE7E8E4), colorOf(0xB2B5B2), colorOf(0xD8DAD6), colorOf(0x8C908E)),
            startY = 0f, endY = size.height
        )
        BodySkin.CHAMPAGNE_TITANIUM -> Brush.verticalGradient(
            listOf(colorOf(0xE6D6AA), colorOf(0xB9A877), colorOf(0xD6C594), colorOf(0x8B7C52)),
            startY = 0f, endY = size.height
        )
        BodySkin.GUNMETAL_TITANIUM -> Brush.verticalGradient(
            listOf(colorOf(0x4B4D4C), colorOf(0x2B2C2B), colorOf(0x3A3C3B), colorOf(0x171817)),
            startY = 0f, endY = size.height
        )
        BodySkin.CCD_SILVER -> Brush.verticalGradient(
            listOf(colorOf(0xD3DDE8), colorOf(0x94A6BA), colorOf(0xBAC9D9), colorOf(0x64758A)),
            startY = 0f, endY = size.height
        )
        BodySkin.CHROME_MEDIUM -> Brush.verticalGradient(
            listOf(colorOf(0xDFE1DC), colorOf(0xA9AEA9), colorOf(0xCACDC8), colorOf(0x7D827E)),
            startY = 0f, endY = size.height
        )
        BodySkin.BROWN_LEATHER -> Brush.verticalGradient(
            listOf(colorOf(0x5C3F29), colorOf(0x3C2818), colorOf(0x4C3320), colorOf(0x251910)),
            startY = 0f, endY = size.height
        )
        BodySkin.EMERALD_LEATHER -> Brush.verticalGradient(
            listOf(colorOf(0x1F3C33), colorOf(0x12261F), colorOf(0x1B352D), colorOf(0x0A1613)),
            startY = 0f, endY = size.height
        )
        BodySkin.GOLD_LEATHER -> Brush.verticalGradient(
            listOf(colorOf(0x4C3C16), colorOf(0x2F250C), colorOf(0x40320F), colorOf(0x1B1506)),
            startY = 0f, endY = size.height
        )
        BodySkin.BLACK_LEATHER -> Brush.verticalGradient(
            listOf(colorOf(0x2A2C2F), colorOf(0x121315), colorOf(0x1D1E21), colorOf(0x09090A)),
            startY = 0f, endY = size.height
        )
    }

    // 가죽 페블 도트 (Path 2개로 캐시 — 매 프레임 draw 호출 2회만)
    val leatherHi = Path()
    val leatherLo = Path()
    if (skin.usesLeatherTexture) {
        val step = 7.dp.toPx()
        val r = 1.4.dp.toPx()
        var row = 0
        var y = step * 0.5f
        while (y < size.height + step) {
            var x = if (row % 2 == 0) step * 0.5f else step
            while (x < size.width + step) {
                leatherHi.addOval(Rect(x - r, y - r, x + r, y + r))
                leatherLo.addOval(Rect(x + step * 0.5f - r, y + step * 0.5f - r, x + step * 0.5f + r, y + step * 0.5f + r))
                x += step
            }
            y += step * 0.86f
            row++
        }
    }

    // 브러시드 메탈 미세 결
    val brushed = Path()
    if (skin.usesBrushedMetal) {
        val gap = 2.4.dp.toPx()
        var y = 1f
        while (y < size.height) {
            brushed.moveTo(0f, y)
            brushed.lineTo(size.width, y)
            y += gap
        }
    }

    onDrawBehind {
        drawRect(brush = base)
        if (skin.usesBrushedMetal) {
            drawPath(brushed, Color.White.copy(alpha = 0.08f), style = Stroke(0.55.dp.toPx()))
            drawPath(brushed, Color.Black.copy(alpha = 0.07f), style = Stroke(0.55.dp.toPx()))
        }
        if (skin.usesLeatherTexture) {
            drawPath(leatherHi, Color.White.copy(alpha = 0.055f))
            drawPath(leatherLo, Color.Black.copy(alpha = 0.36f))
        }
        // 상하단 입체감(하이라이트 → 그림자)
        drawRect(
            brush = Brush.verticalGradient(
                listOf(Color.White.copy(alpha = 0.10f), Color.Transparent, Color.Black.copy(alpha = 0.28f))
            ),
            size = size
        )
        // 브랜드 시그니처 스트라이프
        drawBrandStripeLine(theme.stripeStyle, topInset = 0f)
    }
}

private fun DrawScope.drawBrandStripeLine(stripe: BrandStripe, topInset: Float) {
    val w = size.width
    val y = topInset
    when (stripe) {
        BrandStripe.CANON_RED -> {
            drawRect(colorOf(0xE0281E), Offset(0f, y), Size(w, 3.5.dp.toPx()))
            drawRect(Color.White.copy(alpha = 0.35f), Offset(0f, y + 3.5.dp.toPx()), Size(w, 0.8.dp.toPx()))
        }
        BrandStripe.NIKON_YELLOW -> {
            drawRect(colorOf(0xFFD400), Offset(0f, y), Size(w, 2.6.dp.toPx()))
            drawRect(colorOf(0xFFD400).copy(alpha = 0.55f), Offset(0f, y + 4.2.dp.toPx()), Size(w, 1.2.dp.toPx()))
        }
        BrandStripe.POLAROID_RAINBOW -> {
            val cols = listOf(0xE53935, 0xFB8C00, 0xFDD835, 0x43A047, 0x1E88E5)
            val h = 2.4.dp.toPx()
            cols.forEachIndexed { i, hex -> drawRect(colorOf(hex), Offset(0f, y + i * h), Size(w, h)) }
        }
        BrandStripe.FUJI_EMERALD -> drawRect(colorOf(0x27D18F), Offset(0f, y), Size(w, 3.dp.toPx()))
        BrandStripe.KODAK_GOLD -> drawRect(colorOf(0xFFC928), Offset(0f, y), Size(w, 3.dp.toPx()))
        BrandStripe.CCD_BLUE -> drawRect(colorOf(0x5BC8FF), Offset(0f, y), Size(w, 3.dp.toPx()))
        BrandStripe.HASSELBLAD_SILVER -> drawRect(colorOf(0xD8DDD6), Offset(0f, y), Size(w, 3.dp.toPx()))
        BrandStripe.CONTAX_GOLD -> drawRect(colorOf(0xD9B761), Offset(0f, y), Size(w, 3.dp.toPx()))
        BrandStripe.LEICA_RED_LINE -> drawRect(colorOf(0xD92B2B), Offset(0f, y), Size(w, 2.dp.toPx()))
    }
}

@Composable
fun BrandStripeBar(p: RetroPalette, modifier: Modifier = Modifier) {
    Canvas(modifier) {
        val w = size.width
        val h = size.height
        when (p.theme.stripeStyle) {
            BrandStripe.POLAROID_RAINBOW -> {
                val cols = listOf(0xE53935, 0xFB8C00, 0xFDD835, 0x43A047, 0x1E88E5)
                val bh = h / cols.size
                cols.forEachIndexed { i, hex -> drawRect(colorOf(hex), Offset(0f, i * bh), Size(w, bh + 0.6f)) }
            }
            BrandStripe.NIKON_YELLOW -> {
                drawRect(colorOf(0xFFD400), Offset(0f, 0f), Size(w, h * 0.56f))
                drawRect(colorOf(0xFFD400).copy(alpha = 0.55f), Offset(0f, h * 0.8f), Size(w, h * 0.2f))
            }
            BrandStripe.CANON_RED -> drawRect(colorOf(0xE0281E), Offset(0f, 0f), Size(w, h * 0.86f))
            BrandStripe.LEICA_RED_LINE -> drawRect(colorOf(0xD92B2B), Offset(0f, 0f), Size(w, h))
            BrandStripe.FUJI_EMERALD -> drawRect(colorOf(0x27D18F), Offset(0f, 0f), Size(w, h))
            BrandStripe.KODAK_GOLD -> drawRect(colorOf(0xFFC928), Offset(0f, 0f), Size(w, h))
            BrandStripe.CCD_BLUE -> drawRect(colorOf(0x5BC8FF), Offset(0f, 0f), Size(w, h))
            BrandStripe.HASSELBLAD_SILVER -> drawRect(colorOf(0xD8DDD6), Offset(0f, 0f), Size(w, h))
            BrandStripe.CONTAX_GOLD -> drawRect(colorOf(0xD9B761), Offset(0f, 0f), Size(w, h))
        }
    }
}

/** 브랜드 로고 엠블럼 (라이카 레드닷 · 캐논 레드 배지 · 니콘 옐로우 · 폴라로이드 레인보우 …). */
@Composable
fun BrandEmblem(p: RetroPalette, modifier: Modifier = Modifier, size: Dp = 30.dp) {
    val theme = p.theme
    val fs = (size.value * 0.30f).sp
    Box(modifier.size(size), contentAlignment = Alignment.Center) {
        when (theme) {
            CameraBrandTheme.LEICA -> {
                Box(
                    Modifier.fillMaxSize().clip(CircleShape).background(colorOf(0xD92B2B))
                        .border(1.dp, colorOf(0x8F1B1B), CircleShape),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        "Leica", color = Color.White, fontSize = (size.value * 0.32f).sp,
                        fontWeight = FontWeight.Black, fontStyle = FontStyle.Italic, maxLines = 1
                    )
                }
            }
            CameraBrandTheme.CANON -> BadgeBox("CANON", colorOf(0xE0281E), Color.White, modifier.fillMaxWidth(), fs)
            CameraBrandTheme.NIKON -> BadgeBox("Nikon", colorOf(0xFFD400), colorOf(0x1B1B1B), modifier.fillMaxWidth(), fs)
            CameraBrandTheme.FUJI, CameraBrandTheme.FUJI_X100 -> BadgeBox("FUJI", colorOf(0x27D18F), colorOf(0x0E1F1A), modifier.fillMaxWidth(), fs)
            CameraBrandTheme.KODAK -> BadgeBox("KODAK", colorOf(0xFFC928), colorOf(0xD93B2B), modifier.fillMaxWidth(), fs)
            CameraBrandTheme.RETRO_CCD -> BadgeBox("CCD", colorOf(0x5BC8FF), colorOf(0x0B1724), modifier.fillMaxWidth(), fs)
            CameraBrandTheme.HASSELBLAD -> BadgeBox("H", colorOf(0xDDE0DA), colorOf(0x161816), modifier.fillMaxWidth(), (size.value * 0.44f).sp)
            CameraBrandTheme.CONTAX -> BadgeBox("CONTAX", colorOf(0xD9B761), colorOf(0x221C0E), modifier.fillMaxWidth(), (size.value * 0.24f).sp)
            CameraBrandTheme.POLAROID -> {
                Canvas(Modifier.fillMaxSize().clip(RoundedCornerShape(4.dp))) {
                    val cols = listOf(0xE53935, 0xFB8C00, 0xFDD835, 0x43A047, 0x1E88E5)
                    val h = this.size.height / cols.size
                    cols.forEachIndexed { i, hex -> drawRect(colorOf(hex), Offset(0f, i * h), Size(this.size.width, h)) }
                    drawRect(Color.Black.copy(alpha = 0.18f), Offset(0f, 0f), Size(this.size.width, this.size.height), style = Stroke(1.dp.toPx()))
                }
            }
        }
    }
}

@Composable
private fun BadgeBox(text: String, bg: Color, fg: Color, modifier: Modifier = Modifier, fontSize: TextUnit) {
    Box(
        modifier.clip(RoundedCornerShape(3.dp)).background(bg).padding(horizontal = 3.dp, vertical = 4.dp),
        contentAlignment = Alignment.Center
    ) {
        Text(text, color = fg, fontSize = fontSize, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
    }
}

/** 상판 모델 플레이트: 엠블럼 + 모델 배지(LEICA M6 / CANON AE-1 …) + 서브 타이틀. */
@Composable
fun BrandModelPlate(p: RetroPalette, modifier: Modifier = Modifier, compact: Boolean = false) {
    Row(modifier, verticalAlignment = Alignment.CenterVertically) {
        BrandEmblem(p, size = if (compact) 22.dp else 30.dp)
        Spacer(Modifier.width(if (compact) 5.dp else 7.dp))
        Column {
            Text(
                p.theme.modelBadge,
                color = p.plateText,
                fontSize = if (compact) 10.sp else 12.5.sp,
                fontWeight = FontWeight.Black,
                fontFamily = mono,
                maxLines = 1
            )
            Text(
                p.theme.plateSubtitle,
                color = p.plateText.copy(alpha = 0.72f),
                fontSize = if (compact) 5.5.sp else 6.5.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = mono,
                letterSpacing = 0.6.sp,
                maxLines = 1
            )
        }
    }
}

// MARK: - EV LED Scale Bar (-2 .. 0 .. +2)

/**
 * 실제 카메라 노출계 LED 눈금 바.
 * - 1/3 스톱 13개 눈금 위에 현재 EV 인디케이터가 점등
 * - 아래에 -2 / -1 / 0 / +1 / +2 라벨
 */
@Composable
fun EvScaleBar(
    ev: Double,
    p: RetroPalette,
    modifier: Modifier = Modifier,
    showLabels: Boolean = true,
    labelSize: TextUnit = 6.5.sp
) {
    Column(modifier) {
        Canvas(Modifier.fillMaxWidth().weight(1f)) {
            val inset = 8.dp.toPx()
            val usable = (size.width - inset * 2).coerceAtLeast(1f)
            val cy = size.height * 0.40f
            val snapped = ExposureDial.snapped(ev)
            ExposureDial.stops.forEach { stop ->
                val px = inset + ExposureDial.normalizedPosition(stop).toFloat() * usable
                val isMajor = abs(stop - stop.toInt()) < 0.01
                val isCenter = abs(stop) < 0.01
                val active = abs(stop - snapped) < 0.17
                val col = when {
                    active -> p.lcdAmber
                    isCenter -> p.lcdAmber.copy(alpha = 0.92f)
                    isMajor -> p.lcdInk.copy(alpha = 0.78f)
                    else -> p.lcdInk.copy(alpha = 0.42f)
                }
                val tickH = if (isMajor) size.height * 0.46f else size.height * 0.28f
                drawLine(
                    col,
                    Offset(px, cy - tickH / 2f),
                    Offset(px, cy + tickH / 2f),
                    strokeWidth = if (isMajor) 1.9.dp.toPx() else 1.1.dp.toPx(),
                    cap = StrokeCap.Round
                )
            }
            // 현재 EV 삼각 인디케이터
            val ix = inset + ExposureDial.normalizedPosition(ev).toFloat() * usable
            val tri = Path().apply {
                moveTo(ix - 4.dp.toPx(), size.height - 0.5.dp.toPx())
                lineTo(ix + 4.dp.toPx(), size.height - 0.5.dp.toPx())
                lineTo(ix, size.height - 5.dp.toPx())
                close()
            }
            drawPath(tri, p.lcdAmber)
        }
        if (showLabels) {
            Row(
                Modifier.fillMaxWidth().padding(horizontal = 2.dp),
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                listOf("-2", "-1", "0", "+1", "+2").forEach {
                    Text(
                        it,
                        color = if (it == "0" && abs(ev) < 0.01) p.lcdAmber else p.lcdDim,
                        fontSize = labelSize,
                        fontWeight = FontWeight.Bold,
                        fontFamily = mono
                    )
                }
            }
        }
    }
}

// MARK: - Brand Engraved Dial

/**
 * 브랜드 셔터 버튼 양옆에 놓이는 기계식 회전 다이얼 (실버/샴페인/건메탈 메탈).
 * 탭할 때마다 값을 한 단계씩 회전시킨다.
 */
@Composable
fun BrandDial(
    p: RetroPalette,
    title: String,
    value: String,
    activeIndex: Int,
    optionCount: Int,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    size: Dp = 76.dp
) {
    val outerTop = if (p.isLightPlate) p.plateTop else colorOf(0xD9DAD6)
    val outerBottom = if (p.isLightPlate) p.plateBottom else colorOf(0x7E827F)
    val ringText = if (p.isLightPlate) p.plateText else colorOf(0x1B1C1E)

    Column(
        modifier.width(size).clickable { onClick() },
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Box(Modifier.size(size), contentAlignment = Alignment.Center) {
            Canvas(Modifier.size(size)) {
                val c = Offset(this.size.width / 2f, this.size.height / 2f)
                val r = this.size.width / 2f
                // 바깥 메탈 링
                drawCircle(
                    Brush.linearGradient(
                        listOf(outerTop, outerBottom, outerTop),
                        start = Offset(0f, 0f),
                        end = Offset(this.size.width, this.size.height)
                    ),
                    r, c
                )
                // 노클(knurl) 톱니
                val teeth = 44
                for (i in 0 until teeth) {
                    val a = (i * 360f / teeth) * (Math.PI.toFloat() / 180f)
                    val inner = r * 0.93f
                    val x1 = c.x + kotlin.math.cos(a) * inner
                    val y1 = c.y + kotlin.math.sin(a) * inner
                    val x2 = c.x + kotlin.math.cos(a) * r
                    val y2 = c.y + kotlin.math.sin(a) * r
                    drawLine(Color.Black.copy(alpha = 0.35f), Offset(x1, y1), Offset(x2, y2), 1.dp.toPx(), cap = StrokeCap.Round)
                }
                // 안쪽 원판
                drawCircle(
                    Brush.verticalGradient(listOf(colorOf(0x2B2C2F), colorOf(0x0C0C0D))),
                    r * 0.72f, c
                )
                drawCircle(Color.White.copy(alpha = 0.25f), r * 0.72f, c, style = Stroke(1.dp.toPx()))
                // 회전 위치 표시 점
                if (optionCount > 1) {
                    val frac = activeIndex.toFloat() / (optionCount - 1).toFloat()
                    val angle = (-120f + 240f * frac) * (Math.PI.toFloat() / 180f)
                    val rr = r * 0.86f
                    val px = c.x + kotlin.math.sin(angle) * rr
                    val py = c.y - kotlin.math.cos(angle) * rr * 0.72f + r * 0.12f
                    drawCircle(p.amber, 2.4.dp.toPx(), Offset(px, py))
                }
            }
            // 다이얼 중앙 각인
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(title, color = p.textDim, fontSize = 5.5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1)
                Text(value, color = p.lcdBright, fontSize = 10.sp, fontWeight = FontWeight.Black, fontFamily = mono, maxLines = 1)
                Text("TAP", color = ringText.copy(alpha = 0.55f), fontSize = 5.sp, fontWeight = FontWeight.Bold, fontFamily = mono, maxLines = 1)
            }
        }
    }
}

// MARK: - Brand Finder Guides

/** 브랜드별 뷰파인더 프레임 가이드 (라이카 측거창 · 캐논 AE-1 조리개 LED 스케일 · 니콘 스플릿 · 후지 코너 …). */
@Composable
fun BrandFinderOverlay(p: RetroPalette, settings: RetroSettings, modifier: Modifier = Modifier) {
    when (p.theme.finderGuide) {
        FinderGuide.LEICA_RANGEFINDER -> LeicaRangefinderPatch(modifier)
        FinderGuide.CANON_AE_SCALE -> CanonAeScaleOverlay(p, settings, modifier)
        FinderGuide.NIKON_SPLIT_METER -> NikonSplitMeterOverlay(p, modifier)
        FinderGuide.FUJI_X100_FRAME -> BrandCornerFrame(p, accent = colorOf(0x27D18F), label = "FUJI X100", modifier = modifier)
        FinderGuide.KODAK_FRAME -> BrandCornerFrame(p, accent = colorOf(0xFFC928), label = "GOLD 200", modifier = modifier)
        FinderGuide.CCD_FRAME -> BrandCornerFrame(p, accent = colorOf(0x5BC8FF), label = "CCD 2004", modifier = modifier)
        FinderGuide.CONTAX_FRAME -> BrandCornerFrame(p, accent = colorOf(0xD9B761), label = "T2 · T*", modifier = modifier)
        FinderGuide.POLAROID_SQUARE -> PolaroidSquareOverlay(modifier)
        FinderGuide.HASSELBLAD_WAIST_LEVEL -> Unit // 기존 WaistLevelFinderOverlay 사용
    }
}

@Composable
private fun LeicaRangefinderPatch(modifier: Modifier = Modifier) {
    Canvas(modifier.fillMaxSize()) {
        val c = Offset(size.width / 2f, size.height / 2f)
        val r = size.minDimension * 0.115f
        drawCircle(Color.Black.copy(alpha = 0.30f), r, c)
        // 하이라이트 반쪽 (측거창 분할)
        drawArc(
            color = Color.White.copy(alpha = 0.16f),
            startAngle = -55f,
            sweepAngle = 110f,
            useCenter = true,
            topLeft = Offset(c.x - r, c.y - r),
            size = Size(r * 2, r * 2)
        )
        drawCircle(Color.White.copy(alpha = 0.72f), r, c, style = Stroke(1.2.dp.toPx()))
        drawLine(
            Color.White.copy(alpha = 0.5f),
            Offset(c.x - r * 0.96f, c.y - r * 0.22f),
            Offset(c.x + r * 0.96f, c.y - r * 0.22f),
            1.dp.toPx()
        )
    }
}

private val canonAeStops = listOf("P", "1.4", "2", "2.8", "4", "5.6", "8", "11", "16", "22", "M")

@Composable
private fun CanonAeScaleOverlay(p: RetroPalette, settings: RetroSettings, modifier: Modifier = Modifier) {
    // 선택된 조리개 값에 가장 가까운 스케일 스톱을 점등한다.
    val f = settings.apertureBlur.fNumber ?: settings.physicalAperture.fNumber ?: 1.48
    val numericStops = listOf(1.4, 2.0, 2.8, 4.0, 5.6, 8.0, 11.0, 16.0, 22.0)
    val nearest = numericStops.minByOrNull { kotlin.math.abs(it - f) } ?: 2.8
    val activeStop = when {
        settings.apertureBlur == com.retroleicacam.android.core.ApertureBlur.OFF && settings.physicalAperture == com.retroleicacam.android.core.PhysicalAperture.AUTO -> "P"
        else -> if (nearest == nearest.toInt().toDouble()) nearest.toInt().toString() else nearest.toString()
    }

    Row(modifier.fillMaxSize(), horizontalArrangement = Arrangement.End) {
        Column(
            Modifier
                .fillMaxHeight()
                .width(38.dp)
                .background(Color.Black.copy(alpha = 0.62f))
                .padding(horizontal = 3.dp, vertical = 6.dp),
            verticalArrangement = Arrangement.SpaceEvenly,
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            canonAeStops.forEach { stop ->
                val lit = stop == activeStop
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(
                        stop,
                        color = if (lit) colorOf(0xFF3B30) else colorOf(0xFF6B5E).copy(alpha = 0.88f),
                        fontSize = 7.5.sp,
                        fontWeight = FontWeight.Black,
                        fontFamily = mono,
                        maxLines = 1
                    )
                    Spacer(Modifier.width(2.dp))
                    Box(
                        Modifier
                            .size(if (lit) 5.dp else 3.5.dp)
                            .clip(CircleShape)
                            .background(if (lit) colorOf(0xFF3B30) else colorOf(0xFF6B5E).copy(alpha = 0.42f))
                    )
                }
            }
        }
    }
}

@Composable
private fun NikonSplitMeterOverlay(p: RetroPalette, modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize()) {
        Canvas(Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height
            // 코너 브래킷
            val inset = minOf(w, h) * 0.09f
            val arm = minOf(w, h) * 0.085f
            val sw = 1.7.dp.toPx()
            val col = Color.White.copy(alpha = 0.88f)
            val path = Path().apply {
                moveTo(inset, inset + arm); lineTo(inset, inset); lineTo(inset + arm, inset)
                moveTo(w - inset - arm, inset); lineTo(w - inset, inset); lineTo(w - inset, inset + arm)
                moveTo(w - inset, h - inset - arm); lineTo(w - inset, h - inset); lineTo(w - inset - arm, h - inset)
                moveTo(inset + arm, h - inset); lineTo(inset, h - inset); lineTo(inset, h - inset - arm)
            }
            drawPath(path, col, style = Stroke(sw, cap = StrokeCap.Square, join = StrokeJoin.Miter))
            // 중앙 스플릿 마이크로프리즘 서클
            val c = Offset(w / 2f, h / 2f)
            val r = minOf(w, h) * 0.06f
            drawCircle(Color.Black.copy(alpha = 0.28f), r, c)
            drawCircle(Color.White.copy(alpha = 0.78f), r, c, style = Stroke(1.2.dp.toPx()))
            drawLine(Color.White.copy(alpha = 0.78f), Offset(c.x - r, c.y), Offset(c.x + r, c.y), 1.1.dp.toPx())
            // 우측 세로 노출계 ( + · 0 · − )
            val mx = w - 22.dp.toPx()
            val top = h * 0.32f
            val bottom = h * 0.68f
            drawLine(Color.White.copy(alpha = 0.75f), Offset(mx, top), Offset(mx, bottom), 1.2.dp.toPx())
            for (i in 0..4) {
                val y = top + (bottom - top) * i / 4f
                val len = if (i == 2) 8.dp.toPx() else 4.dp.toPx()
                drawLine(Color.White.copy(alpha = 0.75f), Offset(mx - len, y), Offset(mx + len, y), 1.dp.toPx())
            }
            drawLine(p.amber, Offset(mx - 11.dp.toPx(), (top + bottom) / 2f), Offset(mx + 11.dp.toPx(), (top + bottom) / 2f), 2.dp.toPx())
        }
        Text("+", color = Color.White.copy(alpha = 0.8f), fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.align(Alignment.CenterEnd).padding(end = 26.dp).offset(y = (-74).dp))
        Text("−", color = Color.White.copy(alpha = 0.8f), fontSize = 8.sp, fontWeight = FontWeight.Black, fontFamily = mono, modifier = Modifier.align(Alignment.CenterEnd).padding(end = 26.dp).offset(y = 74.dp))
    }
}

@Composable
private fun BrandCornerFrame(
    p: RetroPalette,
    accent: Color,
    label: String,
    modifier: Modifier = Modifier
) {
    Box(modifier.fillMaxSize()) {
        Canvas(Modifier.fillMaxSize()) {
            val w = size.width
            val h = size.height
            val inset = 12.dp.toPx()
            val arm = minOf(w, h) * 0.12f
            val sw = 2.dp.toPx()
            val path = Path().apply {
                moveTo(inset, inset + arm); lineTo(inset, inset); lineTo(inset + arm, inset)
                moveTo(w - inset - arm, inset); lineTo(w - inset, inset); lineTo(w - inset, inset + arm)
                moveTo(w - inset, h - inset - arm); lineTo(w - inset, h - inset); lineTo(w - inset - arm, h - inset)
                moveTo(inset + arm, h - inset); lineTo(inset, h - inset); lineTo(inset, h - inset - arm)
            }
            drawPath(path, accent.copy(alpha = 0.95f), style = Stroke(sw, cap = StrokeCap.Square, join = StrokeJoin.Miter))
            // 얇은 내부 프레임 라인
            drawRect(
                accent.copy(alpha = 0.42f),
                Offset(inset, inset),
                Size(w - inset * 2, h - inset * 2),
                style = Stroke(0.8.dp.toPx())
            )
        }
        Text(
            label,
            color = accent,
            fontSize = 8.sp,
            fontWeight = FontWeight.Black,
            fontFamily = mono,
            letterSpacing = 0.5.sp,
            modifier = Modifier
                .align(Alignment.BottomStart)
                .padding(start = 18.dp, bottom = 18.dp)
                .clip(RoundedCornerShape(3.dp))
                .background(Color.Black.copy(alpha = 0.45f))
                .padding(horizontal = 5.dp, vertical = 2.dp)
        )
    }
}

@Composable
private fun PolaroidSquareOverlay(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val side = minOf(size.width, size.height) * 0.86f
            val left = (size.width - side) / 2f
            val top = (size.height - side) / 2f
            val corner = 16.dp.toPx()
            val path = Path().apply {
                moveTo(left + corner, top)
                lineTo(left + side - corner, top)
                quadraticBezierTo(left + side, top, left + side, top + corner)
                lineTo(left + side, top + side - corner)
                quadraticBezierTo(left + side, top + side, left + side - corner, top + side)
                lineTo(left + corner, top + side)
                quadraticBezierTo(left, top + side, left, top + side - corner)
                lineTo(left, top + corner)
                quadraticBezierTo(left, top, left + corner, top)
            }
            drawPath(path, Color.White.copy(alpha = 0.85f), style = Stroke(2.2.dp.toPx()))
            drawPath(path, Color.Black.copy(alpha = 0.25f), style = Stroke(0.8.dp.toPx()))
        }
        Text(
            "POLAROID SX-70 · 1:1",
            color = Color.White.copy(alpha = 0.85f),
            fontSize = 7.5.sp,
            fontWeight = FontWeight.Black,
            fontFamily = mono,
            modifier = Modifier
                .align(Alignment.TopCenter)
                .padding(top = 22.dp)
                .clip(RoundedCornerShape(3.dp))
                .background(Color.Black.copy(alpha = 0.42f))
                .padding(horizontal = 6.dp, vertical = 2.dp)
        )
    }
}
