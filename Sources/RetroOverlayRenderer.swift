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

        let layout = LeicaFrameLayout.make(photoWidth: photoWidth, photoHeight: photoHeight, hasStamp: !metadata.stampLine.isEmpty)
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
            if layout.hasStamp, let stampRect = layout.stampRect {
                drawText(
                    metadata.stampLine,
                    in: stampRect,
                    fontSize: CGFloat(layout.stampFontSize),
                    weight: .semibold,
                    color: subInkColor,
                    alignment: .left,
                    tracking: 0,
                    monospaced: true
                )
            }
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

    static func compose(photo: UIImage, text: String, extraLine: String = "") -> UIImage {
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

            // 시간/장소 각인 (옵션 ON일 때만) — LED 날짜 스탬프 위에 주황 모노스페이스 한 줄
            let trimmedExtra = extraLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedExtra.isEmpty {
                let font = max(10, CGFloat(width) * 0.030)
                let baseline = CGFloat(layout.originY) - max(6, font * 0.5)
                let textRect = PixelRect(
                    x: layout.trailingMargin,
                    y: Int((baseline - font * 0.85).rounded()),
                    width: max(10, width - layout.trailingMargin * 2),
                    height: Int((font * 1.25).rounded())
                )
                OverlayTextDrawer.draw(
                    trimmedExtra,
                    in: textRect,
                    fontSize: font,
                    weight: .semibold,
                    color: UIColor(hex: 0xFFC66B),
                    alignment: .right,
                    tracking: 0,
                    monospaced: true
                )
            }
        }
    }
}

// MARK: - Shared Overlay Text Helper

/// 오버레이 렌더러들이 공통으로 쓰는 텍스트 그리기 도우미.
enum OverlayTextDrawer {
    static func draw(
        _ text: String,
        in rect: PixelRect,
        fontSize: CGFloat,
        weight: UIFont.Weight,
        color: UIColor,
        alignment: NSTextAlignment,
        tracking: CGFloat = 0,
        monospaced: Bool = false
    ) {
        guard rect.width > 0, rect.height > 0, !text.isEmpty else { return }
        let font: UIFont = monospaced
            ? UIFont.monospacedDigitSystemFont(ofSize: fontSize, weight: weight)
            : UIFont.systemFont(ofSize: fontSize, weight: weight)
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

    /// 비율을 유지하며 rect를 가득 채우도록(넘치는 부분은 잘라내며) 이미지를 그린다.
    static func drawAspectFill(image: UIImage, in rect: PixelRect, context: UIGraphicsImageRendererContext) {
        let box = CGRect(x: rect.x, y: rect.y, width: rect.width, height: rect.height)
        guard box.width > 1, box.height > 1 else { return }
        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0 else { return }
        let scale = max(box.width / imageSize.width, box.height / imageSize.height)
        let drawSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let drawRect = CGRect(
            x: box.midX - drawSize.width / 2,
            y: box.midY - drawSize.height / 2,
            width: drawSize.width,
            height: drawSize.height
        )
        let ctx = context.cgContext
        ctx.saveGState()
        ctx.clip(to: box)
        image.draw(in: drawRect)
        ctx.restoreGState()
    }
}

// MARK: - Leica Gallery Print Frame Renderer (화이트 / 매트 블랙 여백)

enum GalleryPrintRenderer {

    static func compose(
        photo: UIImage,
        metadata: GalleryPrintMetadata,
        style: GalleryPrintFrameStyle,
        includeFrame: Bool = true
    ) -> UIImage {
        guard includeFrame else { return photo }
        let photoWidth = Int(photo.size.width.rounded())
        let photoHeight = Int(photo.size.height.rounded())
        guard photoWidth > 0, photoHeight > 0 else { return photo }

        let hasCaption = !metadata.caption.isEmpty
        let hasStamp = !metadata.stampLine.isEmpty
        let layout = GalleryPrintLayout.make(
            photoWidth: photoWidth,
            photoHeight: photoHeight,
            style: style,
            hasCaption: hasCaption,
            hasStamp: hasStamp
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: layout.outputWidth, height: layout.outputHeight),
            format: format
        )

        return renderer.image { context in
            let ctx = context.cgContext
            UIColor(hex: layout.backgroundColorHex).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: layout.outputWidth, height: layout.outputHeight))

            photo.draw(in: CGRect(
                x: layout.photoRect.x,
                y: layout.photoRect.y,
                width: layout.photoRect.width,
                height: layout.photoRect.height
            ))

            // 사진과 하단 여백 사이 구분선
            UIColor(hex: layout.separatorColorHex).setFill()
            ctx.fill(CGRect(
                x: layout.footerRect.x,
                y: layout.footerRect.y,
                width: layout.footerRect.width,
                height: max(1, layout.border / 40)
            ))

