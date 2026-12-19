package com.retroleicacam.android.ui

import android.Manifest
import android.content.pm.PackageManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.camera.view.PreviewView
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLifecycleOwner
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.foundation.clickable
import androidx.core.content.ContextCompat
import com.retroleicacam.android.camera.CameraController

@Composable
fun CameraScreen(vm: CameraViewModel) {
    val palette = vm.palette
    val context = LocalContext.current

    var hasCameraPermission by remember {
        mutableStateOf(ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED)
    }

    val permissionLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { result ->
        val granted = result[Manifest.permission.CAMERA]
            ?: (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED)
        hasCameraPermission = granted
        vm.permissionDenied = !granted
        if (granted) {
            vm.refreshLocation()
        }
    }

    LaunchedEffect(Unit) {
        if (!hasCameraPermission) {
            permissionLauncher.launch(
                arrayOf(
                    Manifest.permission.CAMERA,
                    Manifest.permission.RECORD_AUDIO,
                    Manifest.permission.ACCESS_FINE_LOCATION,
                    Manifest.permission.ACCESS_COARSE_LOCATION
                )
            )
        } else {
            vm.refreshLocation()
        }
    }

    CompositionLocalProvider(LocalRetroPalette provides palette) {
        Box(Modifier.fillMaxSize().background(palette.bodyBlack).brandSkin(palette)) {
            if (hasCameraPermission) {
                CameraContent(vm)
            } else {
                Column(
                    Modifier.fillMaxSize().systemBarsPadding().background(colorOf(0x0C0D0F)),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center
                ) {
                    Text("◎", color = palette.amber, fontSize = 44.sp)
                    Text("카메라 권한이 필요합니다", color = palette.lcdBright, fontSize = 14.sp, fontWeight = FontWeight.Bold, fontFamily = mono)
                    Text("촬영을 위해 카메라 권한을 허용해 주세요.\n위치 권한은 거부해도 촬영·저장은 정상 동작합니다.", color = palette.textDim, fontSize = 10.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center)
                    androidx.compose.foundation.layout.Spacer(Modifier.height(14.dp))
                    Text(
                        "권한 요청",
                        color = palette.bodyBlack, fontSize = 12.sp, fontWeight = FontWeight.Black, fontFamily = mono,
                        modifier = Modifier
                            .clip(RoundedCornerShape(8.dp))
                            .background(palette.amber)
                            .clickable {
                                permissionLauncher.launch(
                                    arrayOf(
                                        Manifest.permission.CAMERA,
                                        Manifest.permission.RECORD_AUDIO,
                                        Manifest.permission.ACCESS_FINE_LOCATION,
                                        Manifest.permission.ACCESS_COARSE_LOCATION
                                    )
                                )
                            }
                            .padding(horizontal = 18.dp, vertical = 10.dp)
                    )
                }
            }

            // 상태 메시지 pill
            vm.statusMessage?.let { message ->
                Box(Modifier.fillMaxSize().systemBarsPadding(), contentAlignment = Alignment.TopCenter) {
                    Text(
                        message,
                        color = palette.bodyBlack,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold,
                        fontFamily = mono,
                        modifier = Modifier
                            .padding(top = 4.dp)
                            .clip(RoundedCornerShape(50))
                            .background(palette.amber)
                            .padding(horizontal = 12.dp, vertical = 6.dp)
                    )
                }
            }
        }

        when (vm.activeSheet) {
            AppSheet.Gallery -> GalleryImportSheet(vm)
            AppSheet.FilmRoll -> FilmRollSheet(vm)
            AppSheet.PostEditor -> PostEditorSheet(vm)
            AppSheet.PhotoBooth -> PhotoBoothSheet(vm)
            AppSheet.None -> Unit
        }
        if (vm.showCheatSheet) {
            CheatSheetDialog { vm.showCheatSheet = false }
        }
    }
}

@Composable
private fun CameraContent(vm: CameraViewModel) {
    val context = LocalContext.current
    val lifecycleOwner = LocalLifecycleOwner.current
    val previewView = remember {
        PreviewView(context).apply {
            scaleType = PreviewView.ScaleType.FILL_CENTER
            implementationMode = PreviewView.ImplementationMode.COMPATIBLE
        }
    }
    val callbacks = remember {
        object : CameraController.Callbacks {
            override fun onPreviewFrame(bitmap: android.graphics.Bitmap, histogram: com.retroleicacam.android.core.LuminanceHistogram) =
                vm.onPreviewFrame(bitmap, histogram)

            override fun onPhotoCaptured(jpegBytes: ByteArray, timestampMillis: Long) = vm.onPhotoCaptured(jpegBytes, timestampMillis)
            override fun onVideoRecorded(file: java.io.File, timestampMillis: Long) = vm.onVideoRecorded(file, timestampMillis)
            override fun onRecordingStateChanged(isRecording: Boolean) = vm.onRecordingStateChanged(isRecording)
            override fun onStatus(message: String) = vm.onStatus(message)
            override fun onCapabilities(
                zoomLevels: List<com.retroleicacam.android.core.OpticalZoomLevel>,
                maxMegapixels: Double,
                hasTorch: Boolean
            ) = vm.onCapabilities(zoomLevels, maxMegapixels, hasTorch)
        }
    }
    val controller = remember(lifecycleOwner) { CameraController(context, lifecycleOwner, previewView, callbacks) }
    DisposableEffect(controller) {
        vm.attachController(controller)
        onDispose { vm.detachController() }
    }

    BoxWithConstraints(Modifier.fillMaxSize().background(vm.palette.bodyBlack).brandSkin(vm.palette).systemBarsPadding()) {
        val isLandscape = maxWidth > maxHeight
        if (isLandscape) {
            Row(
                Modifier.fillMaxSize().padding(horizontal = 6.dp, vertical = 3.dp),
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                    DslrTopLcdBar(vm, Modifier.fillMaxWidth().height(62.dp), compact = true)
                    ViewfinderContainer(vm, previewView, isLandscape = true, modifier = Modifier.fillMaxWidth().weight(1f))
                }
                ControlDeck(vm, isLandscape = true, modifier = Modifier.width(252.dp).fillMaxHeight())
            }
        } else {
            Column(
                Modifier.fillMaxSize().padding(horizontal = 6.dp, vertical = 3.dp),
                verticalArrangement = Arrangement.spacedBy(5.dp)
            ) {
                DslrTopLcdBar(vm, Modifier.fillMaxWidth().height(86.dp))
                ViewfinderContainer(vm, previewView, isLandscape = false, modifier = Modifier.fillMaxWidth().weight(1f))
                ControlDeck(vm, isLandscape = false, modifier = Modifier.fillMaxWidth().height(378.dp))
            }
        }
    }
}
