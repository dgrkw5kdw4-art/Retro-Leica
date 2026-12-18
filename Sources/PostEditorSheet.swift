import SwiftUI
import PhotosUI
import UIKit

/// 앨범 사진 후편집 시트.
/// 사진을 불러와 필름 룩(Leica·CCD·Canon·Nikon·Fuji·Kodak·개성 카메라)을 0~100% 강도로 입히고,
/// EXIF(초점거리·조리개·셔터·ISO·촬영일시)를 읽어(없으면 직접 편집) 라이카 갤러리 인화 프레임으로 저장한다.
struct PostEditorSheet: View {
    @Environment(\.retroPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var camera: CameraManager

    private let preloadedImage: UIImage?
    private let preloadedLook: FilmLook?

    @State private var selectedItem: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var sourceVersion = 0
    @State private var selectedLook: FilmLook
    @State private var intensity: Double = 100
    @State private var frameEnabled = true
    @State private var frameStyle: GalleryPrintFrameStyle = .white
    @State private var caption: String = ""
    @State private var focalField: String = ""
    @State private var apertureField: String = ""
    @State private var shutterField: String = ""
    @State private var isoField: String = ""
    @State private var captureDate: Date = Date()
    @State private var hasCaptureDate = false
    @State private var stampTimeEnabled: Bool
    @State private var stampLocationEnabled: Bool
    @State private var locationField: String = ""
    @State private var isResolvingLocation = false
    @State private var previewImage: UIImage?
    @State private var isRendering = false
    @State private var isLoadingSource = false
    @State private var isSaving = false
    @State private var didSave = false
    @State private var errorMessage: String?
    @State private var renderToken = UUID()

    init(camera: CameraManager, preloadedImage: UIImage? = nil, preloadedLook: FilmLook? = nil) {
        self.camera = camera
        self.preloadedImage = preloadedImage
        self.preloadedLook = preloadedLook
        _selectedLook = State(initialValue: preloadedLook ?? camera.settings.resolvedFilmLook)
        _stampTimeEnabled = State(initialValue: camera.settings.timeStampEnabled)
        _stampLocationEnabled = State(initialValue: camera.settings.locationStampEnabled)
        _locationField = State(initialValue: camera.settings.locationLabel ?? "")
    }

    private struct RenderKey: Equatable {
        let sourceVersion: Int
        let look: FilmLook
        let intensity: Double
        let frameEnabled: Bool
        let frameStyle: GalleryPrintFrameStyle
        let caption: String
        let focalField: String
        let apertureField: String
        let shutterField: String
        let isoField: String
        let hasCaptureDate: Bool
        let captureDate: Date
        let stampTimeEnabled: Bool
        let stampLocationEnabled: Bool
        let locationField: String
    }

    private var renderKey: RenderKey {
        RenderKey(
            sourceVersion: sourceVersion,
            look: selectedLook,
            intensity: intensity,
            frameEnabled: frameEnabled,
            frameStyle: frameStyle,
            caption: caption,
            focalField: focalField,
            apertureField: apertureField,
            shutterField: shutterField,
            isoField: isoField,
            hasCaptureDate: hasCaptureDate,
            captureDate: captureDate,
            stampTimeEnabled: stampTimeEnabled,
            stampLocationEnabled: stampLocationEnabled,
            locationField: locationField
        )
    }

    private var editedExif: PhotoEXIFMetadata {
        PhotoEXIFMetadata(
            focalLengthMM: PhotoEXIFMetadata.parseFocalLength(focalField),
            aperture: PhotoEXIFMetadata.parseAperture(apertureField),
            exposureSeconds: PhotoEXIFMetadata.parseShutter(shutterField),
            iso: PhotoEXIFMetadata.parseISO(isoField),
            captureDate: hasCaptureDate ? captureDate : nil
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                palette.bodyBlack.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        PhotosPicker(selection: $selectedItem, matching: .images, photoLibrary: .shared()) {
                            HStack(spacing: 8) {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text(sourceImage == nil ? "사진첩에서 사진 불러오기" : "다른 사진 고르기")
                            }
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.bodyBlack)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 8).fill(palette.amber))
                        }
                        .buttonStyle(.plain)

