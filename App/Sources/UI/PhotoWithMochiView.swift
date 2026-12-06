import SwiftUI
import UIKit
import AVFoundation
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
    @State private var useTimer = true
    @State private var savedMessage: String?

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
            controls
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
                    .disabled(countdown != nil)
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
        guard let photo = await camera.capture() else {
            savedMessage = String(localized: "The photo didn't work. Please try again.")
            return
        }
        let composed = compose(photo)
        savedMessage = await PhotoSaver.save(composed)
    }

    /// Draws Mochi onto the photo at the same place and size as on screen.
    private func compose(_ photo: UIImage) -> UIImage {
        let screen = UIScreen.main.bounds.size
        let scaleX = photo.size.width / screen.width
        let scaleY = photo.size.height / screen.height
        let factor = max(scaleX, scaleY)
        let renderer = ImageRenderer(content: mochi)
        renderer.scale = factor
        let sprite = renderer.uiImage
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: photo.size, format: format).image { context in
            photo.draw(in: CGRect(origin: .zero, size: photo.size))
            context.cgContext.interpolationQuality = .none
            if let sprite {
                // The sprite was rendered at the photo's pixel density, so its point size times the factor is exact.
                let w = sprite.size.width * factor
                let h = sprite.size.height * factor
                let center = CGPoint(x: (screen.width / 2 + mochiOffset.width) * factor,
                                     y: (screen.height / 2 + mochiOffset.height) * factor)
                sprite.draw(in: CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h))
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
        if !session.outputs.contains(output), session.canAddOutput(output) { session.addOutput(output) }
        session.commitConfiguration()
        return true
    }

    func capture() async -> UIImage? {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
        }
    }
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
