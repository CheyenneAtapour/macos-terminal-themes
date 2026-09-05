// Draws the Popcorn Terminal app icon and writes it out as an .icns.
//
//   swift tools/make-icon.swift "tools/Popcorn Terminal.app/Contents/Resources/popcorn.icns"
//
// The artwork is vector code rather than a checked-in source image, so the
// icon can be tweaked and re-rendered at every size Apple asks for.

import AppKit

let outPath = CommandLine.arguments.count > 1
	? CommandLine.arguments[1]
	: FileManager.default.currentDirectoryPath + "/popcorn.icns"

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
	CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255,
	        green: CGFloat((hex >> 8) & 0xFF) / 255,
	        blue: CGFloat(hex & 0xFF) / 255,
	        alpha: alpha)
}

let outline  = rgb(0x4A2E22)
let red      = rgb(0xE4443B)
let redDark  = rgb(0xC1352D)
let white    = rgb(0xFFF7F0)
let corn     = rgb(0xFFF0CC)
let cornWarm = rgb(0xFFDA92)
let blush    = rgb(0xF07E7E, 0.5)

// --- The tub: a trapezoid with rounded bottom corners -----------------------

let tubBottomY: CGFloat = 96, tubTopY: CGFloat = 600
let tubBottomL: CGFloat = 306, tubBottomR: CGFloat = 718
let tubTopL: CGFloat = 202, tubTopR: CGFloat = 822

func tubPath(inset: CGFloat = 0) -> CGPath {
	let p = CGMutablePath()
	p.move(to: CGPoint(x: tubTopL - inset, y: tubTopY))
	p.addArc(tangent1End: CGPoint(x: tubBottomL - inset, y: tubBottomY - inset),
	         tangent2End: CGPoint(x: tubBottomR + inset, y: tubBottomY - inset), radius: 46)
	p.addArc(tangent1End: CGPoint(x: tubBottomR + inset, y: tubBottomY - inset),
	         tangent2End: CGPoint(x: tubTopR + inset, y: tubTopY), radius: 46)
	p.addLine(to: CGPoint(x: tubTopR + inset, y: tubTopY))
	p.closeSubpath()
	return p
}

func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }

func drawTub(_ ctx: CGContext) {
	ctx.setFillColor(outline)
	ctx.addPath(tubPath(inset: 15))
	ctx.fillPath()

	ctx.saveGState()
	ctx.addPath(tubPath())
	ctx.clip()
	ctx.setFillColor(white)
	ctx.fill(CGRect(x: 150, y: 40, width: 740, height: 600))

	// Stripes taper with the tub, so each one is its own little trapezoid.
	let stripes = 7
	ctx.setFillColor(red)
	for i in stride(from: 1, to: stripes, by: 2) {
		let t0 = CGFloat(i) / CGFloat(stripes), t1 = CGFloat(i + 1) / CGFloat(stripes)
		let p = CGMutablePath()
		p.move(to: CGPoint(x: lerp(tubBottomL, tubBottomR, t0), y: tubBottomY - 20))
		p.addLine(to: CGPoint(x: lerp(tubBottomL, tubBottomR, t1), y: tubBottomY - 20))
		p.addLine(to: CGPoint(x: lerp(tubTopL, tubTopR, t1), y: tubTopY + 20))
		p.addLine(to: CGPoint(x: lerp(tubTopL, tubTopR, t0), y: tubTopY + 20))
		p.closeSubpath()
		ctx.addPath(p)
	}
	ctx.fillPath()
	ctx.restoreGState()
}

func drawRim(_ ctx: CGContext) {
	let rim = CGRect(x: 176, y: 566, width: 672, height: 92)
	ctx.setFillColor(outline)
	ctx.addPath(CGPath(roundedRect: rim.insetBy(dx: -15, dy: -15), cornerWidth: 46, cornerHeight: 46, transform: nil))
	ctx.fillPath()
	ctx.setFillColor(redDark)
	ctx.addPath(CGPath(roundedRect: rim, cornerWidth: 34, cornerHeight: 34, transform: nil))
	ctx.fillPath()
}

// --- Popcorn: each puff is a handful of overlapping circles ------------------

let lobes: [(CGFloat, CGFloat, CGFloat)] = [
	(0, 0, 1.0), (-58, 18, 0.78), (54, 26, 0.82), (-26, -52, 0.74),
	(34, -46, 0.7), (10, 62, 0.76), (-64, -14, 0.62), (66, -18, 0.62),
]

