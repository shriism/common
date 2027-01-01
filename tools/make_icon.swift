// Draws the app icon (two circles and their common ground) and the Wikipedia W. Run from the repo root: swift tools/make_icon.swift
import AppKit
import SwiftUI

struct Icon: View {
    let top: Color, bottom: Color, circle: Color, overlap: Color

    var body: some View {
        ZStack {
            LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
            disc.foregroundStyle(circle).offset(x: -140)
            disc.foregroundStyle(circle).offset(x: 140)
            disc.foregroundStyle(overlap).offset(x: -140).mask(disc.offset(x: 140))
        }
        .frame(width: 1024, height: 1024)
    }

    private var disc: some View { Circle().frame(width: 500, height: 500) }
}

func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255) }

MainActor.assumeIsolated {
    let icons = [
        "icon": Icon(top: rgb(61, 123, 255), bottom: rgb(20, 66, 184), circle: .white.opacity(0.38), overlap: .white),
        "icon-dark": Icon(top: rgb(30, 32, 38), bottom: rgb(12, 13, 16), circle: rgb(61, 123, 255).opacity(0.6), overlap: .white),
        "icon-tinted": Icon(top: .black, bottom: .black, circle: .white.opacity(0.4), overlap: .white),
    ]
    for (name, icon) in icons {
        let image = ImageRenderer(content: icon).cgImage!
        // No alpha channel: the App Store rejects icons that have one.
        let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.draw(image, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
        try! png.write(to: URL(fileURLWithPath: "App/Assets.xcassets/AppIcon.appiconset/\(name).png"))
    }
}

// A serif W as a vector image, sized like a toolbar symbol.
let serif = NSFont(descriptor: NSFont.systemFont(ofSize: 21, weight: .semibold).fontDescriptor.withDesign(.serif)!, size: 21)!
let line = CTLineCreateWithAttributedString(NSAttributedString(string: "W", attributes: [.font: serif]))
let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
var page = CGRect(x: 0, y: 0, width: 24, height: 24)
let pdf = CGContext(URL(fileURLWithPath: "App/Assets.xcassets/Wikipedia.imageset/w.pdf") as CFURL, mediaBox: &page, nil)!
pdf.beginPDFPage(nil)
pdf.textPosition = CGPoint(x: page.midX - ink.midX, y: page.midY - ink.midY)
CTLineDraw(line, pdf)
pdf.endPDFPage()
pdf.closePDF()
