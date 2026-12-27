import SwiftUI
import UIKit

struct CameraScoringSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraSessionController()

    @State private var step: Step = .aim
    @State private var boardImage: UIImage?
    @State private var referenceImage: GrayImage?
    @State private var calibration: BoardCalibration?
    @State private var bullPoint: CGPoint?
    @State private var edgePoint: CGPoint?
    @State private var twentyPoint: CGPoint?
    @State private var detectedHit: DartHit?
    @State private var detectedTip: CGPoint?
    @State private var status = "Stand the phone facing the board, with the whole board in view."
    @State private var usingSample = false

    private enum Step {
        case aim
        case calibrate
        case ready
        case confirm
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text(status)
                    .font(.subheadline)
                    .foregroundStyle(Theme.cream)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .accessibilityIdentifier("cameraStatus")

                preview
                    .frame(maxWidth: .infinity)
                    .frame(height: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal)

                controls
                Spacer(minLength: 0)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Camera scoring")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .accessibilityIdentifier("cameraCloseButton")
                }
            }
            .onAppear { camera.start() }
            .onDisappear { camera.stop() }
        }
    }

    @ViewBuilder
    private var preview: some View {
        ZStack {
            Theme.panel
            if let boardImage {
                GeometryReader { proxy in
                    Image(uiImage: boardImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .overlay {
                            calibrationMarks(image: boardImage, viewSize: proxy.size)
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0).onEnded { value in
                                guard step == .calibrate else { return }
                                recordCalibrationTap(imagePoint(from: value.location, image: boardImage, viewSize: proxy.size))
                            }
                        )
                }
            } else if camera.cameraAvailable, camera.isRunning {
                CameraPreviewView(session: camera.captureSession)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera")
                        .font(.largeTitle)
                        .foregroundStyle(Theme.gold)
                    Text(camera.authorizationDenied ? "Camera access is off. You can still try the sample board." : "Camera preview will appear here. On a simulator, use the sample board.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
        }
        .accessibilityIdentifier("cameraPreview")
    }

    private func calibrationMarks(image: UIImage, viewSize: CGSize) -> some View {
        ZStack {
            mark(bullPoint, color: .red, image: image, viewSize: viewSize)
            mark(edgePoint, color: Theme.gold, image: image, viewSize: viewSize)
            mark(twentyPoint, color: .green, image: image, viewSize: viewSize)
            if let tip = detectedTip {
                Circle()
                    .fill(Theme.gold)
                    .frame(width: 12, height: 12)
                    .position(viewPoint(for: tip, image: image, in: viewSize))
            }
        }
    }

    @ViewBuilder
    private func mark(_ point: CGPoint?, color: Color, image: UIImage, viewSize: CGSize) -> some View {
        if let point {
            Circle()
                .stroke(color, lineWidth: 2)
                .frame(width: 18, height: 18)
                .position(viewPoint(for: point, image: image, in: viewSize))
        }
    }

    private var controls: some View {
        VStack(spacing: 8) {
            if step == .aim {
                Button("Capture board") { captureBoard() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.gold)
                    .foregroundStyle(.black)
                    .accessibilityIdentifier("captureBoardButton")
                Button("Use sample board") { useSampleBoard() }
                    .accessibilityIdentifier("useSampleBoardButton")
            }

            if step == .calibrate {
                Text(calibrationPrompt)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("calibrationPrompt")
            }

            if step == .ready {
                Button(usingSample ? "Score sample dart" : "Score dart") { scoreCurrentDart() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.gold)
                    .foregroundStyle(.black)
                    .disabled(store.phase != .throwing)
                    .accessibilityIdentifier(usingSample ? "scoreSampleDartButton" : "scoreDartButton")
                Button("Retake empty board") { saveReference() }
            }

            if step == .confirm, let detectedHit {
                Text("Detected \(detectedHit.spokenLabel)")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Theme.gold)
                    .accessibilityIdentifier("detectedHitLabel")
                HStack {
                    Button("Confirm") { confirmHit(detectedHit) }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.gold)
                        .foregroundStyle(.black)
                        .accessibilityIdentifier("confirmCameraHitButton")
                    Button("Change") { dismiss() }
                        .accessibilityIdentifier("changeCameraHitButton")
                    Button("Ignore") {
                        step = .ready
                        status = "Throw the next dart, then score it."
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var calibrationPrompt: String {
        if bullPoint == nil { return "Tap the bull." }
        if edgePoint == nil { return "Tap the outer edge of the double ring, straight above the bull if you can." }
        return "Tap the middle of the 20."
    }

    private func captureBoard() {
        guard let image = camera.snapshot() else {
            status = "No camera picture yet. Use the sample board, or allow camera access and try again."
            return
        }
        boardImage = image
        usingSample = false
        beginCalibration()
    }

    private func useSampleBoard() {
        usingSample = true
        let gray = SampleBoardImage.emptySample()
        boardImage = GrayImageConversion.uiImage(from: gray)
        calibration = SampleBoardImage.sampleCalibration
        referenceImage = gray
        bullPoint = SampleBoardImage.sampleCalibration.center
        edgePoint = CGPoint(
            x: SampleBoardImage.sampleCalibration.center.x,
            y: SampleBoardImage.sampleCalibration.center.y - SampleBoardImage.sampleCalibration.radius
        )
        twentyPoint = CGPoint(
            x: SampleBoardImage.sampleCalibration.center.x,
            y: SampleBoardImage.sampleCalibration.center.y - SampleBoardImage.sampleCalibration.radius * 0.7
        )
        step = .ready
        status = "Sample board ready. Score the sample dart, then confirm it."
    }

    private func beginCalibration() {
        bullPoint = nil
        edgePoint = nil
        twentyPoint = nil
        calibration = nil
        step = .calibrate
        status = "Tap the bull, then the outer double, then the 20."
    }

    private func recordCalibrationTap(_ point: CGPoint) {
        if bullPoint == nil {
            bullPoint = point
        } else if edgePoint == nil {
            edgePoint = point
        } else if twentyPoint == nil {
            twentyPoint = point
            if let bullPoint, let edgePoint, let twentyPoint {
                calibration = BoardCalibration.from(bull: bullPoint, outerEdge: edgePoint, twenty: twentyPoint)
                saveReference()
            }
        }
    }

    private func saveReference() {
        if usingSample {
            referenceImage = SampleBoardImage.emptySample()
        } else if let image = camera.snapshot() ?? boardImage,
                  let gray = GrayImageConversion.make(from: image) {
            referenceImage = gray
            boardImage = image
        }
        step = .ready
        status = "Empty board saved. Throw a dart, then tap Score dart."
    }

    private func scoreCurrentDart() {
        guard let calibration, let referenceImage else { return }
        let current: GrayImage?
        if usingSample {
            current = SampleBoardImage.sampleWithDart()
            boardImage = GrayImageConversion.uiImage(from: SampleBoardImage.sampleWithDart())
        } else if let image = camera.snapshot(), let gray = GrayImageConversion.make(from: image) {
            current = gray
            boardImage = image
        } else {
            current = nil
        }

        guard let current,
              let tip = DartTipDetector.tip(reference: referenceImage, current: current, calibration: calibration) else {
            status = "No new dart was found. Check the board is still and try again, or enter the dart manually."
            return
        }

        detectedTip = tip
        detectedHit = calibration.hit(at: tip)
        step = .confirm
        status = "Check the detected score before it is added."
    }

    private func confirmHit(_ hit: DartHit) {
        store.recordDart(hit)
        if usingSample {
            referenceImage = SampleBoardImage.sampleWithDart()
        } else if let image = camera.snapshot(), let gray = GrayImageConversion.make(from: image) {
            referenceImage = gray
        }
        detectedHit = nil
        detectedTip = nil
        if store.phase == .throwing {
            step = .ready
            status = "Score added. Throw the next dart, then score it."
        } else {
            dismiss()
        }
    }

    private func imagePoint(from location: CGPoint, image: UIImage, viewSize: CGSize) -> CGPoint {
        let imageSize = image.size
        let scale = min(viewSize.width / imageSize.width, viewSize.height / imageSize.height)
        let drawn = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
        let origin = CGPoint(x: (viewSize.width - drawn.width) / 2, y: (viewSize.height - drawn.height) / 2)
        let x = (location.x - origin.x) / scale
        let y = (location.y - origin.y) / scale
        return CGPoint(x: x, y: y)
    }

    private func viewPoint(for imagePoint: CGPoint, image: UIImage, in viewSize: CGSize) -> CGPoint {
        let scale = min(viewSize.width / image.size.width, viewSize.height / image.size.height)
        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let origin = CGPoint(x: (viewSize.width - drawn.width) / 2, y: (viewSize.height - drawn.height) / 2)
        return CGPoint(x: origin.x + imagePoint.x * scale, y: origin.y + imagePoint.y * scale)
    }
}
