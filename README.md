# 📸 RetroLeicaCam — 라이카 · CCD 디카 통합 카메라 (iOS)

라이카 M/Q 계열 레인지파인더의 묵직한 매트 블랙 바디 + 실버 다이얼 감성과, 2000년대 CCD 디지털 카메라의 바랜 감성을 한 앱에서 **즉시 전환**하는 iOS 카메라 앱입니다. 실제 DSLR/레인지파인더 후면 LCD와 물리 다이얼을 닮은 인터페이스로 세로·가로 모드를 모두 지원합니다.

- **플랫폼**: iOS 16.0+ (iPhone), SwiftUI + AVFoundation + CoreImage + Photos + PhotosUI + CoreMotion
- **Xcode 프로젝트 생성**: [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`project.yml`)
- **번들 ID**: `com.retroleicacam.RetroLeicaCam`

---

## 📷 iPhone 18 Pro 카메라 하드웨어 활용

| 기능 | 내용 |
| --- | --- |
| **물리 가변 조리개** | iPhone 18 Pro 48MP Fusion Main(24mm)의 6날 조리개 `f/1.48 · f/1.8 · f/2.8 · f/4.0` + `AUTO`. iOS 27 `lensAperture` API는 **Objective-C 런타임 셀렉터/KVC 브리지**(`PhysicalApertureBridge`)로 접근해 어떤 Xcode SDK에서도 컴파일되며, 실기기에서만 동작한다. 미지원 렌즈/기기에서는 같은 F값의 소프트웨어 보케(`SIM`)로 자동 폴백하고, 상단 LCD에 `PHYS f/1.48` / `SIM F1.4`로 구분 표기한다. |
| **멀티 렌즈·광학 줌** | `AVCaptureDevice.DiscoverySession`으로 `.builtInTripleCamera` → DualWide → Dual → WideAngle 순으로 탐색. 뷰파인더 하단 `0.5x(13mm) · 1x(24mm) · 2x(48mm) · 4x(100mm) · 8x(200mm)` 버튼으로 `videoZoomFactor` 전환(가상 멀티카메라 `virtualDeviceSwitchOverVideoZoomFactors` 광학 전환 지점 스냅). 상단 LCD·라이카 워터마크 초점거리가 자동 반영된다. |
| **고해상도 촬영** | `AVCapturePhotoOutput.maxPhotoDimensions`/`AVCapturePhotoSettings.maxPhotoDimensions`로 `12MP / 24MP / 48MP` 토글. 활성 포맷의 `supportedMaxPhotoDimensions` 범위로 자동 클램프한다. |
| **수동 노출** | `AUTO / M` 토글. 셔터스피드 `1/4000s ~ 1/2s`, `ISO 50 ~ 3200` 스텝 조절(`setExposureModeCustom`). 상단 LCD는 `device.iso`·`device.exposureDuration` 실시간 센서 판독값을 표시한다. |
| **실시간 히스토그램** | 프리뷰 `CVPixelBuffer`(32BGRA)를 stride 샘플링해 32빈 Rec.709 휘도 히스토그램을 계산, 뷰파인더 우상단 미니 그래프로 표시(토글 가능). |

---

## ✨ 주요 기능

### 1. 두 가지 바디 모드 (즉시 전환)
| 모드 | 색감 프리셋 | 특징 |
| --- | --- | --- |
| **LEICA M** (기본 3:2) | `STD` 자연 표준 · `VIV` 선명 컬러 · `CHR` 클래식 필름 · `MONO` 고대비 모노크롬 | 28/35/50mm 브라이트 프레임라인, 중앙 AF 측거점, 전자 수평계, 3분할 그리드, **하단 흰색 워터마크 프레임** |
| **CCD 2004** (기본 4:3) | `CCD '04` (CCD 2004) · `GLOW` (SOFT GLOW) · `COOL` | 바랜 시안/그린 섀도 + 따뜻한 하이라이트, 블룸/할레이션, 센서 그레인·비네팅 강도 조절, **주황/레드 LED 도트 날짜 스탬프** |

### 2. 촬영·편집 공통
- **실시간 프리뷰 필터**: `AVCaptureVideoDataOutput` 픽셀 버퍼 → CoreImage(Metal) GPU 렌더링. 컬러 그레이딩은 `FilterParameters.applyPixel`(순수 Swift, 단위 테스트 대상)로 만든 32³ 3D LUT(`CIColorCube`)를 사용하므로 테스트한 픽셀 변환과 실제 결과가 동일합니다.
- **고화질 스틸 후처리**: 촬영본/갤러리 사진에 비율 크롭 → LUT → 블룸·할레이션 → 비네팅 → 그레인 → 워터마크 프레임/날짜 스탬프를 적용해 `PHPhotoLibrary`에 저장.
- **갤러리 불러오기**: `PhotosUI.PhotosPicker`로 기존 사진을 골라 현재 바디 모드/프리셋/프레임 설정을 입히고 저장.
- **노출 보정(EV -2.0 ~ +2.0, 1/3 스톱)**: `setExposureTargetBias` + 필터 파이프라인 노출 이득(`2^EV`).
- **비율**: `4:3`, `3:2`, `1:1`, `16:9` (사진 방향에 맞춰 자동 세로/가로 크롭).
- **플래시**: 자동 / 켜기 / 끄기, **셔터 타이머**: 끔 / 3초 / 10초(카운트다운 중 셔터 탭으로 취소), **전/후면 카메라 전환**.
- **탭 투 포커스 / AF 박스**: 뷰파인더를 탭하면 AF/AE 측거점 이동 + 주황 포커스 박스 표시(방향/전후면 미러링 좌표 보정).
- **최근 촬영 썸네일**: 하단 좌측 썸네일 → 탭하면 갤러리 불러오기.

