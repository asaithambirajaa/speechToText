import Flutter
import Speech
import AVFoundation

public class SpeechToTextPlugin: NSObject, FlutterPlugin {
    private var channel: FlutterMethodChannel
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private var isContinuous = false
    private var currentLocale = "en-US"
    private var autoStopTimer: Timer?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "speech_to_text_package", binaryMessenger: registrar.messenger())
        let instance = SpeechToTextPlugin(channel: channel)
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    init(channel: FlutterMethodChannel) {
        self.channel = channel
        super.init()
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "initialize":
            SFSpeechRecognizer.requestAuthorization { status in
                DispatchQueue.main.async {
                    result(status == .authorized)
                }
            }
        case "hasPermission":
            let speechStatus = SFSpeechRecognizer.authorizationStatus()
            let audioStatus = AVAudioSession.sharedInstance().recordPermission
            result(speechStatus == .authorized && audioStatus == .granted)
        case "requestPermission":
            SFSpeechRecognizer.requestAuthorization { status in
                if status == .authorized {
                    AVAudioSession.sharedInstance().requestRecordPermission { granted in
                        DispatchQueue.main.async {
                            result(granted)
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        result(false)
                    }
                }
            }
        case "getAvailableLocales":
            let locales = SFSpeechRecognizer.supportedLocales().map { $0.identifier }
            result(locales)
        case "startListening":
            let args = call.arguments as? [String: Any]
            currentLocale = args?["locale"] as? String ?? "en-US"
            isContinuous = args?["continuous"] as? Bool ?? false
            let autoStopTimeout = args?["autoStopTimeout"] as? Int
            startRecognition(locale: currentLocale, autoStopTimeout: autoStopTimeout, result: result)
        case "stopListening":
            cancelAutoStop()
            stopRecognition()
            channel.invokeMethod("onListeningStopped", arguments: nil)
            result(nil)
        case "cancelListening":
            cancelAutoStop()
            recognitionTask?.cancel()
            stopRecognition()
            channel.invokeMethod("onListeningStopped", arguments: nil)
            result(nil)
        case "isAvailable":
            result(SFSpeechRecognizer()?.isAvailable ?? false)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func startRecognition(locale: String, autoStopTimeout: Int?, result: @escaping FlutterResult) {
        stopRecognition()

        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: locale))
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            result(FlutterError(code: "UNAVAILABLE", message: "Speech recognizer not available", details: nil))
            return
        }

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            result(FlutterError(code: "ERROR", message: "Unable to create request", details: nil))
            return
        }
        recognitionRequest.shouldReportPartialResults = true

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            result(FlutterError(code: "AUDIO_ERROR", message: error.localizedDescription, details: nil))
            return
        }

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
            // Calculate RMS sound level
            let channelData = buffer.floatChannelData?[0]
            let frameLength = Int(buffer.frameLength)
            if let data = channelData, frameLength > 0 {
                var sum: Float = 0
                for i in 0..<frameLength {
                    sum += data[i] * data[i]
                }
                let rms = sqrt(sum / Float(frameLength))
                let level = 20 * log10(max(rms, 0.000001))
                DispatchQueue.main.async {
                    self?.channel.invokeMethod("onSoundLevel", arguments: Double(level))
                }
            }
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            result(FlutterError(code: "ENGINE_ERROR", message: error.localizedDescription, details: nil))
            return
        }

        channel.invokeMethod("onListeningStarted", arguments: nil)
        setupAutoStop(timeout: autoStopTimeout)

        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] taskResult, error in
            guard let self = self else { return }
            if let taskResult = taskResult {
                let text = taskResult.bestTranscription.formattedString
                let isFinal = taskResult.isFinal
                self.channel.invokeMethod("onResult", arguments: ["text": text, "isFinal": isFinal])
                if isFinal {
                    self.cancelAutoStop()
                    self.stopRecognition()
                    if self.isContinuous {
                        self.startRecognition(locale: self.currentLocale, autoStopTimeout: autoStopTimeout, result: { _ in })
                    } else {
                        self.channel.invokeMethod("onListeningStopped", arguments: nil)
                    }
                }
            }
            if let error = error {
                self.cancelAutoStop()
                self.channel.invokeMethod("onError", arguments: error.localizedDescription)
                self.stopRecognition()
                self.channel.invokeMethod("onListeningStopped", arguments: nil)
            }
        }
        result(nil)
    }

    private func setupAutoStop(timeout: Int?) {
        guard let timeout = timeout else { return }
        cancelAutoStop()
        autoStopTimer = Timer.scheduledTimer(withTimeInterval: Double(timeout) / 1000.0, repeats: false) { [weak self] _ in
            self?.stopRecognition()
            self?.channel.invokeMethod("onListeningStopped", arguments: nil)
        }
    }

    private func cancelAutoStop() {
        autoStopTimer?.invalidate()
        autoStopTimer = nil
    }

    private func stopRecognition() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        speechRecognizer = nil
    }
}
