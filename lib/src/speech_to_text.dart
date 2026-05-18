import 'dart:ui';

import 'speech_to_text_platform.dart';

export 'speech_to_text_platform.dart' show SpeechResultCallback, SpeechErrorCallback, SpeechSoundLevelCallback;

class SpeechToText {
  final SpeechToTextPlatform _platform = SpeechToTextPlatform();

  SpeechResultCallback? onResult;
  SpeechErrorCallback? onError;
  SpeechSoundLevelCallback? onSoundLevel;
  VoidCallback? onListeningStarted;
  VoidCallback? onListeningStopped;

  bool _isInitialized = false;
  bool _isListening = false;
  bool _isDisposed = false;

  bool get isInitialized => _isInitialized;
  bool get isListening => _isListening;

  Future<bool> initialize() async {
    _platform.onResult = (text, isFinal) => onResult?.call(text, isFinal);
    _platform.onError = (error) => onError?.call(error);
    _platform.onSoundLevel = (level) => onSoundLevel?.call(level);
    _platform.onListeningStarted = () {
      _isListening = true;
      onListeningStarted?.call();
    };
    _platform.onListeningStopped = () {
      _isListening = false;
      onListeningStopped?.call();
    };
    _isInitialized = await _platform.initialize();
    return _isInitialized;
  }

  /// Start listening for speech.
  /// [locale] - Language locale (e.g. 'en-US', 'hi-IN')
  /// [continuous] - If true, keeps listening after each result
  /// [autoStopTimeout] - Milliseconds of silence before auto-stopping (null = platform default)
  Future<void> startListening({
    String locale = 'en-US',
    bool continuous = false,
    int? autoStopTimeout,
  }) async {
    if (_isDisposed) return;
    if (!_isInitialized) throw StateError('SpeechToText not initialized');
    await _platform.startListening(
      locale: locale,
      continuous: continuous,
      autoStopTimeout: autoStopTimeout,
    );
  }

  /// Stop listening and process final result.
  Future<void> stopListening() async {
    await _platform.stopListening();
  }

  /// Cancel listening without processing result.
  Future<void> cancelListening() async {
    if (_isDisposed) return;
    await _platform.cancelListening();
  }

  /// Check if speech recognition is available on this device.
  Future<bool> get isAvailable => _platform.isAvailable;

  /// Check if microphone permission is granted.
  Future<bool> hasPermission() => _platform.hasPermission();

  /// Request microphone/speech permission.
  Future<bool> requestPermission() => _platform.requestPermission();

  /// Get list of available locales on this device.
  Future<List<String>> getAvailableLocales() => _platform.getAvailableLocales();

  /// Dispose resources and clear callbacks to prevent memory leaks.
  void dispose() {
    _isDisposed = true;
    _isListening = false;
    _isInitialized = false;
    onResult = null;
    onError = null;
    onSoundLevel = null;
    onListeningStarted = null;
    onListeningStopped = null;
    _platform.dispose();
  }
}
