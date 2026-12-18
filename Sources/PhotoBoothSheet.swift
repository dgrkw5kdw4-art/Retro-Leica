import SwiftUI
import PhotosUI
import UIKit

/// 4컷 포토부스 시트 (2×2 · 1×4 스트립).
/// 앨범 또는 앱 필름 롤에서 4장을 고르고, 필름 룩·강도·프레임(화이트/매트 블랙)·문구를 정해 고해상도로 합성·저장한다.
struct PhotoBoothSheet: View {
    @Environment(\.retroPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var camera: CameraManager

    enum BoothSource: String, CaseIterable, Identifiable {
        case album
        case filmRoll

        var id: String { rawValue }
        var title: String {
            switch self {
            case .album: return "앨범"
            case .filmRoll: return "필름 롤"
            }
        }
        var symbolName: String {
            switch self {
            case .album: return "photo.on.rectangle"
            case .filmRoll: return "film"
            }
        }
    }

    private struct BoothKey: Equatable {
        let selectionVersion: Int
        let look: FilmLook
        let intensity: Double
        let layoutMode: PhotoBoothLayoutMode
        let frameStyle: PhotoBoothFrameStyle
        let caption: String
        let stampTimeEnabled: Bool
        let stampLocationEnabled: Bool
        let locationField: String
    }

    @State private var source: BoothSource = .album
    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var selectedImages: [UIImage]
    @State private var selectionVersion = 0
    @State private var boothLook: FilmLook
    @State private var intensity: Double = 100
    @State private var layoutMode: PhotoBoothLayoutMode = .grid2x2
    @State private var frameStyle: PhotoBoothFrameStyle = .white
    @State private var caption: String = ""
    @State private var stampTimeEnabled: Bool
    @State private var stampLocationEnabled: Bool
    @State private var locationField: String
    @State private var rollItems: [FilmRollItem] = []
    @State private var previewImage: UIImage?
    @State private var isRendering = false
    @State private var isSaving = false
    @State private var didSave = false
    @State private var errorMessage: String?
    @State private var renderToken = UUID()

    init(camera: CameraManager, preselectedImage: UIImage? = nil, preselectedLook: FilmLook? = nil) {
        self.camera = camera
        _boothLook = State(initialValue: preselectedLook ?? camera.settings.resolvedFilmLook)
        _selectedImages = State(initialValue: preselectedImage.map { [$0] } ?? [])
        _stampTimeEnabled = State(initialValue: camera.settings.timeStampEnabled)
        _stampLocationEnabled = State(initialValue: camera.settings.locationStampEnabled)
        _locationField = State(initialValue: camera.settings.locationLabel ?? "")
    }

    private var boothKey: BoothKey {
        BoothKey(
            selectionVersion: selectionVersion,
            look: boothLook,
            intensity: intensity,
            layoutMode: layoutMode,
            frameStyle: frameStyle,
            caption: caption,
            stampTimeEnabled: stampTimeEnabled,
            stampLocationEnabled: stampLocationEnabled,
            locationField: locationField
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                palette.bodyBlack.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        slotsSection
                        sourceSection
                        layoutSection
                        FilterIntensitySlider(intensity: $intensity)
                        lookSection
                        captionSection
                        previewSection
                        saveButton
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
            .navigationTitle("4-CUT PHOTO BOOTH")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .foregroundColor(palette.amber)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("비우기") {
                        selectedImages = []
                        selectionVersion += 1
                        didSave = false
                    }
                    .foregroundColor(selectedImages.isEmpty ? palette.textDim : palette.amber)
                    .disabled(selectedImages.isEmpty)
                }
            }
        }
        .onAppear {
            rollItems = FilmRollStore.shared.reload().filter { $0.kind == .photo }
            if !selectedImages.isEmpty {
                schedulePreview()
            }
        }
        .onChange(of: pickerItems) { items in
            guard !items.isEmpty else { return }
            loadPickerItems(items)
        }
        .onChange(of: boothKey) { _ in
            schedulePreview()
        }
    }

    // MARK: - Sections

    private var slotsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("네 컷 선택")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(palette.textDim)
                Spacer()
                Text("\(selectedImages.count) / 4")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundColor(selectedImages.count == 4 ? palette.amber : palette.textDim)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(0..<4, id: \.self) { index in
                    slotView(index: index)
                }
            }
        }
    }

    @ViewBuilder
    private func slotView(index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            if index < selectedImages.count {
                Image(uiImage: selectedImages[index])
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 104)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.55), lineWidth: 1))
                Button {
                    guard index < selectedImages.count else { return }
                    selectedImages.remove(at: index)
                    selectionVersion += 1
                    didSave = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color.white)
                        .background(Circle().fill(Color.black.opacity(0.65)))
                }
                .buttonStyle(.plain)
                .padding(4)
                .accessibilityLabel("\(index + 1)번째 컷 빼기")
            } else {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(palette.amber.opacity(0.32), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .frame(maxWidth: .infinity)
                    .frame(height: 104)
                    .overlay(
                        VStack(spacing: 2) {
                            Text("\(index + 1)")
                                .font(.system(size: 16, weight: .black, design: .monospaced))
                                .foregroundColor(palette.textDim.opacity(0.8))
                            Image(systemName: "plus")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(palette.textDim.opacity(0.6))
                        }
                    )
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x121316)))
            }
        }
    }

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                ForEach(BoothSource.allCases) { item in
                    Button {
                        source = item
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: item.symbolName)
                                .font(.system(size: 10, weight: .bold))
                            Text(item.title)
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(source == item ? palette.bodyBlack : palette.lcdBright)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(source == item ? palette.amber : palette.panel)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(palette.amber.opacity(source == item ? 0.0 : 0.4), lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if source == .album {
                PhotosPicker(
                    selection: $pickerItems,
                    maxSelectionCount: 4,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    HStack(spacing: 8) {
                        Image(systemName: "photo.stack")
                        Text("앨범에서 4장 고르기 (최대 4장)")
                    }
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.bodyBlack)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 8).fill(palette.amber))
                }
                .buttonStyle(.plain)
            } else {
                if rollItems.isEmpty {
                    Text("필름 롤에 사진이 없습니다. 카메라로 찍은 사진이 여기에 모입니다.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(palette.textDim)
                        .padding(.vertical, 10)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 5), count: 4), spacing: 5) {
                        ForEach(Array(rollItems.prefix(24))) { item in
                            Button {
                                addRollItem(item)
                            } label: {
                                ZStack(alignment: .bottomTrailing) {
                                    if let thumb = UIImage(contentsOfFile: FilmRollStore.shared.thumbnailURL(for: item).path) {
                                        Image(uiImage: thumb)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 62)
                                            .clipped()
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                    } else {
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(palette.panel)
                                            .frame(height: 62)
                                    }
                                    Text(item.filterName)
                                        .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                                        .foregroundColor(palette.lcdBright)
                                        .padding(.horizontal, 3)
                                        .padding(.vertical, 1.5)
                                        .background(RoundedRectangle(cornerRadius: 2).fill(Color.black.opacity(0.65)))
                                        .padding(2)
                                }
                                .overlay(RoundedRectangle(cornerRadius: 4).stroke(palette.amber.opacity(0.35), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
    }

    private var layoutSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("레이아웃 · 프레임")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.5)
                .foregroundColor(palette.textDim)
            HStack(spacing: 6) {
                ForEach(PhotoBoothLayoutMode.allCases) { mode in
                    Button {
                        layoutMode = mode
                    } label: {
                        VStack(spacing: 1) {
                            Image(systemName: mode == .grid2x2 ? "square.grid.2x2" : "rectangle.grid.1x2")
                                .font(.system(size: 11, weight: .bold))
                            Text(mode.displayTitle)
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        }
                        .foregroundColor(layoutMode == mode ? palette.bodyBlack : palette.lcdBright)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(layoutMode == mode ? palette.amber : palette.panel)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(palette.amber.opacity(layoutMode == mode ? 0.0 : 0.4), lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 6) {
                ForEach(PhotoBoothFrameStyle.allCases) { style in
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
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
    }

    private var lookSection: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("일괄 필터 · \(boothLook.brandLabel) · \(boothLook.captionText)")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .tracking(0.4)
                .foregroundColor(palette.textDim)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            FilmLookChipStrip(selection: $boothLook)
        }
    }

    private var captionSection: some View {
        let sampleStamp = StampFormatter.line(
            date: Date(),
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        return VStack(alignment: .leading, spacing: 8) {
            TextField("하단 문구 (선택) — 예: 겨울 나들이, 부산", text: $caption)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.lcdBright)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 6).fill(palette.panel))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.3), lineWidth: 0.8))

            Toggle(isOn: $stampTimeEnabled) {
                Text("시간/날짜 각인")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
            }
            .toggleStyle(SwitchToggleStyle(tint: palette.amber))
            Toggle(isOn: $stampLocationEnabled) {
                Text("장소 각인")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(palette.lcdBright)
            }
            .toggleStyle(SwitchToggleStyle(tint: palette.amber))
            if stampLocationEnabled {
                TextField("장소 텍스트 (예: 부산 광안리)", text: $locationField)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.lcdBright)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 6).fill(palette.panel))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.3), lineWidth: 0.8))
            }
            Text("하단 각인: \(sampleStamp.isEmpty ? "없음 (옵션 꺼짐)" : sampleStamp)")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(sampleStamp.isEmpty ? palette.textDim : palette.amber)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
    }

    private var previewSection: some View {
        ZStack(alignment: .topTrailing) {
            if let previewImage = previewImage {
                Image(uiImage: previewImage)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2B2C30), lineWidth: 1))
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "rectangle.stack.badge.plus")
                        .font(.system(size: 30, weight: .light))
                        .foregroundColor(palette.amber.opacity(0.7))
                    Text(selectedImages.count == 4 ? "미리보기를 만드는 중…" : "4장을 모두 고르면 4컷 미리보기가 나타납니다.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(palette.textDim)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 46)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color(hex: 0x101113)))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2B2C30), lineWidth: 1))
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

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: didSave ? "checkmark.circle.fill" : "square.and.arrow.down")
                Text(didSave ? "사진첩에 저장됨" : (isSaving ? "고해상도 합성 중…" : "4컷 고해상도 저장"))
            }
            .font(.system(size: 14, weight: .bold, design: .monospaced))
            .foregroundColor(palette.paperWhite)
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(didSave ? Color(hex: 0x2E5B34) : (selectedImages.count == 4 ? palette.leicaRed : Color(hex: 0x2A2B2E)))
            )
        }
        .buttonStyle(.plain)
        .disabled(didSave || isSaving || selectedImages.count != 4)
    }

    // MARK: - Loading / Actions

    private func loadPickerItems(_ items: [PhotosPickerItem]) {
        let targets = Array(items.prefix(4))
        errorMessage = nil
        didSave = false
        Task {
            var loaded: [UIImage] = []
            for item in targets {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    loaded.append(image)
                }
            }
            await MainActor.run {
                if loaded.isEmpty {
                    self.errorMessage = "사진을 불러오지 못했습니다."
                } else {
                    self.selectedImages = Array(loaded.prefix(4))
                    self.selectionVersion += 1
                }
            }
        }
    }

    private func addRollItem(_ item: FilmRollItem) {
        guard selectedImages.count < 4 else {
            errorMessage = "4컷이 모두 채워졌습니다. 한 컷을 빼고 다시 골라 주세요."
            return
        }
        let url = FilmRollStore.shared.imageURL(for: item)
        guard let image = UIImage(contentsOfFile: url.path) else {
            errorMessage = "필름 롤 사진을 읽지 못했습니다."
            return
        }
        selectedImages.append(image)
        selectionVersion += 1
        didSave = false
        errorMessage = nil
    }

    // MARK: - Rendering / Saving

    private func schedulePreview() {
        guard selectedImages.count == 4 else {
            previewImage = nil
            return
        }
        let token = UUID()
        renderToken = token
        let images = selectedImages
        let look = boothLook
        let amount = intensity / 100.0
        let mode = layoutMode
        let style = frameStyle
        let captionText = caption
        let grain = camera.settings.ccdGrainStrength
        let vignette = camera.settings.ccdVignetteStrength
        let date = Date()
        let stampLine = StampFormatter.line(
            date: date,
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        isRendering = true
        DispatchQueue.global(qos: .userInitiated).async {
            let rendered = PhotoBoothComposer.render(
                images: images,
                look: look,
                intensity: amount,
                grainStrength: grain,
                vignetteStrength: vignette,
                mode: mode,
                style: style,
                caption: captionText,
                date: date,
                stampLine: stampLine,
                cellWidth: 220,
                cellHeight: 275,
                maxDimension: 480
            )
            DispatchQueue.main.async {
                guard self.renderToken == token else { return }
                self.previewImage = rendered
                self.isRendering = false
                if rendered == nil {
                    self.errorMessage = "미리보기 합성에 실패했습니다."
                }
            }
        }
    }

    private func save() {
        guard selectedImages.count == 4, !isSaving else { return }
        isSaving = true
        errorMessage = nil
        didSave = false
        let images = selectedImages
        let look = boothLook
        let amount = intensity / 100.0
        let mode = layoutMode
        let style = frameStyle
        let captionText = caption
        let grain = camera.settings.ccdGrainStrength
        let vignette = camera.settings.ccdVignetteStrength
        let date = Date()
        let stampLine = StampFormatter.line(
            date: date,
            calendar: DateStampFormatter.defaultCalendar(),
            place: locationField,
            includeTime: stampTimeEnabled,
            includeLocation: stampLocationEnabled
        )
        DispatchQueue.global(qos: .userInitiated).async {
            let finalImage = PhotoBoothComposer.render(
                images: images,
                look: look,
                intensity: amount,
                grainStrength: grain,
                vignetteStrength: vignette,
                mode: mode,
                style: style,
                caption: captionText,
                date: date,
                stampLine: stampLine,
                cellWidth: 1080,
                cellHeight: 1350,
                maxDimension: 1600
            )
            DispatchQueue.main.async {
                guard let finalImage = finalImage else {
                    self.isSaving = false
                    self.errorMessage = "4컷 이미지를 합성하지 못했습니다."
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

/// 4장에 필름 룩을 일괄 적용(강도 블렌딩 포함)한 뒤 4컷 레이아웃으로 합성한다.
enum PhotoBoothComposer {
    static func render(
        images: [UIImage],
        look: FilmLook,
        intensity: Double,
        grainStrength: Double,
        vignetteStrength: Double,
        mode: PhotoBoothLayoutMode,
        style: PhotoBoothFrameStyle,
        caption: String,
        date: Date,
        stampLine: String = "",
        cellWidth: Int,
        cellHeight: Int,
        maxDimension: CGFloat?
    ) -> UIImage? {
        guard images.count == 4 else { return nil }
        var edited: [UIImage] = []
        for image in images {
            guard let graded = RetroFilterEngine.shared.renderEdited(
                image: image,
                look: look,
                intensity: intensity,
                grainStrength: grainStrength,
                vignetteStrength: vignetteStrength,
                maxDimension: maxDimension
            ) else {
                return nil
            }
            edited.append(graded)
        }
        let metadata = PhotoBoothMetadata.make(date: date, caption: caption, look: look, stampLine: stampLine)
        return PhotoBoothRenderer.compose(
            images: edited,
            mode: mode,
            style: style,
            metadata: metadata,
            cellWidth: cellWidth,
            cellHeight: cellHeight
        )
    }
}
