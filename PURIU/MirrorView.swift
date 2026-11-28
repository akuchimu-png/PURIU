import AVFoundation
import SwiftUI
import UIKit

struct MirrorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var camera = MirrorCamera()
    @State private var cameraStatus: CameraStatus = .loading
    @State private var isShooting = false

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                vanityMirror(width: geometry.size.width, height: geometry.size.height)

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.title3.weight(.bold))
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.16), in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("もどる")
                .padding(18)

                Button {
                    isShooting = true
                } label: {
                    Label("撮影スタート", systemImage: "camera.fill")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(minWidth: 188, minHeight: 52)
                        .background(Color(red: 0.23, green: 0.09, blue: 0.20), in: Capsule())
                        .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("撮影スタート")
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)

                if isShooting {
                    ShootingCameraView(session: camera.session) {
                        isShooting = false
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Color(red: 0.23, green: 0.09, blue: 0.20))
        .background(Color(red: 0.96, green: 0.94, blue: 0.95).ignoresSafeArea())
        .task {
            cameraStatus = await camera.start()
        }
        .onDisappear { camera.stop() }
    }

    private func vanityMirror(width: CGFloat, height: CGFloat) -> some View {
        let bulbSize: CGFloat = 56
        let horizontalCount = 4
        let lightGap = min(86, max(42, (width - 20 - bulbSize * CGFloat(horizontalCount)) / CGFloat(horizontalCount - 1)))
        let verticalCount = max(5, Int((height - 20 + lightGap) / (bulbSize + lightGap)))

        return ZStack {
            mirrorSurface
                .padding(8)

            VStack {
                lightRow(count: horizontalCount, spacing: lightGap)
                Spacer(minLength: 0)
                lightRow(count: horizontalCount, spacing: lightGap)
            }
            .padding(10)

            HStack {
                lightColumn(count: verticalCount, bulbSize: bulbSize, spacing: lightGap)
                Spacer(minLength: 0)
                lightColumn(count: verticalCount, bulbSize: bulbSize, spacing: lightGap)
            }
            .padding(10)
        }
        .frame(width: width, height: height)
        .background(.linearGradient(colors: [.white, Color(white: 0.91), .white], startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay { Rectangle().strokeBorder(Color(white: 0.82), lineWidth: 1) }
    }

    private var mirrorSurface: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.93), Color(red: 0.73, green: 0.79, blue: 0.85), Color(white: 0.96)], startPoint: .topLeading, endPoint: .bottomTrailing)

            switch cameraStatus {
            case .loading:
                ProgressView()
            case .ready:
                MirrorPreview(session: camera.session)
                    .accessibilityLabel("前面カメラの鏡")
            case .denied, .unavailable:
                VStack(spacing: 10) {
                    Image(systemName: "camera")
                        .font(.largeTitle)
                        .accessibilityHidden(true)
                }
                .padding()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(.rect(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(white: 0.47), lineWidth: 1) }
    }

    private func lightRow(count: Int, spacing: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(0..<count, id: \.self) { _ in
                bulb
            }
        }
        .accessibilityHidden(true)
    }

    private func lightColumn(count: Int, bulbSize: CGFloat, spacing: CGFloat) -> some View {
        VStack(spacing: spacing) {
            Color.clear.frame(width: bulbSize, height: bulbSize)
            ForEach(0..<max(0, count - 2), id: \.self) { _ in
                bulb
            }
            Color.clear.frame(width: bulbSize, height: bulbSize)
        }
        .accessibilityHidden(true)
    }

    private var bulb: some View {
        Circle()
            .fill(.radialGradient(colors: [.white, .white, Color(white: 0.96)], center: .center, startRadius: 1, endRadius: 15))
            .overlay { Circle().strokeBorder(Color(white: 0.86), lineWidth: 1) }
            .frame(width: 56, height: 56)
            .shadow(color: .white.opacity(0.9), radius: 5)
            .shadow(color: .white.opacity(0.65), radius: 12)
            .shadow(color: Color(white: 0.84).opacity(0.65), radius: 3, y: 1)
    }
}

private enum CameraStatus: Sendable {
    case loading, ready, denied, unavailable
}

// The capture session is configured and started only on this serial queue.
private nonisolated final class MirrorCamera: @unchecked Sendable {
    let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "PURIU.mirror.camera")

    func start() async -> CameraStatus {
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) != nil else {
            return .unavailable
        }
        let authorized = await AVCaptureDevice.requestAccess(for: .video)
        guard authorized else { return .denied }
        guard !Task.isCancelled else { return .unavailable }

        return await withCheckedContinuation { continuation in
            queue.async {
                if self.session.inputs.isEmpty {
                    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
                          let input = try? AVCaptureDeviceInput(device: device),
                          self.session.canAddInput(input) else {
                        continuation.resume(returning: .unavailable)
                        return
                    }

                    self.configureBeautyMirrorLighting(for: device)
                    self.session.addInput(input)
                }
                self.session.startRunning()
                continuation.resume(returning: self.session.isRunning ? .ready : .unavailable)
            }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    private func configureBeautyMirrorLighting(for device: AVCaptureDevice) {
        guard (try? device.lockForConfiguration()) != nil else { return }
        defer { device.unlockForConfiguration() }

        if device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }

        let gentleBrightness: Float = 0.6
        let exposureBias = min(device.maxExposureTargetBias, max(device.minExposureTargetBias, gentleBrightness))
        device.setExposureTargetBias(exposureBias, completionHandler: nil)

        if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
            device.whiteBalanceMode = .continuousAutoWhiteBalance
        }
    }
}

private struct MirrorPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.videoGravity = .resizeAspectFill
        view.previewLayer.session = session
        view.configure()
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
        private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
        private var rotationObservation: NSKeyValueObservation?

        func configure() {
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else { return }
            if let connection = previewLayer.connection, connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = true
            }
            let rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: previewLayer)
            rotationCoordinator = rotation
            rotationObservation = rotation.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.initial, .new]) { [weak self] coordinator, _ in
                let angle = coordinator.videoRotationAngleForHorizonLevelPreview
                DispatchQueue.main.async { [weak self] in
                    guard let connection = self?.previewLayer.connection,
                          connection.isVideoRotationAngleSupported(angle) else { return }
                    connection.videoRotationAngle = angle
                }
            }
        }
    }
}

private struct ShootingCameraView: View {
    let session: AVCaptureSession
    let onBack: () -> Void

    var body: some View {
        ZStack {
            MirrorPreview(session: session)
                .ignoresSafeArea()

            LinearGradient(
                colors: [.black.opacity(0.34), .clear, .black.opacity(0.24)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.black.opacity(0.28), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("鏡に戻る")
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(18)

            VStack(spacing: 14) {
                Text("撮影スタート")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)

                Circle()
                    .fill(.white)
                    .frame(width: 72, height: 72)
                    .overlay { Circle().strokeBorder(.black.opacity(0.25), lineWidth: 5) }
                    .shadow(color: .black.opacity(0.2), radius: 5, y: 2)
                    .accessibilityLabel("シャッターボタン")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 38)
        }
        .preferredColorScheme(.dark)
    }
}