                        if isLoadingSource {
                            loadingView
                        } else if sourceImage != nil {
                            previewSection
                            FilterIntensitySlider(intensity: $intensity)
                            lookSection
                            exifSection
                            frameSection
                            saveButton
                        } else {
                            emptyHint
                        }

                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(hex: 0xFF7A6E))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("POST EDITOR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .foregroundColor(palette.amber)
                }
            }
        }
        .onAppear {
            if let preloadedImage = preloadedImage, sourceImage == nil {
                applyPreloaded(preloadedImage)
            }
        }
        .onChange(of: selectedItem) { newItem in
            guard let newItem = newItem else { return }
            load(item: newItem)
        }
        .onChange(of: renderKey) { _ in
            schedulePreview()
        }
    }

    // MARK: - Sections

    private var loadingView: some View {
        VStack(spacing: 8) {
            ProgressView().tint(palette.amber)
            Text("사진과 EXIF 정보를 읽는 중…")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.textDim)
        }
        .padding(.vertical, 40)
    }

    private var emptyHint: some View {
        VStack(spacing: 8) {
            Image(systemName: "slider.horizontal.3")
                .font(.system(size: 34, weight: .light))
                .foregroundColor(palette.amber.opacity(0.7))
            Text("사진을 고르면 필름 룩을 0~100% 강도로 입히고\nEXIF 스펙이 적힌 라이카 인화 프레임으로 저장합니다.")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(palette.textDim)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 36)
    }

    private var previewSection: some View {
        ZStack(alignment: .topTrailing) {
            if let previewImage = previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2B2C30), lineWidth: 1))
            } else if isRendering {
                VStack(spacing: 8) {
                    ProgressView().tint(palette.amber)
                    Text("미리보기 렌더링 중…")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundColor(palette.textDim)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x101113)))
            }
            if isRendering, previewImage != nil {
                ProgressView()
                    .tint(palette.amber)
                    .scaleEffect(0.7)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.55)))
                    .padding(6)
            }
        }
    }

    private var lookSection: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("FILM LOOK · \(selectedLook.brandLabel) · \(selectedLook.captionText)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.4)
                .foregroundColor(palette.textDim)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            FilmLookChipStrip(selection: $selectedLook)
        }
    }

    private var exifSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("EXIF 촬영 스펙")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(palette.textDim)
                Spacer()
                Text(editedExif.specLine.isEmpty ? "직접 입력" : editedExif.specLine)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundColor(palette.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                exifField(title: "초점거리 (mm)", placeholder: "예: 50", text: $focalField, keyboard: .decimalPad)
                exifField(title: "조리개 (f/)", placeholder: "예: 1.8", text: $apertureField, keyboard: .decimalPad)
                exifField(title: "셔터 (예: 1/125)", placeholder: "예: 1/125", text: $shutterField, keyboard: .numbersAndPunctuation)
                exifField(title: "ISO", placeholder: "예: 400", text: $isoField, keyboard: .numberPad)
            }
            if hasCaptureDate {
                DatePicker("촬영일", selection: $captureDate, displayedComponents: [.date])
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(palette.lcdBright)
                    .accentColor(palette.amber)
            } else {
                Button {
                    hasCaptureDate = true
                    captureDate = Date()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar.badge.plus")
                        Text("촬영일 없음 · 오늘 날짜로 넣기")
                    }
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.amber)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 5).fill(palette.panel))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
    }

    private func exifField(title: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(palette.textDim)
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(palette.lcdBright)
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .background(RoundedRectangle(cornerRadius: 5).fill(palette.panel))
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(palette.amber.opacity(0.3), lineWidth: 0.8))
        }
    }

    private var frameSection: some View {
        let sampleDate = hasCaptureDate ? captureDate : Date()
        let sampleStamp = StampFormatter.line(
            date: sampleDate,
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        return VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $frameEnabled) {
                Text("라이카 갤러리 인화 프레임")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
            }
            .toggleStyle(SwitchToggleStyle(tint: palette.amber))

            if frameEnabled {
                HStack(spacing: 8) {
                    ForEach(GalleryPrintFrameStyle.allCases) { style in
                        Button {
                            frameStyle = style
                        } label: {
                            HStack(spacing: 5) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hex: style.backgroundHex))
                                    .frame(width: 14, height: 14)
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(palette.amber.opacity(0.5), lineWidth: 0.6))
                                Text(style.displayTitle)
                                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                    .foregroundColor(frameStyle == style ? palette.bodyBlack : palette.lcdBright)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(frameStyle == style ? palette.amber : palette.panel)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(palette.amber.opacity(frameStyle == style ? 0.0 : 0.4), lineWidth: 0.8)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                TextField("인화 문구 (선택) — 예: 2026 겨울, 부산", text: $caption)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.lcdBright)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 6).fill(palette.panel))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.3), lineWidth: 0.8))
                Text("하단 여백에 LEICA LUX · \(editedExif.specLine.isEmpty ? selectedLook.englishName : editedExif.specLine) · 날짜\(caption.isEmpty ? "" : " · 문구")\(sampleStamp.isEmpty ? "" : " · \(sampleStamp)")가 각인됩니다.")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(palette.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider().overlay(palette.amber.opacity(0.2))

            // 시간/날짜 · 장소 각인 옵션
            Toggle(isOn: $stampTimeEnabled) {
                Text("시간/날짜 각인 (2026.12.18 22:35)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
            }
            .toggleStyle(SwitchToggleStyle(tint: palette.amber))
            Toggle(isOn: $stampLocationEnabled) {
                Text("장소 각인 (예: 부산 광안리)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
            }
            .toggleStyle(SwitchToggleStyle(tint: palette.amber))
            if stampLocationEnabled {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text("장소 텍스트")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.textDim)
                        Spacer()
                        if isResolvingLocation {
                            ProgressView().tint(palette.amber).scaleEffect(0.6)
                        }
                    }
                    TextField("예: 부산 광안리", text: $locationField)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(palette.lcdBright)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 6).fill(palette.panel))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.3), lineWidth: 0.8))
                    Text("사진의 EXIF GPS가 있으면 지역명을 자동으로 채웁니다. 위치 권한이 없거나 GPS가 없으면 직접 입력할 수 있습니다.")
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundColor(palette.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("하단 각인 미리보기: \(sampleStamp.isEmpty ? "없음 (옵션 꺼짐)" : sampleStamp)")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(sampleStamp.isEmpty ? palette.textDim : palette.amber)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: didSave ? "checkmark.circle.fill" : "square.and.arrow.down")
                Text(didSave ? "사진첩에 저장됨" : (isSaving ? "저장 중…" : "사진첩에 저장"))
            }
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(palette.paperWhite)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(didSave ? Color(hex: 0x2E5B34) : palette.leicaRed)
            )
        }
        .buttonStyle(.plain)
        .disabled(didSave || isSaving)
    }

    // MARK: - Loading

    private func applyPreloaded(_ image: UIImage) {
        sourceImage = image
        sourceVersion += 1
        errorMessage = nil
        didSave = false
        if !hasCaptureDate {
            hasCaptureDate = true
            captureDate = Date()
        }
    }

    private func applyLoaded(image: UIImage, exif: PhotoEXIFMetadata, latitude: Double? = nil, longitude: Double? = nil) {
        sourceImage = image
        sourceVersion += 1
        focalField = exif.focalLengthMM.map { value in
            abs(value - value.rounded()) < 0.05 ? "\(Int(value.rounded()))" : String(format: "%.1f", value)
        } ?? ""
        apertureField = exif.aperture.map { value in
            let text = PhotoEXIFMetadata(aperture: value).apertureText ?? ""
            return text.replacingOccurrences(of: "f/", with: "")
        } ?? ""
        shutterField = exif.exposureSeconds.map { seconds in
            ManualExposure.shutterLabel(seconds).replacingOccurrences(of: "s", with: "")
        } ?? ""
        isoField = exif.iso.map { String($0) } ?? ""
        if let date = exif.captureDate {
            captureDate = date
            hasCaptureDate = true
        } else {
            hasCaptureDate = false
        }
        // EXIF GPS 좌표가 있으면 CLGeocoder로 지역명을 자동으로 채운다.
        if let latitude = latitude, let longitude = longitude {
            isResolvingLocation = true
            LocationStampProvider.shared.resolvePlace(latitude: latitude, longitude: longitude) { label in
                self.isResolvingLocation = false
                if let label = label, !label.isEmpty {
                    self.locationField = label
                }
            }
        }
        didSave = false
        errorMessage = nil
        isLoadingSource = false
    }

    private func load(item: PhotosPickerItem) {
        isLoadingSource = true
        errorMessage = nil
        didSave = false
        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    await MainActor.run {
                        self.isLoadingSource = false
                        self.errorMessage = "사진 데이터를 읽지 못했습니다."
                    }
                    return
                }
                let loaded = PhotoMetadataLoader.load(from: data)
                await MainActor.run {
                    self.applyLoaded(
                        image: image,
                        exif: loaded.metadata,
                        latitude: loaded.latitude,
                        longitude: loaded.longitude
                    )
                }
            } catch {
                await MainActor.run {
                    self.isLoadingSource = false
                    self.errorMessage = "사진을 불러오지 못했습니다: \(error.localizedDescription)"
                }
            }
        }
    }

    // MARK: - Rendering / Saving

    private func schedulePreview() {
        guard let image = sourceImage else {
            previewImage = nil
            return
        }
        let token = UUID()
        renderToken = token
        let look = selectedLook
        let amount = intensity / 100.0
        let useFrame = frameEnabled
        let style = frameStyle
        let exif = editedExif
        let captionText = caption
        let date = hasCaptureDate ? captureDate : Date()
        let stampLine = StampFormatter.line(
            date: date,
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        let grain = camera.settings.ccdGrainStrength
        let vignette = camera.settings.ccdVignetteStrength
        isRendering = true
        DispatchQueue.global(qos: .userInitiated).async {
            let rendered = PostEditorRenderer.render(
                image: image,
                look: look,
                intensity: amount,
                grainStrength: grain,
                vignetteStrength: vignette,
                exif: exif,
                frameEnabled: useFrame,
                style: style,
                caption: captionText,
                date: date,
                stampLine: stampLine,
                maxDimension: 1400
            )
            DispatchQueue.main.async {
                guard self.renderToken == token else { return }
                self.previewImage = rendered
                self.isRendering = false
                if rendered == nil {
                    self.errorMessage = "미리보기 렌더링에 실패했습니다."
                }
            }
        }
    }

    private func save() {
        guard let image = sourceImage, !isSaving else { return }
        isSaving = true
        errorMessage = nil
        didSave = false
        let look = selectedLook
        let amount = intensity / 100.0
        let useFrame = frameEnabled
        let style = frameStyle
        let exif = editedExif
        let captionText = caption
        let date = hasCaptureDate ? captureDate : Date()
        let stampLine = StampFormatter.line(
            date: date,
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        let grain = camera.settings.ccdGrainStrength
        let vignette = camera.settings.ccdVignetteStrength
        DispatchQueue.global(qos: .userInitiated).async {
            let finalImage = PostEditorRenderer.render(
                image: image,
                look: look,
                intensity: amount,
                grainStrength: grain,
                vignetteStrength: vignette,
                exif: exif,
                frameEnabled: useFrame,
                style: style,
                caption: captionText,
                date: date,
                stampLine: stampLine,
                maxDimension: nil
            )
            DispatchQueue.main.async {
                guard let finalImage = finalImage else {
                    self.isSaving = false
                    self.errorMessage = "최종 이미지를 만들지 못했습니다."
                    return
                }
                self.camera.saveToLibrary(finalImage) { success in
                    self.isSaving = false
                    if success {
                        self.didSave = true
                    } else {
                        self.errorMessage = "사진첩에 저장하지 못했습니다. 사진 접근 권한을 확인해 주세요."
                    }
                }
            }
        }
    }
}

/// PostEditorSheet 전용 백그라운드 렌더러 (필터 강도 블렌딩 → 라이카 인화 프레임).
enum PostEditorRenderer {
    static func render(
        image: UIImage,
        look: FilmLook,
        intensity: Double,
        grainStrength: Double,
        vignetteStrength: Double,
        exif: PhotoEXIFMetadata,
        frameEnabled: Bool,
        style: GalleryPrintFrameStyle,
        caption: String,
        date: Date,
        stampLine: String = "",
        maxDimension: CGFloat?
    ) -> UIImage? {
        guard let edited = RetroFilterEngine.shared.renderEdited(
            image: image,
            look: look,
            intensity: intensity,
            grainStrength: grainStrength,
            vignetteStrength: vignetteStrength,
            maxDimension: maxDimension
        ) else {
            return nil
        }
        guard frameEnabled else { return edited }
        // 폴라로이드 SX-70 룩은 즉석 화이트 하단 여백 프레임이 자동으로 어울린다.
        if look.isInstantFilm {
            let polaroidMetadata = PolaroidFrameMetadata.make(caption: caption, date: date, stampLine: stampLine)
            return PolaroidFrameRenderer.compose(photo: edited, metadata: polaroidMetadata)
        }
        let metadata = GalleryPrintMetadata.make(
            exif: exif,
            look: look,
            caption: caption,
            date: date,
            stampLine: stampLine
        )
        return GalleryPrintRenderer.compose(photo: edited, metadata: metadata, style: style)
    }
}
