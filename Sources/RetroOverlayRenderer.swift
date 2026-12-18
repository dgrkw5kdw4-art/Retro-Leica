import Foundation
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}

/// 라이카 스타일 하단 화이트 워터마크 프레임 렌더러.
/// `LeicaFrameLayout`(Models.swift, 단위 테스트 대상)의 픽셀 좌표를 그대로 사용해 그린다.
enum LeicaFrameRenderer {

    static let redDotColor = UIColor(hex: 0xD92B2B)
    static let inkColor = UIColor(hex: 0x17181A)
    static let subInkColor = UIColor(hex: 0x55575C)

    static func compose(photo: UIImage, metadata: LeicaFrameMetadata) -> UIImage {
        let photoWidth = Int(photo.size.width.rounded())
        let photoHeight = Int(photo.size.height.rounded())
        guard photoWidth > 0, photoHeight > 0 else { return photo }

        let layout = LeicaFrameLayout.make(photoWidth: photoWidth, photoHeight: photoHeight)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: layout.outputWidth, height: layout.outputHeight),
            format: format
        )

        return renderer.image { context in
            let ctx = context.cgContext

            // 웜 화이트 하단 여백 + 상단 사진
            UIColor(hex: layout.footerBackgroundHex).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: layout.outputWidth, height: layout.outputHeight))
            photo.draw(in: CGRect(x: 0, y: 0, width: layout.photoWidth, height: layout.photoHeight))

            // 사진과 여백 사이 얇은 구분선
            UIColor(hex: 0xE3DED3).setFill()
            ctx.fill(CGRect(
                x: 0,
                y: layout.photoHeight,
                width: layout.outputWidth,
                height: max(1, layout.footerHeight / 40)
            ))

            // 레드닷 포인트
            redDotColor.setFill()
            ctx.fillEllipse(in: CGRect(
                x: layout.redDotRect.x,
                y: layout.redDotRect.y,
                width: layout.redDotRect.width,
                height: layout.redDotRect.height
            ))

            // "LEICA LUX · 35mm f/1.4" / 렌즈명 / 촬영 날짜 / "35mm · STD"
            drawText(
                metadata.signature,
                in: layout.signatureRect,
                fontSize: CGFloat(layout.signatureFontSize),
                weight: .semibold,
                color: inkColor,
                alignment: .left,
                tracking: CGFloat(layout.signatureFontSize) * 0.045,
                monospaced: false
            )
            drawText(
                metadata.secondaryLine,
                in: layout.secondaryRect,
                fontSize: CGFloat(layout.secondaryFontSize),
                weight: .medium,
                color: subInkColor,
                alignment: .left,
                tracking: CGFloat(layout.secondaryFontSize) * 0.06,
                monospaced: false
            )
            drawText(
                metadata.dateText,
                in: layout.dateRect,
                fontSize: CGFloat(layout.dateFontSize),
                weight: .semibold,
                color: inkColor,
                alignment: .right,
                tracking: 0,
                monospaced: true
            )
            drawText(
                metadata.rightBottomText,
                in: layout.presetRect,
                fontSize: CGFloat(layout.presetFontSize),
                weight: .medium,
                color: subInkColor,
                alignment: .right,
                tracking: 1.0,
                monospaced: true
            )
        }
    }

    private static func drawText(
        _ text: String,
        in rect: PixelRect,
        fontSize: CGFloat,
        weight: UIFont.Weight,
        color: UIColor,
        alignment: NSTextAlignment,
        tracking: CGFloat,
        monospaced: Bool
    ) {
        let font: UIFont
        if monospaced {
            font = UIFont.monospacedDigitSystemFont(ofSize: fontSize, weight: weight)
        } else {
            font = UIFont.systemFont(ofSize: fontSize, weight: weight)
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byTruncatingTail
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        if tracking != 0 {
            attributes[.kern] = tracking
        }
        let attributed = NSAttributedString(string: text, attributes: attributes)
        let drawRect = CGRect(x: rect.x, y: rect.y, width: rect.width, height: rect.height)
        attributed.draw(with: drawRect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
    }
}

/// CCD 2004 디카 감성의 주황/레드 LED 도트 날짜 스탬프 렌더러.
/// `LedDotMatrix` + `DateStampLayout`(Models.swift, 단위 테스트 대상)을 그대로 그린다.
enum DateStampRenderer {

    static let dotColor = UIColor(hex: 0xFF8A1E)
    static let glowColor = UIColor(hex: 0xFF3A1E)
    static let hotCoreColor = UIColor(hex: 0xFFD38A)

    static func compose(photo: UIImage, text: String) -> UIImage {
        let width = Int(photo.size.width.rounded())
        let height = Int(photo.size.height.rounded())
        guard width > 0, height > 0, !text.isEmpty else { return photo }

        let layout = DateStampLayout.make(imageWidth: width, imageHeight: height, text: text)
        let dots = LedDotMatrix.dots(for: text)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format)

        return renderer.image { context in
            let ctx = context.cgContext
            photo.draw(in: CGRect(x: 0, y: 0, width: width, height: height))

            let dotRectSize = CGFloat(layout.dotSize)

            // 바깥 글로우 (오렌지/레드)
            ctx.saveGState()
            ctx.setShadow(
                offset: .zero,
                blur: max(2.0, dotRectSize * 0.55),
                color: glowColor.withAlphaComponent(0.85).cgColor
            )
            dotColor.setFill()
            for dot in dots {
                let r = layout.rect(for: dot)
                let rect = CGRect(x: r.x, y: r.y, width: r.width, height: r.height)
                UIBezierPath(roundedRect: rect, cornerRadius: dotRectSize * 0.22).fill()
            }
            ctx.restoreGState()

            // 도트 중심의 밝은 하이라이트
            hotCoreColor.withAlphaComponent(0.55).setFill()
            for dot in dots {
                let r = layout.rect(for: dot)
                let inset = max(0.5, dotRectSize * 0.24)
                let rect = CGRect(
                    x: CGFloat(r.x) + inset,
                    y: CGFloat(r.y) + inset,
                    width: CGFloat(r.width) - inset * 2,
                    height: CGFloat(r.height) - inset * 2
                )
                UIBezierPath(roundedRect: rect, cornerRadius: dotRectSize * 0.15).fill()
            }
        }
    }
}
