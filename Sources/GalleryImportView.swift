import SwiftUI
import PhotosUI
import UIKit

/// 기존 갤러리 사진을 불러와 현재 바디 모드의 필터·프레임·날짜 스탬프를 입히고 저장하는 화면.
struct GalleryImportView: View {
    @Environment(\.retroPalette) private var palette
    @ObservedObject var camera: CameraManager
    @Environment(\.dismiss) private var dismiss

    @State private var selectedItem: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var processedImage: UIImage?
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var didSave = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ZStack {
                palette.bodyBlack.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        PhotosPicker(selection: $selectedItem, matching: .images, photoLibrary: .shared()) {
                            HStack(spacing: 8) {
                                Image(systemName: "photo.on.rectangle.angled")
                                Text(processedImage == nil ? "사진첩에서 사진 불러오기" : "다른 사진 고르기")
                            }
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.bodyBlack)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 8).fill(palette.amber))
                        }
                        .buttonStyle(.plain)

                        // 현재 입혀질 설정 요약 (상단 LCD 스타일)
                        HStack(spacing: 6) {
                            Circle()
                                .fill(camera.settings.bodyMode == .leica ? palette.leicaRed : palette.amber)
                                .frame(width: 6, height: 6)
                            Text(camera.settings.summaryText())
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .foregroundColor(palette.lcdAmber)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Color(hex: 0x11130E)))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color(hex: 0x3B3F33), lineWidth: 1))

                        // 아웃포커싱 F값 컨트롤 (갤러리 사진에도 방사형 보케 폴백 적용)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("아웃포커싱 F값 (배경 흐림)")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .tracking(0.5)
                                .foregroundColor(palette.textDim)
                            ApertureSelectorView(aperture: $camera.settings.apertureBlur)
                        }

                        if isLoading {
                            VStack(spacing: 8) {
                                ProgressView().tint(palette.amber)
                                Text("필터 · 프레임 적용 중…")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(palette.textDim)
                            }
                            .padding(.vertical, 40)
                        } else if let processedImage = processedImage {
                            Image(uiImage: processedImage)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: 0x2B2C30), lineWidth: 1))

                            Button {
                                save(processedImage)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: didSave ? "checkmark.circle.fill" : "square.and.arrow.down")
                                    Text(didSave ? "사진첩에 저장됨" : (isSaving ? "저장 중…" : "사진첩에 저장"))
                                }
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(palette.paperWhite)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(didSave ? Color(hex: 0x2E5B34) : palette.leicaRed)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(didSave || isSaving)
                        } else {
                            VStack(spacing: 8) {
                                Image(systemName: "photo.stack")
                                    .font(.system(size: 34, weight: .light))
                                    .foregroundColor(palette.amber.opacity(0.7))
                                Text("사진을 고르면 현재 바디 모드(LEICA M / CCD 2004)의\n필터 · 프레임 · 날짜 스탬프가 입혀집니다.")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(palette.textDim)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(.vertical, 36)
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
            .navigationTitle("GALLERY IMPORT")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .foregroundColor(palette.amber)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onChange(of: selectedItem) { newItem in
            guard let newItem = newItem else { return }
            load(item: newItem)
        }
        .onChange(of: camera.settings.apertureBlur) { _ in
            guard let sourceImage = sourceImage else { return }
            reprocess(sourceImage)
        }
    }

    private func reprocess(_ image: UIImage) {
        isLoading = true
        errorMessage = nil
        processedImage = nil
        didSave = false
        camera.processImportedImage(image) { rendered in
            self.isLoading = false
            if let rendered = rendered {
                self.processedImage = rendered
            } else {
                self.errorMessage = "필터 적용에 실패했습니다."
            }
        }
    }

    private func load(item: PhotosPickerItem) {
        isLoading = true
        errorMessage = nil
        processedImage = nil
        didSave = false

        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    await MainActor.run {
                        self.isLoading = false
                        self.errorMessage = "사진 데이터를 읽지 못했습니다."
                    }
                    return
                }
                await MainActor.run {
                    self.sourceImage = image
                    self.camera.processImportedImage(image) { rendered in
                        self.isLoading = false
                        if let rendered = rendered {
                            self.processedImage = rendered
                        } else {
                            self.errorMessage = "필터 적용에 실패했습니다."
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    self.errorMessage = "사진을 불러오지 못했습니다: \(error.localizedDescription)"
                }
            }
        }
    }

    private func save(_ image: UIImage) {
        isSaving = true
        camera.saveToLibrary(image) { success in
            isSaving = false
            if success {
                didSave = true
            } else {
                errorMessage = "사진첩에 저장하지 못했습니다. 사진 접근 권한을 확인해 주세요."
            }
        }
    }
}
