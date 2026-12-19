# 📸 RetroLeicaCam — 안드로이드 앱 (Kotlin + Jetpack Compose + CameraX)

iOS `RetroLeicaCam`과 동일한 기능·UI·감성을 갖춘 안드로이드 포팅 버전입니다.
라이카 M 계열 레인지파인더의 묵직한 매트 블랙 바디 + 실버 다이얼 감성부터 2000년대 CCD 디카, 캐논·니콘·후지·코닥·하셀블라드·콘탁스·폴라로이드까지 **17종 필름 룩**과 **브랜드 적응형 DSLR UI**를 제공합니다.

- **플랫폼**: Android 8.0(API 26)+, target/compileSdk 35
- **패키지**: `com.retroleicacam.android`
- **스택**: Kotlin 2.0.21 · Jetpack Compose(Material3) · CameraX 1.4.1 · Media3 Transformer 1.5.1 · ExifInterface · kotlinx.serialization
- **런처 아이콘**: `downloads/icon_cam_body_real.png`를 mipmap(`ic_launcher`, `ic_launcher_round`, `ic_launcher_foreground` + adaptive icon)으로 적용

---

## ✨ 구현 기능

### 1. 카메라 · 멀티 렌즈 줌 · 수동 노출 · 히스토그램
- CameraX(`camera-core`, `camera-camera2`, `camera-lifecycle`, `camera-view`, `camera-video`) 기반 라이브 뷰파인더 + 사진 촬영 + 동영상 녹화
  - `PHOTO ↔ VIDEO` 토글, 녹화 중 빨간 닷 `REC 00:00` 타이머, 마이크 오디오 포함 녹화(`RECORD_AUDIO`)
  - 녹화 영상은 Media3 Transformer로 선택한 필름 룩(선형 색변환 매트릭스)과 90s 캠코더 타임코드/날짜 오버레이를 입혀 사진첩에 저장
- 줌 전환 `0.5x · 1x · 2x · 4x · 8x` (기기 `minZoomRatio`~`maxZoomRatio` 범위로 안전 클램프, 미지원 단계는 비활성 표시)
- 전면/후면 전환, 플래시(`자동/켜기/끄기`), 지속광 라이트(`Torch` ON/OFF, 전면 카메라에서는 자동 OFF)
- 아웃포커싱 F값 `OFF / F1.4 / F2.0 / F2.8 / F4.0 / F8.0` (초점 중심 방사형 보케), 물리 가변 조리개 선택 바(`AUTO / f/1.48 / f/1.8 / f/2.8 / f/4.0`, Android에서는 같은 F값의 SIM 보케로 폴백)
- 노출 보정 `EV -2.0 ~ +2.0` (1/3 스톱 드래그 룰러 → CameraX 노출 보정 + 필터 이득)
- 수동 노출 `AUTO / M`: 셔터스피드 `1/4000s ~ 1/2s`, `ISO 50 ~ 3200` (Camera2 Interop `CONTROL_AE_MODE_OFF` + `SENSOR_SENSITIVITY` / `SENSOR_EXPOSURE_TIME`)
- 해상도 옵션 `12MP / 24MP / 48MP` (ResolutionSelector로 지원 범위 내 선택)
- `ImageAnalysis` 프레임 휘도 샘플링 → **실시간 32빈 미니 히스토그램(`HIST`)** + **초보자 촬영 가이드(`GUIDE` 5종 장면 + `?` 치트시트)**
- 실시간 필터 프리뷰: `ImageAnalysis` 프레임을 축소해 현재 필름 룩을 입혀 뷰파인더에 표시(약 15fps, 백그라운드 처리)
- 탭 투 포커스(AF/AE + 주황 포커스 박스), 셔터 타이머(끔/3초/10초, 셔터 탭으로 취소)

