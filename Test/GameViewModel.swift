import Foundation
import AVFoundation
import Vision

class GameViewModel: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var currentPose: GamePose = .armsUp
    @Published var totalScore = 0
    @Published var clearCount = 0
    @Published var currentSimilarityScore = 0
    @Published var totalTimeRemaining: Double = 180
    @Published var poseTimeRemaining: Double = 10
    @Published var gameEnded = false
    @Published var lastPoseCleared = false
    
    let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private var totalTimer: Timer?
    private var poseTimer: Timer?
    
    override init() {
        super.init()
        setupCamera()
    }
    
    func startGame() {
        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.startRunning()
        }
        
        DispatchQueue.main.async {
            self.startTimers()
            self.selectRandomPose()
        }
    }
    
    func stopGame() {
        DispatchQueue.global(qos: .userInitiated).async {
            self.captureSession.stopRunning()
        }
        
        DispatchQueue.main.async {
            self.totalTimer?.invalidate()
            self.poseTimer?.invalidate()
            self.gameEnded = true
        }
    }
    
    func resetGame() {
        totalScore = 0
        clearCount = 0
        currentSimilarityScore = 0
        totalTimeRemaining = 180
        poseTimeRemaining = 10
        gameEnded = false
        lastPoseCleared = false
        startGame()
    }
    
    private func setupCamera() {
        captureSession.sessionPreset = .high
        
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: camera) else { return }
        
        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }
        
        videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "gameVideoQueue"))
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        
        if captureSession.canAddOutput(videoOutput) {
            captureSession.addOutput(videoOutput)
        }
    }
    
    private func startTimers() {
        totalTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.totalTimeRemaining -= 1
            if self.totalTimeRemaining <= 0 {
                self.stopGame()
            }
        }
        
        poseTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.poseTimeRemaining -= 1
            
            if self.poseTimeRemaining <= 0 {
                self.evaluatePose()
                self.nextPose()
            }
        }
    }
    
    private func selectRandomPose() {
        currentPose = GamePose.allCases.randomElement() ?? .armsUp
        poseTimeRemaining = 10
        lastPoseCleared = false
        currentSimilarityScore = 0
    }
    
    private func nextPose() {
        selectRandomPose()
    }
    
    private func evaluatePose() {
        if currentSimilarityScore >= 30 {
            totalScore += 30
            clearCount += 1
            lastPoseCleared = true
        } else if currentSimilarityScore >= 20 {
            totalScore += 20
        } else if currentSimilarityScore >= 10 {
            totalScore += 10
        }
    }
    
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        
        let request = VNDetectHumanBodyPoseRequest { [weak self] request, error in
            guard let self = self,
                  let observations = request.results as? [VNHumanBodyPoseObservation],
                  let observation = observations.first else { return }
            
            self.calculateSimilarity(with: observation)
        }
        
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        try? handler.perform([request])
    }
    
    private func calculateSimilarity(with observation: VNHumanBodyPoseObservation) {
        let similarity = currentPose.calculateScore(observation: observation)
        
        DispatchQueue.main.async {
            self.currentSimilarityScore = similarity
            
            if similarity >= 30 && self.poseTimeRemaining > 0 && !self.lastPoseCleared {
                self.evaluatePose()
                self.nextPose()
            }
        }
    }
}
