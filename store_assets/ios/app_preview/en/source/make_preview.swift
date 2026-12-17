// Turns a raw simulator recording into an App Store app preview:
// shortens idle stretches, scales to the target size at 30 fps, H.264 + silent stereo AAC.
// Usage: swift make_preview.swift <in.mov> <out.mp4> <width> <height>
import AVFoundation
import CoreImage
import Foundation

let args = CommandLine.arguments
let inURL = URL(fileURLWithPath: args[1])
let outURL = URL(fileURLWithPath: args[2])
let outW = Int(args[3])!, outH = Int(args[4])!
let fps: Int32 = 30

func run() async throws {
    let asset = AVURLAsset(url: inURL)
    let duration = try await asset.load(.duration).seconds
    let track = try await asset.loadTracks(withMediaType: .video)[0]
    let natural = try await track.load(.naturalSize)
    let transform = try await track.load(.preferredTransform)
    print("input \(natural) \(String(format: "%.1f", duration))s")

    // 1. Sample small frames and find where the picture changes.
    let gen = AVAssetImageGenerator(asset: asset)
    gen.maximumSize = CGSize(width: 66, height: 144)
    gen.requestedTimeToleranceBefore = .zero
    gen.requestedTimeToleranceAfter = .zero
    let step = 0.1
    var moving: [Bool] = []
    var prev: [UInt8]? = nil
    var t = 0.0
    while t < duration {
        let (img, _) = try await gen.image(at: CMTime(seconds: t, preferredTimescale: 600))
        let w = img.width, h = img.height
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        if let p = prev, p.count == buf.count {
            var diff = 0
            for i in stride(from: 0, to: buf.count, by: 4) { diff += abs(Int(buf[i]) - Int(p[i])) + abs(Int(buf[i+1]) - Int(p[i+1])) }
            moving.append(Double(diff) / Double(w * h) > 0.4)
        } else { moving.append(false) }
        prev = buf
        t += step
    }
    // A moment counts as moving if anything moved within 0.2 s of it, so animations aren't clipped.
    var active = moving
    for i in moving.indices where moving[i] { for j in max(0, i - 2)...min(moving.count - 1, i + 2) { active[j] = true } }

    // 2. Keep all movement; cap each still stretch. Find the cap that lands near 27 s.
    func ranges(hold: Double) -> [(Double, Double)] {
        var out: [(Double, Double)] = []
        var i = 0
        let n = active.count
        let firstMove = active.firstIndex(of: true) ?? 0
        let lastMove = active.lastIndex(of: true) ?? n - 1
        while i < n {
            var j = i
            while j < n && active[j] == active[i] { j += 1 }
            let start = Double(i) * step, end = min(Double(j) * step, duration)
            if active[i] {
                out.append((start, end))
            } else if i == 0 {
                out.append((max(start, end - 1.6), end))            // opening shot of the home screen
            } else if j >= n || i > lastMove {
                out.append((start, min(end, start + 2.8)))           // closing shot
            } else if i > firstMove {
                out.append((start, min(end, start + hold)))
            }
            i = j
        }
        return out
    }
    var hold = 0.3
    var kept = ranges(hold: hold)
    func total(_ r: [(Double, Double)]) -> Double { r.reduce(0) { $0 + $1.1 - $1.0 } }
    while total(kept) < 27 && hold < 3 { hold += 0.05; kept = ranges(hold: hold) }
    while total(kept) > 29.5 && hold > 0.1 { hold -= 0.05; kept = ranges(hold: hold) }
    print("hold \(String(format: "%.2f", hold))s, \(kept.count) pieces, total \(String(format: "%.1f", total(kept)))s")
    guard total(kept) >= 15, total(kept) <= 30 else { throw NSError(domain: "length", code: 1) }

    // 3. Build the edit.
    let comp = AVMutableComposition()
    let vTrack = comp.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    var cursor = CMTime.zero
    for (s, e) in kept {
        let r = CMTimeRange(start: CMTime(seconds: s, preferredTimescale: 600), end: CMTime(seconds: e, preferredTimescale: 600))
        try vTrack.insertTimeRange(r, of: track, at: cursor)
        cursor = cursor + r.duration
    }
    let compDuration = cursor

    let vc = AVMutableVideoComposition()
    vc.renderSize = CGSize(width: outW, height: outH)
    vc.frameDuration = CMTime(value: 1, timescale: fps)
    let instr = AVMutableVideoCompositionInstruction()
    instr.timeRange = CMTimeRange(start: .zero, duration: compDuration)
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: vTrack)
    let src = natural.applying(transform)
    let scale = max(CGFloat(outW) / abs(src.width), CGFloat(outH) / abs(src.height))
    let dy = (CGFloat(outH) - abs(src.height) * scale) / 2
    let dx = (CGFloat(outW) - abs(src.width) * scale) / 2
    layer.setTransform(transform.concatenating(CGAffineTransform(scaleX: scale, y: scale)).concatenating(CGAffineTransform(translationX: dx, y: dy)), at: .zero)
    instr.layerInstructions = [layer]
    vc.instructions = [instr]

    // 4. Silent stereo audio for the full length.
    let sampleRate = 48000.0
    let silentURL = outURL.deletingLastPathComponent().appendingPathComponent("silence.caf")
    try? FileManager.default.removeItem(at: silentURL)
    let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2)!
    let frames = AVAudioFrameCount(compDuration.seconds * sampleRate) + 4800
    do {
        let file = try AVAudioFile(forWriting: silentURL, settings: fmt.settings)
        let pcm = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frames)!
        pcm.frameLength = frames
        try file.write(from: pcm)
    }
    let silent = AVURLAsset(url: silentURL)
    let aSrc = try await silent.loadTracks(withMediaType: .audio)[0]
    let aTrack = comp.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try aTrack.insertTimeRange(CMTimeRange(start: .zero, duration: compDuration), of: aSrc, at: .zero)

    // 5. Encode.
    try? FileManager.default.removeItem(at: outURL)
    let reader = try AVAssetReader(asset: comp)
    reader.timeRange = CMTimeRange(start: .zero, duration: compDuration)
    let vOut = AVAssetReaderVideoCompositionOutput(videoTracks: [vTrack], videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    vOut.videoComposition = vc
    let aOut = AVAssetReaderAudioMixOutput(audioTracks: [aTrack], audioSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: 2,
        AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
    ])
    reader.add(vOut); reader.add(aOut)

    let writer = try AVAssetWriter(outputURL: outURL, fileType: .mp4)
    let vIn = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: outW, AVVideoHeightKey: outH,
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 11_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264High40,
            AVVideoExpectedSourceFrameRateKey: fps,
            AVVideoMaxKeyFrameIntervalKey: fps,
            AVVideoAllowFrameReorderingKey: true,
        ],
    ])
    let aIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: sampleRate, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 256_000,
    ])
    vIn.expectsMediaDataInRealTime = false; aIn.expectsMediaDataInRealTime = false
    writer.add(vIn); writer.add(aIn)
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: vIn, sourcePixelBufferAttributes: nil)
    guard reader.startReading() else { throw reader.error! }
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)

    // Video at a constant 30 fps: every tick shows the latest recorded frame at or before it.
    let tickCount = Int((compDuration.seconds * Double(fps)).rounded(.down))
    let group = DispatchGroup()
    group.enter()
    var tick = 0
    var current: CVPixelBuffer? = nil
    var pending: CMSampleBuffer? = vOut.copyNextSampleBuffer()
    vIn.requestMediaDataWhenReady(on: DispatchQueue(label: "v")) {
        while vIn.isReadyForMoreMediaData {
            if tick >= tickCount { vIn.markAsFinished(); group.leave(); return }
            let tickTime = CMTime(value: CMTimeValue(tick), timescale: fps)
            while let p = pending, CMSampleBufferGetPresentationTimeStamp(p) <= tickTime {
                current = CMSampleBufferGetImageBuffer(p)
                pending = vOut.copyNextSampleBuffer()
            }
            if let c = current { adaptor.append(c, withPresentationTime: tickTime) }
            tick += 1
        }
    }
    group.enter()
    aIn.requestMediaDataWhenReady(on: DispatchQueue(label: "a")) {
        while aIn.isReadyForMoreMediaData {
            if let sb = aOut.copyNextSampleBuffer() { aIn.append(sb) } else { aIn.markAsFinished(); group.leave(); return }
        }
    }
    group.wait()
    await writer.finishWriting()
    if writer.status != .completed { throw writer.error ?? NSError(domain: "write", code: 2) }
    try? FileManager.default.removeItem(at: silentURL)
    print("wrote \(outURL.path) \(String(format: "%.2f", compDuration.seconds))s")
}

let sema = DispatchSemaphore(value: 0)
Task { do { try await run() } catch { print("error: \(error)"); exit(1) }; sema.signal() }
sema.wait()
