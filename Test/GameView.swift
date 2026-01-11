
import SwiftUI

struct GameView: View {
    @StateObject private var viewModel = GameViewModel()
    @StateObject private var bodyCheckViewModel = BodyCheckViewModel()
    
    @Environment(\.presentationMode) var presentationMode
    @State private var showResults = false
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top bar
                HStack(alignment: .top, spacing: 15) {
                    
                    // Model display
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Model")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                        
                        ZStack {
                            RoundedRectangle(cornerRadius: 15)
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color.purple.opacity(0.6),
                                            Color.blue.opacity(0.6)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 160, height: 220)
                            
                            VStack(spacing: 10) {
                                Text(viewModel.currentPose.rawValue)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                                    .multilineTextAlignment(.center)
                                
                                Text(viewModel.currentPose.description)
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                            }
                        }
                        .shadow(radius: 10)
                    }
                    
                    Spacer()
                    
                    // User camera view
                    VStack(alignment: .trailing, spacing: 8) {
                        HStack(spacing: 10) {
                            Button {
                                presentationMode.wrappedValue.dismiss()
                            } label: {
                                Image(systemName: "house.fill")
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.blue)
                                    .clipShape(Circle())
                                    .shadow(radius: 5)
                            }
                            
                            Button {
                                viewModel.stopGame()
                                showResults = true
                            } label: {
                                Image(systemName: "stop.fill")
                                    .foregroundColor(.white)
                                    .frame(width: 44, height: 44)
                                    .background(Color.red)
                                    .clipShape(Circle())
                                    .shadow(radius: 5)
                            }
                        }
                        
                        VStack(spacing: 5) {
                            Text("You")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                            
                            ZStack {
                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(
                                        viewModel.currentSimilarityScore >= 30
                                        ? Color.green
                                        : Color.white.opacity(0.5),
                                        lineWidth: 3
                                    )
                                    .frame(width: 160, height: 220)
                                
                                CameraPreviewView(
                                    session: bodyCheckViewModel.captureSession,
                                    viewModel: bodyCheckViewModel
                                )
                                .frame(width: 154, height: 214)
                                .clipShape(RoundedRectangle(cornerRadius: 13))
                                
                                if viewModel.lastPoseCleared {
                                    VStack {
                                        Spacer()
                                        Text("CLEAR! 🎉")
                                            .font(.system(size: 20, weight: .bold))
                                            .foregroundColor(.white)
                                            .padding(8)
                                            .background(Color.green.opacity(0.8))
                                            .cornerRadius(10)
                                            .padding(.bottom, 10)
                                    }
                                }
                            }
                            .shadow(radius: 10)
                        }
                    }
                }
                .padding()
                
                // Stats
                VStack(spacing: 15) {
                    HStack(spacing: 20) {
                        StatBox(title: "Score", value: "\(viewModel.totalScore)", color: .yellow)
                        StatBox(title: "Clear", value: "\(viewModel.clearCount)", color: .green)
                    }
                    
                    HStack(spacing: 20) {
                        TimerBox(title: "Total", value: Int(viewModel.totalTimeRemaining), color: .blue)
                        TimerBox(title: "Pose", value: Int(viewModel.poseTimeRemaining), color: .orange)
                    }
                    
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    gradient: Gradient(colors: [
                                        viewModel.currentSimilarityScore >= 30
                                        ? Color.green.opacity(0.3)
                                        : Color.white.opacity(0.1),
                                        
                                        viewModel.currentSimilarityScore >= 30
                                        ? Color.mint.opacity(0.3)
                                        : Color.white.opacity(0.05)
                                    ]),
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 100)
                        
                        VStack(spacing: 5) {
                            Text("Similarity Score")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                            
                            HStack(alignment: .lastTextBaseline, spacing: 5) {
                                Text("\(viewModel.currentSimilarityScore)")
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundColor(
                                        viewModel.currentSimilarityScore >= 30
                                        ? .green
                                        : .white
                                    )
                                
                                Text("/ 40")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                        }
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.startGame()
            bodyCheckViewModel.startSession()
        }
        .onDisappear {
            viewModel.stopGame()
            bodyCheckViewModel.stopSession()
        }
        .onChange(of: viewModel.gameEnded) { ended in
            if ended {
                showResults = true
            }
        }
        .fullScreenCover(isPresented: $showResults) {
            ResultsView(
                score: viewModel.totalScore,
                clearCount: viewModel.clearCount,
                onHome: {
                    presentationMode.wrappedValue.dismiss()
                },
                onNextRoutine: {
                    showResults = false
                    viewModel.resetGame()
                }
            )
        }
    }
}
