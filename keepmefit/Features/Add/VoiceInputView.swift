import SwiftUI
import Speech
import Combine
import AVFoundation

struct VoiceInputView: View {
    @StateObject private var speechManager = SpeechRecognitionManager()
    @State private var isRecording = false
    @State private var transcribedText = ""
    @State private var parsedFood: [ParsedFoodItem] = []
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isProcessing = false

    var body: some View {
        VStack(spacing: 24) {
            if let error = speechManager.errorMessage {
                // Error state
                LiquidGlassCard {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(.orange)

                        Text("Voice Input Unavailable")
                            .font(.title3.bold())

                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        if speechManager.authorizationStatus == .denied || speechManager.authorizationStatus == .restricted {
                            Button {
                                if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(settingsUrl)
                                }
                            } label: {
                                Label("Open Settings", systemImage: "gear")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.blue.gradient)
                                    .cornerRadius(12)
                            }
                        } else {
                            Button {
                                speechManager.requestAuthorization()
                            } label: {
                                Label("Try Again", systemImage: "arrow.clockwise")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.green.gradient)
                                    .cornerRadius(12)
                            }
                        }
                    }
                    .padding(.vertical, 20)
                }
            } else if !speechManager.isAuthorized {
                // Requesting permission state
                LiquidGlassCard {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)

                        Text("Requesting Permission")
                            .font(.title3.bold())

                        Text("Please allow access to speech recognition and microphone to use voice input.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 20)
                }
            } else {
                // Normal state - authorized
                LiquidGlassCard {
                    VStack(spacing: 20) {
                        Image(systemName: isRecording ? "waveform" : "mic.fill")
                            .font(.system(size: 50))
                            .foregroundStyle(isRecording ? .red : .green)
                            .symbolEffect(.variableColor.iterative, options: .repeating, isActive: isRecording)

                        Text(isRecording ? "Listening..." : "Tap to speak")
                            .font(.title3.bold())

                        Text("Say something like:\n\"I had 2 rotis with dal and a cup of chai\"")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 20)
                }

                if !transcribedText.isEmpty {
                    LiquidGlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("You said:", systemImage: "quote.bubble")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text(transcribedText)
                                .font(.body)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                Button {
                    toggleRecording()
                } label: {
                    HStack {
                        if isProcessing {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: isRecording ? "stop.fill" : "mic.fill")
                        }
                        Text(isRecording ? "Stop Recording" : (isProcessing ? "Processing..." : "Start Recording"))
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(isRecording ? Color.red.gradient : Color.green.gradient)
                    )
                }
                .buttonStyle(BouncyButton())
                .disabled(isProcessing)

                if !parsedFood.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Parsed Items")
                                .font(.headline)

                            Spacer()

                            Text("Demo Mode")
                                .font(.caption)
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(.orange.opacity(0.15)))
                        }

                        ForEach(parsedFood) { item in
                            ParsedFoodRow(item: item)
                        }

                        LiquidGlassButton("Add All to Log", icon: "plus.circle.fill") {
                            // Add meals logic - show demo message
                            showError = true
                            errorMessage = "This feature requires backend connection. Demo data shown for preview."
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }

            Spacer()
        }
        .onAppear {
            speechManager.requestAuthorization()
        }
        .alert("Notice", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private func toggleRecording() {
        if isRecording {
            speechManager.stopRecording()
            isRecording = false
            parseTranscribedText()
        } else {
            transcribedText = ""
            parsedFood = []

            do {
                try speechManager.startRecording { text in
                    transcribedText = text
                }
                isRecording = true
            } catch {
                showError = true
                errorMessage = "Failed to start recording: \(error.localizedDescription)"
            }
        }
    }

    private func parseTranscribedText() {
        guard !transcribedText.isEmpty else { return }

        isProcessing = true

        // Simulate API call with demo data
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            parsedFood = [
                ParsedFoodItem(name: "Roti", quantity: 2, unit: "piece", calories: 142),
                ParsedFoodItem(name: "Dal", quantity: 1, unit: "bowl", calories: 150),
                ParsedFoodItem(name: "Chai", quantity: 1, unit: "cup", calories: 75)
            ]
            isProcessing = false
        }
    }
}