func drawPuff(_ ctx: CGContext, x: CGFloat, y: CGFloat, scale: CGFloat, buttered: Bool) {
	let r: CGFloat = 52 * scale
	func circles(_ pad: CGFloat) {
		for (dx, dy, rs) in lobes {
			let rr = r * rs + pad
			ctx.addEllipse(in: CGRect(x: x + dx * scale - rr, y: y + dy * scale - rr,
			                          width: rr * 2, height: rr * 2))
		}
	}
	ctx.setFillColor(outline); circles(15); ctx.fillPath()
	ctx.setFillColor(buttered ? cornWarm : corn); circles(0); ctx.fillPath()
	// A single lighter lobe reads as a highlight without adding inner lines.
	ctx.setFillColor(rgb(0xFFFFFF, 0.55))
	let hr = r * 0.42
	ctx.fillEllipse(in: CGRect(x: x - 34 * scale - hr, y: y + 30 * scale - hr, width: hr * 2, height: hr * 2))
}

// --- The face ---------------------------------------------------------------

func drawFace(_ ctx: CGContext) {
	// White haloes keep the face legible where it crosses a red stripe.
	for (dx, halo, color) in [(CGFloat(-96), true, white), (96, true, white)] as [(CGFloat, Bool, CGColor)] {
		_ = halo
		ctx.setFillColor(color)
		ctx.fillEllipse(in: CGRect(x: 512 + dx - 40, y: 336 - 40, width: 80, height: 80))
	}
	ctx.setFillColor(outline)
	for dx in [CGFloat(-96), 96] {
		ctx.fillEllipse(in: CGRect(x: 512 + dx - 25, y: 336 - 29, width: 50, height: 58))
	}
	ctx.setFillColor(blush)
	for dx in [CGFloat(-192), 192] {
		ctx.fillEllipse(in: CGRect(x: 512 + dx - 40, y: 268 - 26, width: 80, height: 52))
	}
	let smile = CGMutablePath()
	smile.addArc(center: CGPoint(x: 512, y: 330), radius: 78,
	             startAngle: .pi * 1.16, endAngle: .pi * 1.84, clockwise: false)
	ctx.setLineCap(.round)
	ctx.setStrokeColor(white); ctx.setLineWidth(46); ctx.addPath(smile); ctx.strokePath()
	ctx.setStrokeColor(outline); ctx.setLineWidth(22); ctx.addPath(smile); ctx.strokePath()
}

// --- Assembly ---------------------------------------------------------------

func drawIcon(_ ctx: CGContext, size: CGFloat) {
	ctx.saveGState()
	ctx.scaleBy(x: size / 1024, y: size / 1024)

	// Popcorn behind the tub first, so the rim looks like it's holding it in.
	let back: [(CGFloat, CGFloat, CGFloat, Bool)] = [
		(292, 706, 0.86, false), (742, 700, 0.82, true), (388, 830, 0.8, true),
		(512, 752, 1.05, false), (648, 812, 0.86, false), (556, 930, 0.72, false),
		(228, 862, 0.66, false),
	]
	for (x, y, s, b) in back { drawPuff(ctx, x: x, y: y, scale: s, buttered: b) }

	drawTub(ctx)
	drawRim(ctx)
	drawFace(ctx)

	// A couple of pieces spilling over the front of the rim.
	drawPuff(ctx, x: 226, y: 622, scale: 0.72, buttered: false)
	drawPuff(ctx, x: 812, y: 596, scale: 0.66, buttered: true)

	ctx.restoreGState()
}

func png(size: Int) -> Data {
	let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
	                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
	                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
	NSGraphicsContext.saveGraphicsState()
	let gctx = NSGraphicsContext(bitmapImageRep: rep)!
	NSGraphicsContext.current = gctx
	gctx.cgContext.setShouldAntialias(true)
	drawIcon(gctx.cgContext, size: CGFloat(size))
	NSGraphicsContext.restoreGraphicsState()
	return rep.representation(using: .png, properties: [:])!
}

let iconset = NSTemporaryDirectory() + "popcorn-\(getpid()).iconset"
try? FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
for (name, size) in [("icon_16x16", 16), ("icon_16x16@2x", 32), ("icon_32x32", 32), ("icon_32x32@2x", 64),
                     ("icon_128x128", 128), ("icon_128x128@2x", 256), ("icon_256x256", 256),
                     ("icon_256x256@2x", 512), ("icon_512x512", 512), ("icon_512x512@2x", 1024)] {
	try! png(size: size).write(to: URL(fileURLWithPath: "\(iconset)/\(name).png"))
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset, "-o", outPath]
try! iconutil.run()
iconutil.waitUntilExit()
try? FileManager.default.removeItem(atPath: iconset)
print(iconutil.terminationStatus == 0 ? "Wrote \(outPath)" : "iconutil failed")
