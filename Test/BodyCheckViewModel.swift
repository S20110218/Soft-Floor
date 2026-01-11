import Foundation
import AVFoundation
import Vision

class BodyCheckViewModel: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {

    // ===== Body Check 用 =====
    @Published var checkItems: [PoseCheckItem] = [
        PoseCheckItem(name: "頭 (Head)", joint: .nose),
        PoseCheckItem(name: "左腕 (Left Arm)", joint: .leftWrist),
        PoseCheckItem(name: "右腕 (Right Arm)", joint: .rightWrist),
        PoseCheckItem(name: "左足 (Left Leg)", joint: .leftAnkle),
        PoseCheckItem(name: "右足 (Right Leg)", joint: .rightAnkle)
    ]

    @Published var completionPercentage: Double = 0
    @Published var isComplete: Bool = false

    // ===== 骨格描画用（CameraPreviewView が使う）=====
    @Published var currentJoints: [VNHumanBodyPoseObservation.JointName : VNRecognizedPoint] = [:]

    // ===== Camera =====
    let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()

    override init() {
        super.init()
        setupCamera()
    }

    // MARK: - Camera Control

    func startSession() {
        if !captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                self.captureSession.startRunning()
            }
        }
    }

    func stopSession() {
        if captureSession.isRunning {
            DispatchQueue.global(qos: .userInitiated).async {
                self.captureSession.stopRunning()
            }
        }
    }

    // MARK: - Camera Setup

    private func setupCamera() {
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .high

        // フロントカメラ
        guard
            let camera = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                 for: .video,
                                                 position: .front),
            let input = try? AVCaptureDeviceInput(device: camera)
        else {
            captureSession.commitConfiguration()
            return
        }

        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }

        // Video Output
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(
            self,
            queue: DispatchQueue(label: "BodyCheckVideoQueue")
        )

        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }

        captureSession.commitConfiguration()
    }

    // MARK: - Capture Delegate

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        let request = VNDetectHumanBodyPoseRequest { [weak self] request, _ in
            guard
                let self = self,
                let observations = request.results as? [VNHumanBodyPoseObservation],
                let observation = observations.first
            else { return }

            self.processObservation(observation)
        }

        let handler = VNImageRequestHandler(
            cvPixelBuffer: pixelBuffer,
            orientation: .up,
            options: [:]
        )

        try? handler.perform([request])
    }

    // MARK: - Pose Processing

    private func processObservation(_ observation: VNHumanBodyPoseObservation) {
        DispatchQueue.main.async {

            // ===== 骨格描画用 Joint 更新 =====
            self.currentJoints = observation.availableJointNames.reduce(into: [:]) {
                if let point = try? observation.recognizedPoint($1) {
                    $0[$1] = point
                }
            }

            // ===== チェック項目更新 =====
            for index in self.checkItems.indices {
                let joint = self.checkItems[index].joint
                if
                    let point = try? observation.recognizedPoint(joint),
                    point.confidence > 0.3
                {
                    self.checkItems[index].isDetected = true
                }
            }

            let detectedCount = self.checkItems.filter { $0.isDetected }.count
            self.completionPercentage =
                Double(detectedCount) / Double(self.checkItems.count) * 100

            if detectedCount == self.checkItems.count {
                self.isComplete = true
            }
        }
    }
}