struct ParsedFoodRow: View {
    let item: ParsedFoodItem

    var body: some View {
        LiquidGlassCard(padding: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.name)
                        .font(.subheadline.weight(.medium))
                    Text("\(item.quantity) \(item.unit)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(item.calories) kcal")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.orange)
            }
        }
    }
}

class SpeechRecognitionManager: ObservableObject {
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine: AVAudioEngine?

    @Published var isAuthorized = false
    @Published var authorizationStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @Published var errorMessage: String?

    init() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-IN"))
    }

    func requestAuthorization() {
        errorMessage = nil

        // Request speech recognition permission
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                self?.authorizationStatus = status

                switch status {
                case .authorized:
                    // Also need microphone permission
                    self?.requestMicrophonePermission()
                case .denied:
                    self?.isAuthorized = false
                    self?.errorMessage = "Speech recognition permission denied. Please enable it in Settings to use voice input."
                case .restricted:
                    self?.isAuthorized = false
                    self?.errorMessage = "Speech recognition is restricted on this device."
                case .notDetermined:
                    self?.isAuthorized = false
                @unknown default:
                    self?.isAuthorized = false
                    self?.errorMessage = "Unknown authorization status."
                }
            }
        }
    }

    private func requestMicrophonePermission() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                if granted {
                    self?.isAuthorized = true
                    self?.errorMessage = nil
                } else {
                    self?.isAuthorized = false
                    self?.errorMessage = "Microphone access denied. Please enable it in Settings to use voice input."
                }
            }
        }
    }

    func startRecording(onTranscription: @escaping (String) -> Void) throws {
        // Check if speech recognizer is available
        guard let speechRecognizer = speechRecognizer else {
            throw SpeechError.recognizerNotAvailable
        }

        guard speechRecognizer.isAvailable else {
            throw SpeechError.recognizerNotAvailable
        }

        // Cancel any ongoing task
        recognitionTask?.cancel()
        recognitionTask = nil

        // Configure audio session
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw SpeechError.audioSessionError(error)
        }

        // Create new audio engine
        audioEngine = AVAudioEngine()
        guard let audioEngine = audioEngine else {
            throw SpeechError.audioEngineError
        }

        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw SpeechError.requestCreationFailed
        }

        recognitionRequest.shouldReportPartialResults = true

        // Get input node
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        // Check for valid format
        guard recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 else {
            throw SpeechError.invalidAudioFormat
        }

        // Install tap
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }

        // Start recognition task
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { result, error in
            if let result = result {
                DispatchQueue.main.async {
                    onTranscription(result.bestTranscription.formattedString)
                }
            }

            if error != nil {
                self.stopRecording()
            }
        }

        // Start audio engine
        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            throw SpeechError.audioEngineError
        }
    }

    func stopRecording() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        recognitionRequest = nil
        recognitionTask = nil
        audioEngine = nil

        // Deactivate audio session
        try? AVAudioSession.sharedInstance().setActive(false)
    }
}

enum SpeechError: Error, LocalizedError {
    case recognizerNotAvailable
    case audioSessionError(Error)
    case audioEngineError
    case requestCreationFailed
    case invalidAudioFormat

    var errorDescription: String? {
        switch self {
        case .recognizerNotAvailable:
            return "Speech recognition is not available on this device."
        case .audioSessionError(let error):
            return "Audio session error: \(error.localizedDescription)"
        case .audioEngineError:
            return "Failed to start audio engine."
        case .requestCreationFailed:
            return "Failed to create speech recognition request."
        case .invalidAudioFormat:
            return "Invalid audio format. Please check your microphone."
        }
    }
}

#Preview {
    VoiceInputView()
}
