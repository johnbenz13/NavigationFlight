import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

struct Tile: Decodable { let path: String; let x: Double; let y: Double; let size: Double }
struct Plan: Decodable { let node: String; let pixelWidth: Int; let pixelHeight: Int; let tiles: [Tile]; let output: String }
let plans = try JSONDecoder().decode([Plan].self, from: Data(contentsOf: URL(fileURLWithPath: "/tmp/r3-chart-source/render-plan.json")))
for plan in plans {
    guard let context = CGContext(data: nil, width: plan.pixelWidth, height: plan.pixelHeight, bitsPerComponent: 8, bytesPerRow: plan.pixelWidth * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { fatalError("Context") }
    context.interpolationQuality = .high
    context.setShouldAntialias(false)
    for tile in plan.tiles {
        guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: tile.path) as CFURL, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { fatalError("Tile: \(tile.path)") }
        context.draw(image, in: CGRect(x: tile.x, y: Double(plan.pixelHeight) - tile.y - tile.size, width: tile.size, height: tile.size))
    }
    guard let pixels = context.data?.assumingMemoryBound(to: UInt8.self), let result = context.makeImage(), let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: plan.output) as CFURL, UTType.png.identifier as CFString, 1, nil) else { fatalError("Output") }
    var uncovered = 0
    for offset in stride(from: 3, to: plan.pixelWidth * plan.pixelHeight * 4, by: 4) { if pixels[offset] < 255 { uncovered += 1 } }
    guard uncovered == 0 else { throw NSError(domain: "ChartCoverage", code: uncovered, userInfo: [NSLocalizedDescriptionKey: "Nonopaque chart pixels in \(plan.node)"]) }
    CGImageDestinationAddImage(destination, result, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("PNG") }
    print("\(plan.node): \(plan.pixelWidth)×\(plan.pixelHeight), chart raster composed")
}