            // 레드닷 포인트
            UIColor(hex: layout.redDotColorHex).setFill()
            ctx.fillEllipse(in: CGRect(
                x: layout.redDotRect.x,
                y: layout.redDotRect.y,
                width: layout.redDotRect.width,
                height: layout.redDotRect.height
            ))

            let ink = UIColor(hex: layout.inkColorHex)
            let subInk = UIColor(hex: layout.subInkColorHex)

            OverlayTextDrawer.draw(
                metadata.brandLabel,
                in: layout.brandRect,
                fontSize: CGFloat(layout.brandFontSize),
                weight: .semibold,
                color: ink,
                alignment: .left,
                tracking: CGFloat(layout.brandFontSize) * 0.06
            )
            OverlayTextDrawer.draw(
                metadata.specLine,
                in: layout.specRect,
                fontSize: CGFloat(layout.specFontSize),
                weight: .medium,
                color: subInk,
                alignment: .left,
                tracking: CGFloat(layout.specFontSize) * 0.03
            )
            OverlayTextDrawer.draw(
                metadata.dateLookText,
                in: layout.dateRect,
                fontSize: CGFloat(layout.dateFontSize),
                weight: .semibold,
                color: ink,
                alignment: .right,
                tracking: 0,
                monospaced: true
            )
            if hasCaption {
                OverlayTextDrawer.draw(
                    metadata.caption,
                    in: layout.captionRect,
                    fontSize: CGFloat(layout.captionFontSize),
                    weight: .medium,
                    color: ink,
                    alignment: .left,
                    tracking: 0.2
                )
            }
            if hasStamp, let stampRect = layout.stampRect {
                OverlayTextDrawer.draw(
                    metadata.stampLine,
                    in: stampRect,
                    fontSize: CGFloat(layout.stampFontSize),
                    weight: .semibold,
                    color: ink,
                    alignment: .left,
                    tracking: 0,
                    monospaced: true
                )
            }
        }
    }
}

// MARK: - Polaroid SX-70 Instant Frame Renderer (즉석 화이트 하단 여백)

enum PolaroidFrameRenderer {

    static func compose(photo: UIImage, metadata: PolaroidFrameMetadata) -> UIImage {
        let photoWidth = Int(photo.size.width.rounded())
        let photoHeight = Int(photo.size.height.rounded())
        guard photoWidth > 0, photoHeight > 0 else { return photo }

        let hasCaption = !metadata.caption.isEmpty
        let hasStamp = !metadata.stampLine.isEmpty
        let layout = PolaroidFrameLayout.make(
            photoWidth: photoWidth,
            photoHeight: photoHeight,
            hasCaption: hasCaption,
            hasStamp: hasStamp
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: layout.outputWidth, height: layout.outputHeight),
            format: format
        )

        return renderer.image { context in
            let ctx = context.cgContext
            UIColor(hex: layout.backgroundColorHex).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: layout.outputWidth, height: layout.outputHeight))

            photo.draw(in: CGRect(
                x: layout.photoRect.x,
                y: layout.photoRect.y,
                width: layout.photoRect.width,
                height: layout.photoRect.height
            ))

            let ink = UIColor(hex: layout.inkColorHex)
            let softInk = UIColor(hex: 0x6E665C)

            OverlayTextDrawer.draw(
                metadata.brandLabel,
                in: layout.brandRect,
                fontSize: CGFloat(layout.brandFontSize),
                weight: .semibold,
                color: ink,
                alignment: .left,
                tracking: CGFloat(layout.brandFontSize) * 0.05
            )
            OverlayTextDrawer.draw(
                metadata.dateText,
                in: layout.dateRect,
                fontSize: CGFloat(layout.dateFontSize),
                weight: .medium,
                color: softInk,
                alignment: .right,
                monospaced: true
            )
            if hasCaption {
                OverlayTextDrawer.draw(
                    metadata.caption,
                    in: layout.captionRect,
                    fontSize: CGFloat(layout.captionFontSize),
                    weight: .medium,
                    color: ink,
                    alignment: .left
                )
            }
            if hasStamp, let stampRect = layout.stampRect {
                OverlayTextDrawer.draw(
                    metadata.stampLine,
                    in: stampRect,
                    fontSize: CGFloat(layout.stampFontSize),
                    weight: .semibold,
                    color: softInk,
                    alignment: .left,
                    tracking: 0,
                    monospaced: true
                )
            }
        }
    }
}

// MARK: - 4-Cut Photo Booth Renderer (2×2 · 1×4 Strip)

enum PhotoBoothRenderer {

