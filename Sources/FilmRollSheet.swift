import SwiftUI
import UIKit

/// 필름 롤 · 밀착 인화지(Contact Sheet) 시트.
/// 앱으로 찍은 사진/동영상의 썸네일과 촬영 스펙(렌즈·조리개·셔터·ISO·필터)을 35mm 퍼포레이션 감성의
/// 밀착 인화지 그리드로 보여 주고, ★ 베스트 컷 필터 · 크게 보기 · 후편집 · 4컷 포토부스 · 삭제를 지원한다.
struct FilmRollSheet: View {
    @Environment(\.retroPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var camera: CameraManager

    struct EditorRequest: Identifiable {
        let id = UUID()
        let image: UIImage?
        let look: FilmLook?
    }

    struct BoothRequest: Identifiable {
        let id = UUID()
        let image: UIImage?
        let look: FilmLook?
    }

    @State private var items: [FilmRollItem] = []
    @State private var favoritesOnly = false
    @State private var selectedItem: FilmRollItem?
    @State private var editorRequest: EditorRequest?
    @State private var boothRequest: BoothRequest?
    @State private var errorMessage: String?

    private let store = FilmRollStore.shared

    private var visibleItems: [FilmRollItem] {
        favoritesOnly ? items.filter { $0.isFavorite } : items
    }

    var body: some View {
        NavigationStack {
            ZStack {
                palette.bodyBlack.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 12) {
                        headerRow
                        if visibleItems.isEmpty {
                            emptyState
                        } else {
                            contactSheet
                        }
                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Color(hex: 0xFF7A6E))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(14)
                }

                if let selectedItem = selectedItem {
                    detailOverlay(for: selectedItem)
                }
            }
            .navigationTitle("FILM ROLL")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .foregroundColor(palette.amber)
                }
            }
        }
        .onAppear {
            reloadItems()
        }
        .sheet(item: $editorRequest) { request in
            PostEditorSheet(camera: camera, preloadedImage: request.image, preloadedLook: request.look)
                .environment(\.retroPalette, RetroPalette(theme: (request.look ?? camera.settings.resolvedFilmLook).brandTheme))
        }
        .sheet(item: $boothRequest) { request in
            PhotoBoothSheet(camera: camera, preselectedImage: request.image, preselectedLook: request.look)
                .environment(\.retroPalette, RetroPalette(theme: (request.look ?? camera.settings.resolvedFilmLook).brandTheme))
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("ROLL 001 · 35mm CONTACT SHEET")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(palette.lcdBright)
                    Text("\(items.count) CUTS · BEST ★ \(items.filter { $0.isFavorite }.count)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundColor(palette.amber)
                }
                Spacer()
                Button {
                    favoritesOnly.toggle()
                } label: {
                    Text(favoritesOnly ? "★ 베스트만" : "☆ 전체")
                        .font(.system(size: 10, weight: .heavy, design: .monospaced))
                        .foregroundColor(favoritesOnly ? palette.bodyBlack : palette.lcdBright)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(favoritesOnly ? palette.amber : palette.panel)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(palette.amber.opacity(favoritesOnly ? 0.0 : 0.45), lineWidth: 0.8)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(favoritesOnly ? "전체 컷 보기" : "베스트 컷만 보기")
            }
            HStack(spacing: 8) {
                Button {
                    editorRequest = EditorRequest(image: nil, look: camera.settings.resolvedFilmLook)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 10, weight: .bold))
                        Text("후편집")
                            .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    }
                    .foregroundColor(palette.lcdBright)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 6).fill(palette.panel))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.45), lineWidth: 0.8))
                }
                .buttonStyle(.plain)
                Button {
                    boothRequest = BoothRequest(image: nil, look: camera.settings.resolvedFilmLook)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 10, weight: .bold))
                        Text("4컷 포토부스")
                            .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    }
                    .foregroundColor(palette.bodyBlack)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 6).fill(palette.amber))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: favoritesOnly ? "star" : "film")
                .font(.system(size: 34, weight: .light))
                .foregroundColor(palette.amber.opacity(0.7))
            Text(favoritesOnly ? "★ 표시한 베스트 컷이 아직 없습니다." : "아직 필름 롤이 비어 있습니다.\n카메라로 사진이나 동영상을 찍으면 스펙과 함께 여기에 모입니다.")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(palette.textDim)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 44)
    }

    // MARK: - Contact Sheet

    private var contactSheet: some View {
        VStack(spacing: 0) {
            FilmPerforationStrip(count: 16)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 12) {
                ForEach(Array(visibleItems.enumerated()), id: \.element.id) { index, item in
                    contactCell(item: item, index: index)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 12)
            .background(Color(hex: 0x141518))
            FilmPerforationStrip(count: 16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.28), lineWidth: 0.8))
    }

    @ViewBuilder
    private func contactCell(item: FilmRollItem, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            ZStack(alignment: .topTrailing) {
                Button {
                    selectedItem = item
                } label: {
                    ZStack(alignment: .bottomLeading) {
                        if let thumb = thumbnailImage(for: item) {
                            Image(uiImage: thumb)
                                .resizable()
                                .scaledToFill()
                                .frame(maxWidth: .infinity)
                                .frame(height: 96)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        } else {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(palette.panel)
                                .frame(height: 96)
                                .overlay(
                                    Image(systemName: item.kind == .video ? "video" : "photo")
                                        .foregroundColor(palette.textDim)
                                )
                        }
                        if item.kind == .video {
                            HStack(spacing: 3) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 6.5, weight: .bold))
                                Text(CamcorderTimecode.format(seconds: item.durationSeconds ?? 0))
                                    .font(.system(size: 7.5, weight: .heavy, design: .monospaced))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 3).fill(Color.black.opacity(0.7)))
                            .padding(3)
                        }
                    }
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(hex: 0xEDE7D8).opacity(0.22), lineWidth: 0.8))
                }
                .buttonStyle(.plain)

                Button {
                    toggleFavorite(item)
                } label: {
                    Image(systemName: item.isFavorite ? "star.fill" : "star")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(item.isFavorite ? palette.amber : Color.white.opacity(0.82))
                        .padding(3)
                        .background(Circle().fill(Color.black.opacity(0.55)))
                }
                .buttonStyle(.plain)
                .padding(3)
                .accessibilityLabel(item.isFavorite ? "베스트 컷 해제" : "베스트 컷 표시")
            }
            Text(String(format: "%02dA", index + 1))
                .font(.system(size: 8, weight: .heavy, design: .monospaced))
                .foregroundColor(palette.amber)
            Text(item.filterName)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(palette.lcdBright)
                .lineLimit(1)
            Text("\(item.focalLengthMM)mm · \(item.apertureLabel)")
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.textDim)
                .lineLimit(1)
            Text("\(item.shutterLabel) · \(item.isoLabel)")
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.textDim)
                .lineLimit(1)
        }
    }

    // MARK: - Detail Overlay (크게 보기 · 후편집 · 4컷 · 삭제)

    @ViewBuilder
    private func detailOverlay(for item: FilmRollItem) -> some View {
        ZStack {
            Color.black.opacity(0.86).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 12) {
                    HStack {
                        Text(item.kind == .video ? "VIDEO · \(CamcorderTimecode.format(seconds: item.durationSeconds ?? 0))" : "PHOTO")
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .foregroundColor(palette.amber)
                        Spacer()
                        Button {
                            selectedItem = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(palette.lcdBright)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("닫기")
                    }

                    if item.kind == .video {
                        if let thumb = thumbnailImage(for: item) {
                            Image(uiImage: thumb)
                                .resizable()
                                .scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    Image(systemName: "play.circle.fill")
                                        .font(.system(size: 46, weight: .bold))
                                        .foregroundColor(.white.opacity(0.9))
                                )
                        }
                    } else if let full = fullImage(for: item) {
                        Image(uiImage: full)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else if let thumb = thumbnailImage(for: item) {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(palette.amber)
                                .frame(width: 6, height: 6)
                            Text("\(item.lookName) · \(item.lensName)")
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(palette.lcdBright)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        Text("\(item.focalLengthMM)mm · \(item.apertureLabel) · \(item.shutterLabel) · \(item.isoLabel)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(palette.amber)
                        Text(DateStampFormatter.leicaDateText(for: item.createdAt, calendar: DateStampFormatter.defaultCalendar()) + " " + DateStampFormatter.leicaTimeText(for: item.createdAt, calendar: DateStampFormatter.defaultCalendar()))
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(palette.textDim)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color(hex: 0x121316)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))

                    HStack(spacing: 8) {
                        Button {
                            toggleFavorite(item)
                            selectedItem = store.item(withID: item.id)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: item.isFavorite ? "star.fill" : "star")
                                Text(item.isFavorite ? "베스트" : "★ 표시")
                            }
                            .font(.system(size: 10, weight: .heavy, design: .monospaced))
                            .foregroundColor(item.isFavorite ? palette.bodyBlack : palette.lcdBright)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 6).fill(item.isFavorite ? palette.amber : palette.panel))
                        }
                        .buttonStyle(.plain)
                    }

                    if item.kind == .photo {
                        HStack(spacing: 8) {
                            Button {
                                openEditor(for: item)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "slider.horizontal.3")
                                    Text("후편집")
                                }
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(palette.bodyBlack)
                                .padding(.vertical, 11)
                                .frame(maxWidth: .infinity)
                                .background(RoundedRectangle(cornerRadius: 7).fill(palette.amber))
                            }
                            .buttonStyle(.plain)

                            Button {
                                openBooth(for: item)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "square.grid.2x2")
                                    Text("4컷에 넣기")
                                }
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(palette.lcdBright)
                                .padding(.vertical, 11)
                                .frame(maxWidth: .infinity)
                                .background(RoundedRectangle(cornerRadius: 7).fill(palette.panel))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.amber.opacity(0.45), lineWidth: 0.8))
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Button {
                            openBooth(for: item)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "square.grid.2x2")
                                Text("썸네일로 4컷에 넣기")
                            }
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                            .foregroundColor(palette.lcdBright)
                            .padding(.vertical, 11)
                            .frame(maxWidth: .infinity)
                            .background(RoundedRectangle(cornerRadius: 7).fill(palette.panel))
                            .overlay(RoundedRectangle(cornerRadius: 7).stroke(palette.amber.opacity(0.45), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        delete(item)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "trash")
                            Text("이 컷 삭제")
                        }
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .foregroundColor(Color(hex: 0xFF7A6E))
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(RoundedRectangle(cornerRadius: 7).fill(Color(hex: 0x2A1516)))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(hex: 0xFF7A6E).opacity(0.45), lineWidth: 0.8))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
        }
    }

    // MARK: - Store Actions

    private func reloadItems() {
        items = store.reload()
    }

    private func thumbnailImage(for item: FilmRollItem) -> UIImage? {
        UIImage(contentsOfFile: store.thumbnailURL(for: item).path)
    }

    private func fullImage(for item: FilmRollItem) -> UIImage? {
        UIImage(contentsOfFile: store.imageURL(for: item).path)
    }

    private func toggleFavorite(_ item: FilmRollItem) {
        _ = store.toggleFavorite(id: item.id)
        reloadItems()
    }

    private func delete(_ item: FilmRollItem) {
        _ = store.delete(id: item.id)
        selectedItem = nil
        reloadItems()
    }

    private func openEditor(for item: FilmRollItem) {
        guard let image = fullImage(for: item) else {
            errorMessage = "사진 파일을 읽지 못했습니다."
            return
        }
        let look = FilmLook(rawValue: item.lookID) ?? camera.settings.resolvedFilmLook
        selectedItem = nil
        editorRequest = EditorRequest(image: image, look: look)
    }

    private func openBooth(for item: FilmRollItem) {
        let image = item.kind == .photo ? fullImage(for: item) : thumbnailImage(for: item)
        guard let image = image else {
            errorMessage = "사진 파일을 읽지 못했습니다."
            return
        }
        let look = FilmLook(rawValue: item.lookID) ?? camera.settings.resolvedFilmLook
        selectedItem = nil
        boothRequest = BoothRequest(image: image, look: look)
    }
}

/// 35mm 필름 퍼포레이션(구멍) 감성 스트립
struct FilmPerforationStrip: View {
    let count: Int

    var body: some View {
        HStack(spacing: 7) {
            ForEach(0..<count, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color(hex: 0x0A0A0C))
                    .frame(width: 13, height: 9)
                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(Color(hex: 0xEDE7D8).opacity(0.5), lineWidth: 0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(Color(hex: 0x1C1D20))
    }
}
