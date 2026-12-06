import SwiftUI
import UIKit
import AVFoundation
import CoreImage
import Photos
import MeowtownCore

/// Takes a photo with your camera and Mochi standing in the picture. Drag Mochi to move her, pinch to resize.
struct PhotoWithMochiView: View {
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    @State private var camera = CameraController()
    @State private var mochiOffset = CGSize(width: 60, height: 120)
    @State private var dragStart = CGSize.zero
    @State private var mochiScale: CGFloat = 6
    @State private var scaleStart: CGFloat = 6
    @State private var countdown: Int?
    /// Off by default: the shutter takes the picture at once. The 3-second timer is there for selfies (Alvin: the
    /// photo felt laggy, and the timer being on was most of it).
    @State private var useTimer = false
    @State private var savedMessage: String?
    /// After the shutter: the finished picture to look at, keep, share or retake (Alvin: review it straight away).
    @State private var review: UIImage?
    @State private var developing = false
    @State private var flash = false
    /// Counts shutter presses, so a full-quality photo that arrives after Retake doesn't replace the next one.
    @State private var shot = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch camera.state {
            case .running:
                GeometryReader { geo in
                    ZStack {
                        CameraPreview(session: camera.session)
                        mochi
                            .offset(mochiOffset)
                            .gesture(DragGesture()
                                .onChanged { mochiOffset = CGSize(width: dragStart.width + $0.translation.width,
                                                                  height: dragStart.height + $0.translation.height) }
                                .onEnded { _ in dragStart = mochiOffset })
                            .simultaneousGesture(MagnificationGesture()
                                .onChanged { mochiScale = min(14, max(3, scaleStart * $0)) }
                                .onEnded { _ in scaleStart = mochiScale })
                            .accessibilityLabel(Text("\(game.catName), drag to move"))
                        if let countdown {
                            Text("\(countdown)").font(.system(size: 96, weight: .bold)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(24)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .ignoresSafeArea()
            case .denied:
                message(String(localized: "Meowtown needs your camera for photos with \(game.catName). You can allow it in Settings."), showSettings: true)
            case .unavailable:
                message(String(localized: "There's no camera available here."), showSettings: false)
            case .starting:
                ProgressView().tint(.white)
            }
            if review == nil { controls }
            if flash { Color.white.ignoresSafeArea().allowsHitTesting(false) }
            if developing {
                ProgressView().tint(.white).scaleEffect(1.4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.25).ignoresSafeArea())
            }
            if let review { reviewScreen(review) }
        }
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .alert(Text(savedMessage ?? ""), isPresented: Binding(get: { savedMessage != nil }, set: { if !$0 { savedMessage = nil } })) {
            Button("OK") { savedMessage = nil }
        }
    }

    private var mochi: some View {
        PixelSprite(grid: SpriteGrids.sit, coat: game.player?.coat ?? .calico, scale: mochiScale.rounded(),
                    outfits: game.player?.outfitsWorn ?? [])
    }

    private var controls: some View {
        VStack {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.headline).foregroundStyle(.white)
                        .frame(width: Theme.touch, height: Theme.touch).background(.white.opacity(0.18), in: Circle())
                }
                .accessibilityLabel(Text("Close"))
                Spacer()
                Text("Photo with \(game.catName)").font(.headline).foregroundStyle(.white)
                Spacer()
                Color.clear.frame(width: Theme.touch, height: Theme.touch)
            }
            Spacer()
            if camera.state == .running {
                Text("Drag \(game.catName) to move. Pinch to resize.")
                    .font(.footnote).padding(8).background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
                HStack {
                    Button { useTimer.toggle() } label: {
                        Text(useTimer ? "3s" : "Off").font(.footnote.weight(.semibold)).foregroundStyle(.white)
                            .frame(width: 48, height: 48).background(.white.opacity(0.18), in: Circle())
                    }
                    .accessibilityLabel(Text(useTimer ? "Timer, 3 seconds" : "Timer off"))
                    Spacer()
                    Button { Task { await take() } } label: {
                        Circle().strokeBorder(.white, lineWidth: 5).frame(width: 76, height: 76)
                            .background(Circle().fill(.white.opacity(0.35)))
                    }
                    .accessibilityLabel(Text("Take photo"))
                    .disabled(countdown != nil || developing || review != nil)
                    Spacer()
                    Button { camera.flip() } label: {
                        Image(systemName: "arrow.triangle.2.circlepath.camera").foregroundStyle(.white)
                            .frame(width: 48, height: 48).background(.white.opacity(0.18), in: Circle())
                    }
                    .accessibilityLabel(Text("Switch camera"))
                }
                .padding(.horizontal, 24)
            }
        }
        // Clear of the rounded screen corners (Alvin: the close button sat too close to the edge).
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private func message(_ text: String, showSettings: Bool) -> some View {
        VStack(spacing: 16) {
            PixelSprite(grid: SpriteGrids.sit, coat: game.player?.coat ?? .calico, scale: 6)
            Text(text).foregroundStyle(.white).multilineTextAlignment(.center)
            if showSettings, let url = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { UIApplication.shared.open(url) }.buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(32)
    }

    private func take() async {
        if useTimer {
            for n in stride(from: 3, through: 1, by: -1) {
                countdown = n
                try? await Task.sleep(for: .seconds(1))
            }
            countdown = nil
        }
        // The moment you press: a flash, and the picture you saw freezes straight into the review. The full-quality
        // photo is taken at the same time and quietly replaces it a moment later.
        withAnimation(.easeOut(duration: 0.05)) { flash = true }
        Haptics.tap()
        shot += 1
        let thisShot = shot
        let screen = UIScreen.main.bounds.size
        let sprite = spriteImage(scale: 3)
        let offset = mochiOffset
        let still = camera.currentFrame()
        let mirrored = camera.isFront
        let full = Task { await camera.capture() }
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            withAnimation(.easeOut(duration: 0.25)) { flash = false }
        }
        if let still {
            let quick = await Task.detached(priority: .userInitiated) {
                Self.compose(still, sprite: sprite, screen: screen, mochiOffset: offset, mirrored: mirrored)
            }.value
            withAnimation(.easeOut(duration: 0.15)) { review = quick }
        } else {
            developing = true
        }
        let photo = await full.value
        developing = false
        guard let photo else {
            if still == nil { savedMessage = String(localized: "The photo didn't work. Please try again.") }
            return
        }
        let composed = await Task.detached(priority: .userInitiated) {
            Self.compose(photo, sprite: sprite, screen: screen, mochiOffset: offset, mirrored: mirrored)
        }.value
        // Only if you're still looking at this shot (not after Retake).
        guard shot == thisShot, review != nil || still == nil else { return }
        review = composed
    }

    /// The finished photo, full screen, with Retake, Share and Save.
    private func reviewScreen(_ image: UIImage) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Image(uiImage: image).resizable().scaledToFit().ignoresSafeArea()
            VStack {
                Spacer()
                HStack(spacing: 12) {
                    Button { shot += 1; withAnimation { review = nil } } label: {
                        Label("Retake", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity, minHeight: Theme.touch)
                    }
                    .foregroundStyle(.white)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                    ShareLink(item: Image(uiImage: image), preview: SharePreview(Text("Me and \(game.catName)"), image: Image(uiImage: image))) {
                        Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: Theme.touch)
                    }
                    .foregroundStyle(.white)
                    .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14))
                    Button { Task { savedMessage = await PhotoSaver.save(image) } } label: {
                        Label("Save", systemImage: "square.and.arrow.down").frame(maxWidth: .infinity, minHeight: Theme.touch)
                    }
                    .foregroundStyle(Theme.ink)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                }
                .font(.subheadline.weight(.semibold))
                .padding(16)
            }
        }
        .transition(.opacity)
    }

    /// Your cat as an image, drawn small; it's scaled up without smoothing when composed.
    private func spriteImage(scale: CGFloat) -> UIImage? {
        let renderer = ImageRenderer(content: mochi)
        renderer.scale = scale
        return renderer.uiImage
    }

    /// Crops the photo to what the screen showed (the preview fills the screen), keeps it a sensible size, and draws
    /// your cat at the same place and size as on screen. Runs off the main thread so the camera stays smooth.
    nonisolated static func compose(_ photo: UIImage, sprite: UIImage?, screen: CGSize, mochiOffset: CGSize,
                                    mirrored: Bool = false) -> UIImage {
        let aspect = screen.width / max(1, screen.height)
        // The photo as it's meant to be seen (UIImage.size already allows for orientation).
        let full = photo.size
        var crop = full
        if full.width / full.height > aspect { crop.width = full.height * aspect } else { crop.height = full.width / aspect }
        let longest: CGFloat = 2_400
        let shrink = min(1, longest / max(crop.width, crop.height))
        let out = CGSize(width: (crop.width * shrink).rounded(), height: (crop.height * shrink).rounded())
        let factor = out.width / screen.width
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: out, format: format).image { context in
            let drawn = CGSize(width: full.width * shrink, height: full.height * shrink)
            if mirrored {
                // Flip left to right for the photo only; the cat is drawn the right way round afterwards.
                context.cgContext.saveGState()
                context.cgContext.translateBy(x: out.width, y: 0)
                context.cgContext.scaleBy(x: -1, y: 1)
            }
            photo.draw(in: CGRect(x: (out.width - drawn.width) / 2, y: (out.height - drawn.height) / 2,
                                  width: drawn.width, height: drawn.height))
            if mirrored { context.cgContext.restoreGState() }
            context.cgContext.interpolationQuality = .none
            if let sprite {
                // The sprite was drawn at 3x its on-screen point size.
                let w = sprite.size.width * factor
                let h = sprite.size.height * factor
                let centre = CGPoint(x: (screen.width / 2 + mochiOffset.width) * factor,
                                     y: (screen.height / 2 + mochiOffset.height) * factor)
                sprite.draw(in: CGRect(x: centre.x - w / 2, y: centre.y - h / 2, width: w, height: h))
            }
        }
    }
}