### 2. 17종 필름 룩 & 브랜드 적응형 UI & 기계식 셔터음
- 17종 `FilmLook`: Leica 4종(`STD/VIV/CHR/MONO`), CCD 3종(`CCD 2004/SOFT GLOW/COOL`), Canon(`캐논 웜`, `캐논 IXY`), Nikon(`니콘 클래식`, `니콘 비비드`), Fuji(`클래식 크롬`, `X100`), Kodak(`골드 200`), **Hasselblad 500C/M (1:1 정사각 뷰파인더 가이드)**, **Contax T2 (샴페인 티타늄)**, **Polaroid SX-70 (즉석 화이트 여백 프레임)** — iOS `RetroPresets`의 매트릭스·채도·대비·분할 톤·블룸·할레이션·비네팅·그레인 수치를 그대로 포팅
- 필름 룩/브랜드 변경 시 상단 DSLR Info LCD 색감·포인트 컬러·바디 배지·프리셋 휠·셔터 버튼이 실시간 전환 (`CameraBrandTheme` 10종)
- **v2 DSLR 브랜드 스킨 (`BrandChrome.kt`)**: 상단 모델 배지·엠블럼(LEICA M6 · CANON AE-1 · NIKON FM2 · HASSELBLAD 500C/M · CONTAX T2 · FUJI X100 · POLAROID SX-70 등), LCD 내장 EV 눈금바(-2..0..+2), 브랜드별 바디 질감(매트 블랙 가죽·실버 크롬·건메탈/샴페인 티타늄·브라운 가죽), 시그니처 스트라이프(라이카 레드 라인·캐논 레드·니콘 옐로우·폴라로이드 레인보우 등), 브랜드 셔터 버튼, 기계식 PHYS/SIM 다이얼, 브랜드별 뷰파인더 프레임 가이드(라이카 측거창·캐논 AE-1 조리개 LED 스케일·니콘 스플릿·후지/코닥/CCD/콘탁스 코너·폴라로이드 1:1) 적용. 하단 데크에 모델 다이얼·Q 메뉴·GUIDE·4컷 포토부스·캠코더·필름롤·갤러리·전/후면 전환 버튼 구성.
- 메모리에서 합성한 16-bit PCM(44.1kHz 모노) 사운드를 `AudioTrack`으로 재생: Leica `tchak` · Canon/Nikon/Fuji/Contax/Kodak `ka-chak` · Hasselblad `klunk` · Polaroid `chik-whir` · CCD `click` + 다이얼 클릭 틱(40ms 스로틀) + 햅틱, Q 메뉴 `사운드 ON/OFF`

### 3. 후편집 · 4컷 포토부스 · 필름 롤(Contact Sheet)
- **후편집(Post Editor)**: 시스템 포토 피커(`PickVisualMedia`)로 사진을 불러와 17종 필름 룩을 **0~100% 강도 슬라이더**로 적용, `ExifInterface`로 초점거리·조리개·셔터·ISO·촬영일시·GPS 좌표를 읽어 편집, 라이카 여백 인화 프레임(화이트/매트 블랙) 또는 폴라로이드 즉석 프레임으로 `MediaStore` 저장
- **4컷 포토부스**: 앨범(`PickMultipleVisualMedia`) 또는 필름 롤에서 4장을 골라 `2×2` / `1×4 스트립` 고해상도(셀 1080×1350) 합성 저장
- **필름 롤 / 밀착 인화지**: 앱 내부 저장소(`filesDir/film_roll/{photos,videos,thumbs}/index.json`)에 촬영 스펙과 함께 자동 기록, 35mm 퍼포레이션 그리드, ★ 베스트 컷 필터, 크게 보기/후편집/4컷에 넣기/삭제
- **갤러리 가져오기(Gallery Import)**: 앨범 사진에 현재 바디/필터/프레임/각인 설정을 입혀 저장

### 4. 🆕 촬영 시간 · 장소 각인 (옵션)
- **Q 퀵메뉴**에 `시간각인 ON/OFF`, `장소각인 ON/OFF` 타일 추가 (기본값 모두 ON, 언제든 끌 수 있음). Q 메뉴 상단에 현재 조회된 장소 표시
- **후편집 · 4컷 포토부스**에도 `시간/날짜 각인`, `장소 각인` 스위치와 직접 수정 가능한 장소 입력란 제공
- **위치 조회**: `LocationManager`(마지막/현재 위치) + `Geocoder`로 읽기 좋은 짧은 지역명 생성·캐시 (예: `이천시 신둔면`, `부산 수영구 광안동`). `ACCESS_FINE_LOCATION / ACCESS_COARSE_LOCATION` 권한을 다른 권한과 함께 안전하게 요청하며, **거부해도 촬영·저장은 정상 동작하고 장소 각인만 생략**됩니다
- **후편집 EXIF GPS**: 사진에 GPS 좌표가 있으면 `Geocoder`로 지역명을 자동으로 읽어 입력란에 채우고 사용자가 직접 고칠 수 있음
- **각인 형식**: 옵션이 켜져 있을 때만 `2026.12.18 22:35 · 부산 광안리` 형태로 각인
  - 라이카 하단 화이트 워터마크 프레임 / 라이카 갤러리 인화 프레임 / 폴라로이드 즉석 프레임 / 4컷 포토부스 하단
  - CCD 날짜 스탬프 모드에서는 LED 날짜 위에 주황 모노스페이스 한 줄로 표시
  - 시간만 ON → `2026.12.18 22:35`, 장소만 ON → `부산 광안리`, 둘 다 OFF → 각인 생략
