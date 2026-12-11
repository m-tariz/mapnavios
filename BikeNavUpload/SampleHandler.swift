import ReplayKit
import CoreImage
import CoreMedia
import ImageIO
import Network
import UIKit

// Takes the iPhone screen, crops it to banner + zoomed map (240x320), sends JPEGs to the ESP32 (TCP 5000)
class SampleHandler: RPBroadcastSampleHandler {
    private let queue = DispatchQueue(label: "bikenav.net")
    private let ciContext = CIContext(options: nil)
    private let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
    private var host = ""
    private var conn: NWConnection?
    private var ready = false
    private var busy = false
    private var lastJPEG: Data?
    private var lastSent = Date.distantPast
    private var lastFrame = Date.distantPast
    private var timer: DispatchSourceTimer?
    private var running = false

    override func broadcastStarted(withSetupInfo setupInfo: [String: NSObject]?) {
        host = (setupInfo?["ip"] as? String) ?? ""
        running = true
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 0.3, repeating: 0.5)
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    override func broadcastFinished() {
        running = false
        timer?.cancel()
        queue.sync {
            conn?.cancel()
            conn = nil
        }
    }

    // ------------------------------------------------------------ network (runs on `queue`)
    private func tick() {
        guard running else { return }
        if conn == nil { connect(); return }
        // the ESP32 drops silent clients, so repeat the last picture while the screen is still
        if ready, Date().timeIntervalSince(lastSent) > 1.2, let jpg = lastJPEG { push(jpg) }
    }

    private func connect() {
        guard !host.isEmpty, let port = NWEndpoint.Port(rawValue: 5000) else { return }
        let c = NWConnection(host: NWEndpoint.Host(host), port: port, using: .tcp)
        c.stateUpdateHandler = { [weak self] state in
            guard let self = self else { return }
            switch state {
            case .ready:
                self.ready = true
            case .waiting:
                c.cancel()
            case .failed, .cancelled:
                self.ready = false
                self.busy = false
                self.conn = nil
            default:
                break
            }
        }
        conn = c
        c.start(queue: queue)
    }

    private func push(_ jpeg: Data) {
        guard ready, !busy, let c = conn else { return }
        var len = UInt32(jpeg.count).bigEndian
        var packet = Data(bytes: &len, count: 4)
        packet.append(jpeg)
        busy = true
        lastSent = Date()
        c.send(content: packet, completion: .contentProcessed { [weak self] error in
            self?.busy = false
            if error != nil { self?.conn?.cancel() }
        })
    }

    private func deliver(_ jpeg: Data) {
        queue.async {
            self.lastJPEG = jpeg
            self.push(jpeg)
        }
    }

