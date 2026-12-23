import AVFoundation
import Foundation
import Observation
import Speech

@MainActor
@Observable
final class SpeechRecognizerService {
    var transcript: String = ""
    var isRecording: Bool = false
    var errorMessage: String?
    var audioLevel: Float = 0.0

    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var speechRecognizer: SFSpeechRecognizer?

    static var isAuthorized: Bool {
        SFSpeechRecognizer.authorizationStatus() == .authorized
    }

    static var isMicrophoneAuthorized: Bool {
        AVAudioApplication.shared.recordPermission == .granted
    }

    static func supportsOnDevice(locale: VoiceLanguage) -> Bool {
        SFSpeechRecognizer(locale: Locale(identifier: locale.rawValue))?.supportsOnDeviceRecognition ?? false
    }

    func requestPermissions() async -> (speech: Bool, mic: Bool) {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        let micGranted = await AVAudioApplication.requestRecordPermission()
        return (speechStatus == .authorized, micGranted)
    }

    func startRecording(locale: VoiceLanguage) async {
        stopRecording()
        errorMessage = nil

        let permissions = await requestPermissions()
        guard permissions.speech else {
            errorMessage = "Speech recognition permission is required. Please enable it in iOS Settings."
            return
        }
        guard permissions.mic else {
            errorMessage = "Microphone permission is required. Please enable it in iOS Settings."
            return
        }

        let recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale.rawValue))
        guard let recognizer, recognizer.isAvailable else {
            errorMessage = "Speech recognition for \(locale.shortLabel) is currently unavailable on this device."
            return
        }
        self.speechRecognizer = recognizer

        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: [.duckOthers])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "Could not configure audio session: \(error.localizedDescription)"
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Persian (fa-IR) often does not have an on-device pack; enable on-device only when supported.
        request.requiresOnDeviceRecognition = false
        self.recognitionRequest = request

        let engine = AVAudioEngine()
        self.audioEngine = engine
        let inputNode = engine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        guard recordingFormat.sampleRate > 0 && recordingFormat.channelCount > 0 else {
            errorMessage = "No active microphone input detected."
            return
        }

        transcript = ""
        isRecording = true

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            if let channelData = buffer.floatChannelData?[0] {
                let frameLength = Int(buffer.frameLength)
                var sum: Float = 0
                for i in 0..<frameLength {
                    sum += abs(channelData[i])
                }
                let avg = frameLength > 0 ? min(1.0, (sum / Float(frameLength)) * 8.0) : 0
                Task { @MainActor [weak self] in
                    self?.audioLevel = avg
                }
            }
        }

        engine.prepare()
        do {
            try engine.start()
        } catch {
            stopRecording()
            errorMessage = "Could not start audio engine: \(error.localizedDescription)"
            return
        }

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                }
                if let error {
                    // Ignore normal cancellation error code when user taps stop
                    let nsError = error as NSError
                    let isCancelled = nsError.domain == "kAFAssistantErrorDomain" && nsError.code == 216
                    if !isCancelled && self.isRecording && self.transcript.isEmpty {
                        self.errorMessage = error.localizedDescription
                    }
                    self.finishEngineCleanup()
                } else if result?.isFinal == true {
                    self.finishEngineCleanup()
                }
            }
        }
    }

    func stopRecording() {
        recognitionRequest?.endAudio()
        finishEngineCleanup()
    }

    private func finishEngineCleanup() {
        if let engine = audioEngine {
            if engine.isRunning {
                engine.stop()
            }
            engine.inputNode.removeTap(onBus: 0)
        }
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        audioEngine = nil
        isRecording = false
        audioLevel = 0.0

        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