### 3. DSLR 스타일 인터페이스
- **상단 DSLR 정보 LCD 바**: 바디 모드 뱃지(`LEICA M` / `CCD 2004`), 프리셋·초점거리, 시뮬레이션 셔터스피드/조리개/ISO(`1/125s F1.4 ISO 200`), 노출 보정(`EV +0.3`), 비율(`3:2`/`4:3`), 타이머·플래시·워터마크/날짜 아이콘.
- **중앙 광학 뷰파인더**: 브라이트 프레임라인(28/35/50mm) + 중앙 AF 측거점(코너 브래킷 `[ + ]`) + 탭 포커스 박스 + 전자 수평계 바(CoreMotion) + 3분할 그리드.
- **하단 물리 다이얼 컨트롤 데크**:
  - 바디 모드 스위치(`LEICA M` / `CCD 2004`) + **Q 버튼**
  - **EV 노출 보정 눈금 룰러**(`-2 … -1 … 0 … +1 … +2`, 1/3 스톱, 빨간/주황 인디케이터, 드래그 조절)
  - **모드/필름 프리셋 휠**(`STD/VIV/CHR/MONO` | `CCD '04/GLOW/COOL`, 브러시드 메탈 다이얼)
  - **Q 퀵 메뉴**: 2×4 격자 타일 — 비율 · 플래시 · 타이머 · 워터마크/날짜스탬프 · 그레인 · 비네팅 · 프레임라인 · 그리드
  - **대형 메탈 셔터 버튼**(실버/블랙 2중 링 + 레드닷) + 좌측 최근 사진 썸네일 + 우측 갤러리 불러오기/전후면 전환
- **가로 모드 대응**: `GeometryReader`로 `width > height`를 판별해 가로에서는 **좌측(상단 LCD + 뷰파인더) / 우측 세로 컨트롤 데크**로 재배치. `Info.plist`에 세로 + 좌/우 가로 방향을 모두 선언하고, 캡처 연결 회전을 `videoRotationAngle`(iOS 17+) / `videoOrientation`(iOS 16)으로 동기화합니다.

---

## 📁 프로젝트 구조

```
projects/RetroLeicaCam/
├── project.yml                     # XcodeGen 프로젝트 정의 (앱 + 단위 테스트 타깃)
├── Resources/Info.plist            # 카메라/사진 권한, 세로+가로 방향 지원
├── Sources/
│   ├── RetroLeicaCamApp.swift      # @main SwiftUI 앱
│   ├── Models.swift                # 순수 Foundation 로직(필터 파라미터·컬러 매트릭스·크롭·EV·프레임/날짜 메타데이터·레벨 계산)
│   ├── RetroFilterEngine.swift     # CoreImage/Metal 실시간·고화질 렌더링 파이프라인 (3D LUT, 블룸, 할레이션, 비네팅, 그레인)
│   ├── RetroOverlayRenderer.swift  # 라이카 하단 워터마크 프레임 · CCD LED 도트 날짜 스탬프 렌더러
│   ├── CameraManager.swift         # AVFoundation 세션·프리뷰·촬영·저장·AF/AE·회전 동기화·타이머·하드웨어 제어
│   ├── PhysicalApertureBridge.swift # iOS 27 물리 가변 조리개 Objective-C 런타임 셀렉터/KVC 브리지
│   ├── ContentView.swift           # DSLR 스타일 가로·세로 반응형 UI
│   └── GalleryImportView.swift     # PhotosPicker 갤러리 가져오기 + 필터/프레임 적용·저장
├── Tests/
│   └── RetroLeicaCamTests.swift    # 단위 테스트 40개 (필터 픽셀 변환, 크롭, 프레임/스탬프 레이아웃, EV, 회전/포커스 매핑, 물리 조리개·광학 줌·수동 노출·해상도·히스토그램 등)
└── .github/workflows/build-ios.yml # GitHub Actions 미서명 .ipa 빌드 워크플로
```

---

## 🧪 테스트

