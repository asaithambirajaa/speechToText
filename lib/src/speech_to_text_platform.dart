import 'package:flutter/services.dart';

typedef SpeechResultCallback = void Function(String text, bool isFinal);
typedef SpeechErrorCallback = void Function(String error);
typedef SpeechSoundLevelCallback = void Function(double level);

class SpeechToTextPlatform {
  static const MethodChannel _channel = MethodChannel('speech_to_text_package');

  SpeechResultCallback? onResult;
  SpeechErrorCallback? onError;
  SpeechSoundLevelCallback? onSoundLevel;
  VoidCallback? onListeningStarted;
  VoidCallback? onListeningStopped;

  SpeechToTextPlatform() {
    _channel.setMethodCallHandler(_handleMethod);
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    onResult = null;
    onError = null;
    onSoundLevel = null;
    onListeningStarted = null;
    onListeningStopped = null;
  }

  Future<dynamic> _handleMethod(MethodCall call) async {
    switch (call.method) {
      case 'onResult':
        onResult?.call(
          call.arguments['text'] as String,
          call.arguments['isFinal'] as bool,
        );
        break;
      case 'onError':
        onError?.call(call.arguments as String);
        break;
      case 'onSoundLevel':
        onSoundLevel?.call((call.arguments as num).toDouble());
        break;
      case 'onListeningStarted':
        onListeningStarted?.call();
        break;
      case 'onListeningStopped':
        onListeningStopped?.call();
        break;
    }
  }

  Future<bool> initialize() async {
    final result = await _channel.invokeMethod<bool>('initialize');
    return result ?? false;
  }

  Future<void> startListening({
    String locale = 'en-US',
    bool continuous = false,
    int? autoStopTimeout,
  }) async {
    await _channel.invokeMethod('startListening', {
      'locale': locale,
      'continuous': continuous,
      'autoStopTimeout': autoStopTimeout,
    });
  }

  Future<void> stopListening() async {
    await _channel.invokeMethod('stopListening');
  }

  Future<void> cancelListening() async {
    await _channel.invokeMethod('cancelListening');
  }

  Future<bool> get isAvailable async {
    final result = await _channel.invokeMethod<bool>('isAvailable');
    return result ?? false;
  }

  Future<bool> hasPermission() async {
    final result = await _channel.invokeMethod<bool>('hasPermission');
    return result ?? false;
  }

  Future<bool> requestPermission() async {
    final result = await _channel.invokeMethod<bool>('requestPermission');
    return result ?? false;
  }

  Future<List<String>> getAvailableLocales() async {
    final result = await _channel.invokeMethod<List<dynamic>>('getAvailableLocales');
    return result?.cast<String>() ?? [];
  }
}
