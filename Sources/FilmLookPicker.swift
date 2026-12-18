import SwiftUI

/// 후편집·4컷 포토부스에서 공통으로 쓰는 FilmLook 선택 칩 스트립.
struct FilmLookChipStrip: View {
    @Environment(\.retroPalette) private var palette
    @Binding var selection: FilmLook
    var looks: [FilmLook] = FilmLook.allCases

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(looks) { look in
                    Button {
                        selection = look
                    } label: {
                        VStack(spacing: 1) {
                            Text(look.brandLabel)
                                .font(.system(size: 7, weight: .heavy, design: .monospaced))
                                .tracking(0.4)
                                .foregroundColor(selection == look ? palette.bodyBlack.opacity(0.75) : palette.textDim)
                            Text(look.displayName)
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundColor(selection == look ? palette.bodyBlack : palette.lcdBright)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(selection == look ? palette.amber : palette.panel)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(palette.amber.opacity(selection == look ? 0.0 : 0.4), lineWidth: 0.8)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 1)
        }
    }
}

/// 0~100% 필터 강도 슬라이더 (라벨 포함)
struct FilterIntensitySlider: View {
    @Environment(\.retroPalette) private var palette
    @Binding var intensity: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text("필터 강도")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(0.5)
                    .foregroundColor(palette.textDim)
                Spacer()
                Text("\(Int(intensity.rounded()))%")
                    .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    .foregroundColor(palette.amber)
            }
            Slider(value: $intensity, in: 0...100, step: 1)
                .tint(palette.amber)
                .accessibilityLabel("필터 강도 \(Int(intensity.rounded()))퍼센트")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(hex: 0x0E0F11))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(palette.amber.opacity(0.25), lineWidth: 0.8))
        )
    }
}
