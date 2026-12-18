package com.retroleicacam.android.ui

import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import com.retroleicacam.android.core.CameraBrandTheme

fun colorOf(hex: Int, alpha: Float = 1f): Color =
    Color(0xFF000000L or (hex.toLong() and 0xFFFFFFL)).copy(alpha = alpha)

fun colorOf(hex: Long, alpha: Float = 1f): Color = colorOf(hex.toInt(), alpha)

/** CameraBrandTheme → Compose 색상 팔레트 (브랜드 전환 시 카메라 UI 전체가 실시간으로 바뀐다). */
data class RetroPalette(
    val theme: CameraBrandTheme,
    val bodyBlack: Color,
    val panel: Color,
    val deckTop: Color,
    val deckBottom: Color,
    val deckBorder: Color,
    val lcdTop: Color,
    val lcdBottom: Color,
    val lcdBorder: Color,
    val lcdBright: Color,
    val lcdAmber: Color,
    val lcdDim: Color,
    val leicaRed: Color,
    val amber: Color,
    val paperWhite: Color,
    val textDim: Color,
    val isLightLCD: Boolean
)

fun paletteFor(theme: CameraBrandTheme): RetroPalette = RetroPalette(
    theme = theme,
    bodyBlack = colorOf(theme.bodyHex),
    panel = colorOf(theme.panelHex),
    deckTop = colorOf(theme.deckTopHex),
    deckBottom = colorOf(theme.deckBottomHex),
    deckBorder = colorOf(theme.deckBorderHex),
    lcdTop = colorOf(theme.lcdTopHex),
    lcdBottom = colorOf(theme.lcdBottomHex),
    lcdBorder = colorOf(theme.lcdBorderHex),
    lcdBright = colorOf(theme.lcdPrimaryHex),
    lcdAmber = colorOf(theme.lcdAccentHex),
    lcdDim = colorOf(theme.lcdDimHex),
    leicaRed = colorOf(theme.pointHex),
    amber = colorOf(theme.accentHex),
    paperWhite = colorOf(theme.textPrimaryHex),
    textDim = colorOf(theme.textDimHex),
    isLightLCD = theme.isLightLCDPanel
)

val LocalRetroPalette = compositionLocalOf { paletteFor(CameraBrandTheme.LEICA) }

fun hexColor(hex: Int): Color = colorOf(hex)

val mono = FontFamily.Monospace