enum PhotoSaver {
    /// Saves to Photos with add-only access. Returns a message for the user.
    static func save(_ image: UIImage) async -> String {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            return String(localized: "To save photos, allow Meowtown to add to your Photos in Settings.")
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            return String(localized: "Saved to your Photos.")
        } catch {
            Log.app.error("Saving photo failed: \(error.localizedDescription, privacy: .public)")
            return String(localized: "The photo couldn't be saved. Please try again.")
        }
    }
}

/// Owns the camera session.
@MainActor
@Observable
final class CameraController: NSObject {
    enum State: Equatable { case starting, running, denied, unavailable }
    private(set) var state: State = .starting
    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let output = AVCapturePhotoOutput()
    /// The live picture, kept one frame at a time so the shutter can freeze what you see instantly.
    @ObservationIgnored private let videoOutput = AVCaptureVideoDataOutput()
    @ObservationIgnored private let frames = LatestFrame()
    @ObservationIgnored private let frameQueue = DispatchQueue(label: "meowtown.camera.frames")
    @ObservationIgnored private var rotation: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var position: AVCaptureDevice.Position = .back
    @ObservationIgnored private var continuation: CheckedContinuation<UIImage?, Never>?

    func start() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: break
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .video) else { state = .denied; return }
        default:
            state = .denied
            return
        }
        guard configure(position: position) else { state = .unavailable; return }
        let session = self.session
        await Task.detached { session.startRunning() }.value
        state = .running
    }

    func stop() {
        let session = self.session
        Task.detached { session.stopRunning() }
    }

    func flip() {
        position = position == .back ? .front : .back
        _ = configure(position: position)
    }

    private func configure(position: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let input = try? AVCaptureDeviceInput(device: device) else { return false }
        session.beginConfiguration()
        session.sessionPreset = .photo
        session.inputs.forEach { session.removeInput($0) }
        if session.canAddInput(input) { session.addInput(input) }
        if !session.outputs.contains(output), session.canAddOutput(output) {
            session.addOutput(output)
            output.maxPhotoQualityPrioritization = .balanced
            if output.isResponsiveCaptureSupported { output.isResponsiveCaptureEnabled = true }
        }
        if !session.outputs.contains(videoOutput), session.canAddOutput(videoOutput) {
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.setSampleBufferDelegate(frames, queue: frameQueue)
            session.addOutput(videoOutput)
        }
        // Upright. Mirroring for the front camera is done when the picture is put together, not by the camera,
        // so the photo always matches the preview (Alvin: selfies came out reversed).
        // The angle comes from the system's rotation coordinator for this camera, rather than a fixed 90 degrees,
        // which is right for the back camera but not always for the front one (Alvin: selfies came out rotated).
        rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        let angle = rotation?.videoRotationAngleForHorizonLevelCapture ?? 90
        for connection in [output.connection(with: .video), videoOutput.connection(with: .video)].compactMap({ $0 }) {
            if connection.isVideoRotationAngleSupported(angle) { connection.videoRotationAngle = angle }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = false
            }
        }
        session.commitConfiguration()
        return true
    }

    func capture() async -> UIImage? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            if let angle = rotation?.videoRotationAngleForHorizonLevelCapture,
               let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(angle) {
                connection.videoRotationAngle = angle
            }
            let settings = AVCapturePhotoSettings()
            settings.photoQualityPrioritization = .balanced
            output.capturePhoto(with: settings, delegate: self)
        }
    }

    /// The frame on screen right now, as a picture. Instant, so the review can open the moment you press.
    func currentFrame() -> UIImage? { frames.image() }

    /// The front camera's preview is a mirror, so its photos are mirrored to match.
    var isFront: Bool { position == .front }
}

extension CameraController: AVCapturePhotoCaptureDelegate {
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap(UIImage.init(data:))
        Task { @MainActor in
            self.continuation?.resume(returning: image)
            self.continuation = nil
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer {
            // The layer class is set above, so this cast always succeeds.
            layer as? AVCaptureVideoPreviewLayer ?? AVCaptureVideoPreviewLayer()
        }
    }
}

/// Holds the newest camera frame. Frames arrive on the camera's own queue; the shutter reads the last one.
final class LatestFrame: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private var buffer: CVPixelBuffer?
    private let context = CIContext()

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lock.lock(); buffer = pixels; lock.unlock()
    }

    func image() -> UIImage? {
        lock.lock(); let pixels = buffer; lock.unlock()
        guard let pixels else { return nil }
        let image = CIImage(cvPixelBuffer: pixels)
        guard let cg = context.createCGImage(image, from: image.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}