- 구현: `core/StampFormatter.kt`, `RetroSettings.timeStampEnabled/locationStampEnabled/locationLabel`, `camera/LocationProvider.kt`, `LeicaFrameLayout/GalleryPrintLayout/PolaroidFrameLayout/PhotoBoothLayout`의 `hasStamp`/`stampRect`

---

## 📁 구조

```
android/
├── settings.gradle.kts · build.gradle.kts · gradle.properties · gradlew
└── app/
    ├── build.gradle.kts
    └── src/
        ├── main/
        │   ├── AndroidManifest.xml
        │   ├── java/com/retroleicacam/android/
        │   │   ├── MainActivity.kt
        │   │   ├── core/            # iOS Models.swift 포팅 (순수 Kotlin, 단위 테스트 대상)
        │   │   │   ├── Models.kt        # enum·RetroSettings·히스토그램·노출·브랜드 테마·FilmLook
        │   │   │   ├── Presets.kt       # RetroPresets 17종 필터 파라미터
        │   │   │   ├── Layouts.kt       # EXIF·인화/폴라로이드/4컷 레이아웃·LED 도트·날짜 스탬프
        │   │   │   ├── Guide.kt         # ProGuideScene 5종·치트시트·캠코더 타임코드·레시피
        │   │   │   ├── StampFormatter.kt# 시간/장소 각인 포맷·ON/OFF 옵션
        │   │   │   ├── FilmRollStore.kt # 필름 롤 저장소(index.json)
        │   │   │   └── SoundSynth.kt    # 셔터음 프로파일 + 16-bit PCM WAV 합성
        │   │   ├── imaging/         # Bitmap 필터 파이프라인·오버레이 렌더러
        │   │   ├── camera/          # CameraX 컨트롤러·EXIF·위치·MediaStore·영상 후처리
        │   │   ├── sound/           # AudioTrack 사운드 엔진
        │   │   └── ui/              # Compose DSLR UI·Q 메뉴·가이드·시트 4종
        │   └── res/                 # mipmap 런처 아이콘(adaptive 포함), values
        └── test/java/.../core/RetroLeicaCamCoreTest.kt   # 단위 테스트 54개
```

---

## 🧪 빌드 & 테스트

```bash
cd android
./gradlew testDebugUnitTest assembleDebug
# 결과: app/build/outputs/apk/debug/app-debug.apk
```

로컬 검증 환경(JDK 17 + Android SDK 35)에서는 `testDebugUnitTest` **54개 테스트 전부 통과**, `assembleDebug` 성공 및 `aapt2 dump badging/permissions`로 패키지·권한·아이콘·런처 액티비티를 검증했습니다.

단위 테스트 커버리지:
- 필터 픽셀 변환(17종 룩 특성: Leica·CCD·Canon·Nikon·Fuji·Kodak·Hasselblad·Contax·Polaroid), EV 보정, 강도 블렌딩
- 노출 다이얼·수동 노출·물리 조리개 폴백·광학 줌 매핑·해상도 클램프·히스토그램
- 비율 크롭, 라이카 워터마크/갤러리 인화/폴라로이드/4컷 레이아웃, LED 도트 날짜 스탬프
- **시간/장소 각인 포맷 및 ON/OFF 토글** (`2026.12.18 22:35 · 부산 광안리`, 시간만/장소만/모두 끔, 프레임별 `stampRect` 확장)
- EXIF 파싱/병합, ProGuide 5종 장면·치트시트, 브랜드 테마 10종, FilmRollStore 저장/복원/★/삭제, 셔터음 WAV 헤더·프로파일·결정적 합성

## ⚠️ 알려진 제한
- 이 환경에는 Android 실기기/에뮬레이터가 없어 **실기기 카메라·마이크 녹화·위치 역지오코딩·MediaStore 저장·Media3 영상 후처리는 미검증**입니다. CameraX 바인딩이 동시 촬영/녹화를 지원하지 않는 기기에서는 캡처 모드에 맞춰 단일 유스케이스로 자동 폴백합니다.
- 물리 가변 조리개는 Android 공개 API가 아니어서 항상 같은 F값의 소프트웨어 보케(SIM)로 폴백합니다.
- Android 8.0~9(API 26~28)에서 사진첩 저장(Pictures/RetroLeicaCam)에는 `WRITE_EXTERNAL_STORAGE` 런타임 권한이 필요합니다(API 29+는 권한 불필요).
- `Geocoder`는 네트워크/기기 서비스 상태에 따라 결과가 없을 수 있으며, 이 경우 장소만 생략되고 시간/날짜 각인은 정상 동작합니다.