    static func compose(
        images: [UIImage],
        mode: PhotoBoothLayoutMode,
        style: PhotoBoothFrameStyle,
        metadata: PhotoBoothMetadata,
        cellWidth: Int = 1080,
        cellHeight: Int = 1350
    ) -> UIImage? {
        guard images.count >= 4 else { return nil }
        let hasCaption = !metadata.caption.isEmpty
        let hasStamp = !metadata.stampLine.isEmpty
        let layout = PhotoBoothLayout.make(
            mode: mode,
            style: style,
            cellWidth: cellWidth,
            cellHeight: cellHeight,
            hasCaption: hasCaption,
            hasStamp: hasStamp
        )
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(
            size: CGSize(width: layout.outputWidth, height: layout.outputHeight),
            format: format
        )

        return renderer.image { context in
            let ctx = context.cgContext
            UIColor(hex: layout.backgroundColorHex).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: layout.outputWidth, height: layout.outputHeight))

            // 4컷 사진을 셀 영역에 꽉 차게(비율 유지, 중앙 크롭) 그린다.
            for index in 0..<4 {
                let cell = layout.cellRects[index]
                let borderWidth = max(1, layout.gutter / 8)
                UIColor(hex: layout.borderHex).setFill()
                let frameRect = CGRect(x: cell.x, y: cell.y, width: cell.width, height: cell.height)
                // 얇은 셀 테두리
                ctx.fill(CGRect(x: frameRect.minX, y: frameRect.minY, width: frameRect.width, height: CGFloat(borderWidth)))
                ctx.fill(CGRect(x: frameRect.minX, y: frameRect.maxY - CGFloat(borderWidth), width: frameRect.width, height: CGFloat(borderWidth)))
                ctx.fill(CGRect(x: frameRect.minX, y: frameRect.minY, width: CGFloat(borderWidth), height: frameRect.height))
                ctx.fill(CGRect(x: frameRect.maxX - CGFloat(borderWidth), y: frameRect.minY, width: CGFloat(borderWidth), height: frameRect.height))
                OverlayTextDrawer.drawAspectFill(image: images[index], in: cell, context: context)
            }

            let ink = UIColor(hex: layout.inkHex)
            let subInk = UIColor(hex: layout.subInkHex)

            OverlayTextDrawer.draw(
                metadata.dateLine,
                in: layout.dateRect,
                fontSize: CGFloat(layout.dateFontSize),
                weight: .semibold,
                color: ink,
                alignment: .left,
                tracking: 0,
                monospaced: true
            )
            if hasCaption {
                OverlayTextDrawer.draw(
                    metadata.caption,
                    in: layout.captionRect,
                    fontSize: CGFloat(layout.captionFontSize),
                    weight: .medium,
                    color: subInk,
                    alignment: .right
                )
            }
            if hasStamp, let stampRect = layout.stampRect {
                OverlayTextDrawer.draw(
                    metadata.stampLine,
                    in: stampRect,
                    fontSize: CGFloat(layout.stampFontSize),
                    weight: .semibold,
                    color: ink,
                    alignment: .left,
                    tracking: 0,
                    monospaced: true
                )
            }
        }
    }
}

// MARK: - 90s Camcorder Timestamp Overlay Renderer (동영상 프레임 합성용)

enum CamcorderOverlayRenderer {

    /// 동영상 프레임 위에 합성할 투명 배경의 90s 캠코더 시각/날짜 오버레이 이미지.
    static func makeOverlayImage(size: CGSize, lines: [String]) -> UIImage? {
        guard size.width > 1, size.height > 1, !lines.isEmpty else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let ctx = context.cgContext
            let fontSize = max(14, size.height * 0.040)
            let lineHeight = fontSize * 1.25
            let padding = max(10, size.width * 0.032)
            let bottomMargin = max(12, size.height * 0.045)
            let textColor = UIColor(hex: 0xFFC66B)
            let font = UIFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .semibold)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .left
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: textColor,
                .paragraphStyle: paragraph,
                .kern: fontSize * 0.05
            ]
            ctx.saveGState()
            ctx.setShadow(
                offset: .zero,
                blur: max(2.0, fontSize * 0.18),
                color: UIColor(hex: 0x000000, alpha: 0.85).cgColor
            )
            for (index, line) in lines.enumerated() {
                let fromBottom = CGFloat(lines.count - 1 - index)
                let y = size.height - bottomMargin - (fromBottom + 1) * lineHeight
                let rect = CGRect(
                    x: padding,
                    y: y,
                    width: max(1, size.width - padding * 2),
                    height: lineHeight
                )
                NSAttributedString(string: line, attributes: attributes)
                    .draw(with: rect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
            }
            ctx.restoreGState()
        }
    }
}
