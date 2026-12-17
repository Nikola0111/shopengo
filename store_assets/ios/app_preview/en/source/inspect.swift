// Prints a video's tracks and saves a contact sheet of frames.
import AVFoundation
import AppKit

let url = URL(fileURLWithPath: CommandLine.arguments[1])
let sheet = URL(fileURLWithPath: CommandLine.arguments[2])
let sema = DispatchSemaphore(value: 0)
Task {
    let asset = AVURLAsset(url: url)
    let d = try! await asset.load(.duration).seconds
    print("duration \(d)")
    for t in try! await asset.load(.tracks) {
        let fmts = try! await t.load(.formatDescriptions)
        let rate = try! await t.load(.nominalFrameRate)
        let br = try! await t.load(.estimatedDataRate)
        let size = try! await t.load(.naturalSize)
        for f in fmts {
            let sub = CMFormatDescriptionGetMediaSubType(f)
            let code = String(bytes: [UInt8(sub >> 24 & 255), UInt8(sub >> 16 & 255), UInt8(sub >> 8 & 255), UInt8(sub & 255)], encoding: .ascii)!
            var extra = ""
            if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(f)?.pointee { extra = "ch=\(asbd.mChannelsPerFrame) sr=\(asbd.mSampleRate)" }
            print(t.mediaType.rawValue, code, size, "fps=\(rate)", "kbps=\(Int(br / 1000))", extra)
        }
    }
    let gen = AVAssetImageGenerator(asset: asset)
    gen.maximumSize = CGSize(width: 177, height: 384)
    gen.requestedTimeToleranceBefore = .zero; gen.requestedTimeToleranceAfter = .zero
    let n = 18, cols = 9
    var frames: [CGImage] = []
    for i in 0..<n {
        let time = d * Double(i) / Double(n - 1) * 0.999
        if let (cg, _) = try? await gen.image(at: CMTime(seconds: time, preferredTimescale: 600)) { frames.append(cg) }
    }
    let ctx = CGContext(data: nil, width: 177 * cols, height: 384 * 2, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    for (i, f) in frames.enumerated() { ctx.draw(f, in: CGRect(x: 177 * (i % cols), y: 384 * (1 - i / cols), width: 177, height: 384)) }
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: sheet)
    sema.signal()
}
sema.wait()
