#!/usr/bin/env swift

import AppKit
import Foundation

let arguments = CommandLine.arguments
let outputPath = arguments.dropFirst().first ?? "Resources/MenuBarIcon.png"
let canvasSize = NSSize(width: 44, height: 44)

let image = NSImage(size: canvasSize)
image.lockFocus()

NSColor.clear.setFill()
NSRect(origin: .zero, size: canvasSize).fill()

func fillRoundedRect(_ rect: NSRect, radius: CGFloat) {
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

func clearRoundedRect(_ rect: NSRect, radius: CGFloat) {
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current?.compositingOperation = .clear
    fillRoundedRect(rect, radius: radius)
    NSGraphicsContext.restoreGraphicsState()
}

NSColor.black.setFill()

// Three stacked cards, each offset diagonally toward the top-right.
// Drawn back-to-front; each card is "punched out" of the one behind it
// with a small transparent gap so the layers stay visually separated.

let cardWidth: CGFloat = 22
let cardHeight: CGFloat = 26
let radius: CGFloat = 4.5
let offset: CGFloat = 4
let gap: CGFloat = 1.5

let frontOrigin = NSPoint(x: 6, y: 5)
let midOrigin = NSPoint(x: frontOrigin.x + offset, y: frontOrigin.y + offset)
let backOrigin = NSPoint(x: midOrigin.x + offset, y: midOrigin.y + offset)

let backRect = NSRect(origin: backOrigin, size: NSSize(width: cardWidth, height: cardHeight))
let midRect = NSRect(origin: midOrigin, size: NSSize(width: cardWidth, height: cardHeight))
let frontRect = NSRect(origin: frontOrigin, size: NSSize(width: cardWidth, height: cardHeight))

// Back card
fillRoundedRect(backRect, radius: radius)

// Clear gap around middle card, then draw it
clearRoundedRect(midRect.insetBy(dx: -gap, dy: -gap), radius: radius + gap)
fillRoundedRect(midRect, radius: radius)

// Clear gap around front card, then draw it
clearRoundedRect(frontRect.insetBy(dx: -gap, dy: -gap), radius: radius + gap)
fillRoundedRect(frontRect, radius: radius)

image.unlockFocus()

guard
    let tiffData = image.tiffRepresentation,
    let bitmap = NSBitmapImageRep(data: tiffData),
    let pngData = bitmap.representation(using: .png, properties: [:])
else {
    fputs("Failed to render menu bar icon.\n", stderr)
    exit(1)
}

let outputURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(
    at: outputURL.deletingLastPathComponent(),
    withIntermediateDirectories: true
)
try pngData.write(to: outputURL)