    // ------------------------------------------------------------ frames
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .video, running else { return }
        let now = Date()
        if now.timeIntervalSince(lastFrame) < 0.15 { return }     // about 6 pictures a second
        lastFrame = now
        guard let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        var orientation = CGImagePropertyOrientation.up
        if let n = CMGetAttachment(sampleBuffer, key: RPVideoSampleOrientationKey as CFString, attachmentModeOut: nil) as? NSNumber,
           let o = CGImagePropertyOrientation(rawValue: n.uint32Value) {
            orientation = o
        }
        autoreleasepool {
            if let jpg = makeFrame(pixels, orientation) { deliver(jpg) }
        }
    }

    private func resized(_ image: CIImage, to size: CGSize) -> CIImage {
        let e = image.extent
        guard e.width > 0, e.height > 0, let f = CIFilter(name: "CILanczosScaleTransform") else { return image }
        let s = size.height / e.height
        f.setValue(image, forKey: kCIInputImageKey)
        f.setValue(s, forKey: kCIInputScaleKey)
        f.setValue(size.width / (e.width * s), forKey: kCIInputAspectRatioKey)
        return f.outputImage ?? image
    }

    private func near(_ a: UInt8, _ b: UInt8, _ c: UInt8, _ d: UInt8, _ e: UInt8, _ f: UInt8) -> Bool {
        let dr = Int(a) - Int(d), dg = Int(b) - Int(e), db = Int(c) - Int(f)
        return dr * dr + dg * dg + db * db < 45 * 45
    }

    // How many pixel rows at the top belong to the (solid colour) turn banner
    private func bannerRows(_ img: CIImage, w: CGFloat, h: CGFloat) -> Int {
        let cols = 96
        let region = CGRect(x: 0, y: h * 0.70, width: w, height: h * 0.30)
        let rows = max(2, Int(region.height * CGFloat(cols) / w))
        let strip = img.cropped(to: region).transformed(by: CGAffineTransform(translationX: 0, y: -region.minY))
        let small = resized(strip, to: CGSize(width: CGFloat(cols), height: CGFloat(rows)))
        var buf = [UInt8](repeating: 0, count: cols * rows * 4)
        ciContext.render(small, toBitmap: &buf, rowBytes: cols * 4,
                         bounds: CGRect(x: 0, y: 0, width: cols, height: rows),
                         format: .RGBA8, colorSpace: srgb)
        let ref = (cols - 3) * 4 + 4 * cols      // top-right area, second row
        let r0 = buf[ref], r1 = buf[ref + 1], r2 = buf[ref + 2]
        var last = -1, miss = 0
        for y in 0..<rows {
            var same = 0
            for i in 0..<24 {
                let x = Int((Double(i) + 0.5) * Double(cols) / 24.0)
                let p = (y * cols + x) * 4
                if near(buf[p], buf[p + 1], buf[p + 2], r0, r1, r2) { same += 1 }
            }
            if same >= 14 { last = y; miss = 0 } else { miss += 1; if miss >= 2 { break } }
        }
        let px = CGFloat(last + 2) * w / CGFloat(cols)
        return CGFloat(last) * w / CGFloat(cols) > h * 0.06 ? Int(px) : 0
    }

    private func makeFrame(_ pixels: CVPixelBuffer, _ orientation: CGImagePropertyOrientation) -> Data? {
        let oriented = CIImage(cvPixelBuffer: pixels).oriented(orientation)
        let ext = oriented.extent
        let img = oriented.transformed(by: CGAffineTransform(translationX: -ext.origin.x, y: -ext.origin.y))
        let w = ext.width, h = ext.height
        let ow: CGFloat = 240, oh: CGFloat = 320

        // banner on top (portrait only), sized from the picture itself
        var bannerSrc = 0
        if h > w {
            bannerSrc = bannerRows(img, w: w, h: h)
            if bannerSrc == 0 { bannerSrc = Int(h * 0.18) }
        }
        let bannerOut: CGFloat = bannerSrc > 0 ? min(CGFloat(bannerSrc) * ow / w, oh * 0.35) : 0
        let mapOut = oh - bannerOut

        // map zoom: show about 340pt of width, so text has the same size on any iPhone
        let zoom = min(max(w / (UIScreen.main.scale * 340), 1), 3)
        var cw = w / zoom
        var ch = cw * mapOut / ow
        if ch > h { ch = h; cw = ch * ow / mapOut }
        let left = min(max(w * 0.5 - cw / 2, 0), w - cw)
        let top = min(max(h * 0.66 - ch / 2, 0), h - ch)

        let mapRect = CGRect(x: left, y: h - top - ch, width: cw, height: ch)
        let map = resized(img.cropped(to: mapRect).transformed(by: CGAffineTransform(translationX: -mapRect.minX, y: -mapRect.minY)),
                          to: CGSize(width: ow, height: mapOut))
        var out = map.composited(over: CIImage(color: CIColor.black).cropped(to: CGRect(x: 0, y: 0, width: ow, height: oh)))
        if bannerOut > 0 {
            let bRect = CGRect(x: 0, y: h - CGFloat(bannerSrc), width: w, height: CGFloat(bannerSrc))
            let banner = resized(img.cropped(to: bRect).transformed(by: CGAffineTransform(translationX: 0, y: -bRect.minY)),
                                 to: CGSize(width: ow, height: bannerOut))
                .transformed(by: CGAffineTransform(translationX: 0, y: mapOut))
            out = banner.composited(over: out)
        }
        out = out.applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 1.25, kCIInputContrastKey: 1.12])
            .cropped(to: CGRect(x: 0, y: 0, width: ow, height: oh))

        var quality = 0.75
        var data = ciContext.jpegRepresentation(of: out, colorSpace: srgb,
            options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: quality])
        while let d = data, d.count > 40000, quality > 0.2 {
            quality -= 0.15
            data = ciContext.jpegRepresentation(of: out, colorSpace: srgb,
                options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: quality])
        }
        return data
    }
}