### Xcode (iOS 타깃)
```bash
xcodegen generate
xcodebuild test -project RetroLeicaCam.xcodeproj -scheme RetroLeicaCam \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

### Linux Swift 6.1 순수 로직 하네스 (이 저장소 밖 로컬 하네스로 수행)
이 개발 환경(Linux)에서는 `Models.swift`와 `Tests/RetroLeicaCamTests.swift`를 Swift 6.1 `-swift-version 5`로 컴파일해 **40개 테스트 전부 통과**를 확인했습니다. SwiftUI/AVFoundation/CoreImage 파일은 `swiftc -parse` 문법 검사를 통과했고, iOS 전용 파일(`PhysicalApertureBridge`, `RetroOverlayRenderer`, `RetroFilterEngine`, `CameraManager`)은 스텁 모듈 기반 타입 체크도 통과했습니다.

단위 테스트가 검증하는 핵심:
- **필터 픽셀 변환**: STD(중립 회색 균형), VIV(채도/선명도 상승), CHR(깊은 암부·낮은 채도·필름 톤), MONO(모든 채널 일치·고대비), CCD 2004(시안/그린 섀도·따뜻한 하이라이트), SOFT GLOW(강한 블룸·할레이션·하이라이트 리프트), COOL(쿨톤/블루 시프트)
- **그레인/비네팅 강도 클램프**, **EV 1/3 스톱 13단계 스냅·클램프·이득·라벨**, 노출 보정 픽셀 밝기 변화
- **비율 크롭**(가로 4032×3024 / 세로 3024×4032 각 4종 비율의 정확한 픽셀 영역과 중앙 정렬)
- **라이카 프레임 메타데이터**(`LEICA LUX · 35mm f/1.4`, 렌즈명, 날짜/시간) 및 **하단 프레임 레이아웃 출력 크기/정렬/비겹침**
- **CCD 날짜 스탬프** 형식(`'26 12 18` / `'04 12 18`), LED 5×7 도트 매트릭스, 우측 하단 레이아웃 경계
- **회전/가로 모드 매핑**(`videoRotationAngle` 90°/0°/180°, `videoOrientation` rawValue), **탭 포커스 좌표 변환**(세로/가로/전면 미러링), **전자 수평계 기울기 계산**(가로 ±90° 보정)
- 상단 LCD 시뮬레이션 값(`1/125s F1.4 ISO 200`, 모드별 조리개/ISO) 및 설정 요약/오버레이 토글 매핑

---

## 🛠 빌드 & CI

### GitHub Actions (`.github/workflows/build-ios.yml`)
`main` 푸시 / PR / 수동 실행 시 `macos-latest`에서 XcodeGen으로 프로젝트를 생성하고 **미서명 Release `.ipa`**를 만들어 `RetroLeicaCam-unsigned-ipa` 아티팩트로 업로드합니다.

> ⚠️ GitHub App 통합 토큰은 워크플로 파일 푸시 권한이 없어, 이 저장소의 초기 푸시에는 `.github/workflows/`가 제외되어 있습니다. GitHub 웹에서 **Add file → Create new file** 로 경로 `.github/workflows/build-ios.yml`을 만들고 로컬 파일 내용을 그대로 붙여넣어 커밋하면 CI가 활성화됩니다.

### 아이폰 설치
산출되는 `.ipa`는 **코드서명이 없는 미서명 IPA**라 아이폰에 바로 설치되지 않습니다. AltStore / Sideloadly 등으로 재서명(또는 Mac Xcode에서 서명 빌드) 후 설치하세요.

---

## ⚠️ 알려진 제한
- 이 개발 환경에는 macOS/Xcode와 실기기가 없어 **Xcode 실빌드·실기기 카메라 동작은 미검증**입니다. CoreImage 필터의 실제 색감/블룸 정도, 카메라 권한 흐름, 플래시·AF 하드웨어 동작은 CI/실기기에서 최종 확인이 필요합니다.
- iOS 27 전용 물리 조리개 API는 런타임 셀렉터/KVC 브리지로만 접근하므로 Xcode SDK 버전과 무관하게 빌드되지만, 실제 물리 조리개 동작은 iPhone 18 Pro(iOS 27+) 실기기에서만 검증할 수 있습니다. 미지원 기기에서는 `SIM` 소프트웨어 보케로 동작합니다.
- 상단 LCD의 셔터스피드/조리개/ISO는 실시간 센서 판독(`device.iso`, `device.exposureDuration`)이 들어오기 전까지 **시뮬레이션 값**(`FakeExposureMeter`)으로 표시됩니다. EV 보정은 실제 `exposureTargetBias`와 필터 이득에 모두 반영됩니다.
- 라이카 프레임라인은 뷰파인더 오버레이(저장본 미포함), 하단 워터마크 프레임과 CCD 날짜 스탬프는 저장본에 각인됩니다.
- `Grain`/`Vignette`는 CCD 모드 전용 설정이며 LEICA 모드에서는 Q 메뉴에서 흐리게 표시됩니다.
