#!/usr/bin/env swift
// Converts a simulator screen recording into a looping, README-sized GIF using only
// AVFoundation and ImageIO (no ffmpeg needed). Idle stretches (identical frames) are
// collapsed to at most `--hold` seconds, so pauses while recording don't bloat the GIF.
//
// Record:  xcrun simctl io booted recordVideo --codec=h264 demo.mov   (Ctrl-C to stop)
// Convert: swift scripts/video-to-gif.swift demo.mov docs/media/demo.gif --start 2 --end 30
//
// Options: --width 300  --fps 10  --start 0  --end <duration>  --hold 1.2

import AVFoundation
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

var positional: [String] = []
var options: [String: Double] = [:]
var it = CommandLine.arguments.dropFirst().makeIterator()
while let arg = it.next() {
    if arg.hasPrefix("--"), let value = it.next(), let number = Double(value) {
        options[String(arg.dropFirst(2))] = number
    } else {
        positional.append(arg)
    }
}
guard positional.count == 2 else {
    print("usage: video-to-gif.swift <input.mov> <output.gif> [--width 300] [--fps 10] [--start s] [--end s] [--hold 1.2]")
    exit(1)
}

let input = URL(fileURLWithPath: positional[0])
let output = URL(fileURLWithPath: positional[1])
let width = options["width"] ?? 300
let fps = options["fps"] ?? 10
let hold = options["hold"] ?? 1.2

let asset = AVURLAsset(url: input)
let duration = try await asset.load(.duration).seconds
let start = options["start"] ?? 0
let end = min(options["end"] ?? duration, duration)

let generator = AVAssetImageGenerator(asset: asset)
generator.appliesPreferredTrackTransform = true
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero

func downscale(_ frame: CGImage) -> CGImage {
    let height = (Double(frame.height) * width / Double(frame.width)).rounded()
    let ctx = CGContext(data: nil, width: Int(width), height: Int(height), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(frame, in: CGRect(x: 0, y: 0, width: width, height: height))
    return ctx.makeImage()!
}

func fingerprint(_ image: CGImage) -> Int {
    guard let data = image.dataProvider?.data else { return 0 }
    var hasher = Hasher()
    hasher.combine(bytes: UnsafeRawBufferPointer(start: CFDataGetBytePtr(data), count: CFDataGetLength(data)))
    return hasher.finalize()
}

// Collect distinct frames with how long each one stays on screen.
var frames: [(image: CGImage, delay: Double)] = []
var lastPrint = -1
let step = 1.0 / fps
var t = start
while t < end {
    let (raw, _) = try await generator.image(at: CMTime(seconds: t, preferredTimescale: 600))
    let image = downscale(raw)
    if let last = frames.last, fingerprint(last.image) == fingerprint(image) {
        frames[frames.count - 1].delay += step
    } else {
        frames.append((image, step))
    }
    t += step
    if Int(t) % 10 == 0, Int(t) != lastPrint { lastPrint = Int(t); print("  \(Int(t))s…") }
}

guard let dest = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString, frames.count, nil) else {
    fatalError("can't create \(output.path)")
}
CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for (index, frame) in frames.enumerated() {
    // Hold the final frame a little longer before looping.
    let delay = index == frames.count - 1 ? max(frame.delay, 1.5) : min(frame.delay, hold)
    CGImageDestinationAddImage(dest, frame.image,
                               [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: delay]] as CFDictionary)
}
guard CGImageDestinationFinalize(dest) else { fatalError("couldn't write GIF") }
let size = (try FileManager.default.attributesOfItem(atPath: output.path)[.size] as? Int) ?? 0
let playback = frames.enumerated().reduce(0.0) { $0 + ($1.offset == frames.count - 1 ? max($1.element.delay, 1.5) : min($1.element.delay, hold)) }
print("\(output.lastPathComponent): \(frames.count) frames, \(String(format: "%.1f", playback))s, \(size / 1024) KB")
