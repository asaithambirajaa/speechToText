import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

@JS('SpeechRecognition')
external JSFunction? get _speechRecognition;

@JS('webkitSpeechRecognition')
external JSFunction? get _webkitSpeechRecognition;

class SpeechToTextPluginWeb {
  static const String _channelName = 'speech_to_text_package';
  late MethodChannel _channel;
  JSObject? _recognition;
  Timer? _autoStopTimer;

  static void registerWith(Registrar registrar) {
    final instance = SpeechToTextPluginWeb();
    instance._channel = MethodChannel(
      _channelName,
      const StandardMethodCodec(),
      registrar,
    );
    instance._channel.setMethodCallHandler(instance._handleMethodCall);
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'initialize':
        return _isSupported();
      case 'hasPermission':
        return _isSupported();
      case 'requestPermission':
        return _isSupported();
      case 'getAvailableLocales':
        return <String>['en-US', 'en-GB', 'en-IN', 'hi-IN', 'ta-IN', 'te-IN', 'kn-IN', 'ml-IN', 'bn-IN', 'gu-IN', 'mr-IN', 'pa-IN', 'ur-IN', 'es-ES', 'fr-FR', 'de-DE', 'it-IT', 'pt-BR', 'ja-JP', 'ko-KR', 'zh-CN', 'zh-TW', 'ar-SA', 'ru-RU', 'nl-NL', 'pl-PL', 'tr-TR', 'th-TH', 'vi-VN', 'id-ID'];
      case 'startListening':
        final args = call.arguments as Map<dynamic, dynamic>?;
        final locale = args?['locale'] as String? ?? 'en-US';
        final continuous = args?['continuous'] as bool? ?? false;
        final autoStopTimeout = args?['autoStopTimeout'] as int?;
        _startListening(locale, continuous, autoStopTimeout);
        return null;
      case 'stopListening':
        _stopListening();
        return null;
      case 'cancelListening':
        _cancelListening();
        return null;
      case 'isAvailable':
        return _isSupported();
      default:
        throw PlatformException(code: 'Unimplemented', message: '${call.method} not implemented');
    }
  }

  bool _isSupported() {
    return _speechRecognition != null || _webkitSpeechRecognition != null;
  }

  void _startListening(String locale, bool continuous, int? autoStopTimeout) {
    _stopListening();

    final constructor = _speechRecognition ?? _webkitSpeechRecognition;
    if (constructor == null) return;

    _recognition = constructor.callAsConstructor<JSObject>();
    final recognition = _recognition!;

    recognition['lang'] = locale.toJS;
    recognition['interimResults'] = true.toJS;
    recognition['continuous'] = continuous.toJS;

    recognition['onstart'] = ((JSAny? event) {
      _channel.invokeMethod('onListeningStarted', null);
      if (autoStopTimeout != null) {
        _autoStopTimer?.cancel();
        _autoStopTimer = Timer(Duration(milliseconds: autoStopTimeout), () {
          _stopListening();
        });
      }
    }).toJS;

    recognition['onresult'] = ((JSObject event) {
      final results = event['results']! as JSObject;
      final length = (results['length']! as JSNumber).toDartInt;
      if (length > 0) {
        final last = results.getProperty<JSObject>((length - 1).toJS);
        final firstAlt = last.getProperty<JSObject>(0.toJS);
        final text = (firstAlt['transcript']! as JSString).toDart;
        final isFinal = (last['isFinal']! as JSBoolean).toDart;
        _channel.invokeMethod('onResult', {'text': text, 'isFinal': isFinal});
      }
    }).toJS;

    recognition['onsoundstart'] = ((JSAny? event) {
      _channel.invokeMethod('onSoundLevel', 1.0);
    }).toJS;

    recognition['onsoundend'] = ((JSAny? event) {
      _channel.invokeMethod('onSoundLevel', 0.0);
    }).toJS;

    recognition['onerror'] = ((JSObject event) {
      final error = (event['error']! as JSString).toDart;
      _channel.invokeMethod('onError', error);
    }).toJS;

    recognition['onend'] = ((JSAny? event) {
      _autoStopTimer?.cancel();
      _channel.invokeMethod('onListeningStopped', null);
    }).toJS;

    recognition.callMethod('start'.toJS);
  }

  void _stopListening() {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    if (_recognition != null) {
      _recognition!.callMethod('stop'.toJS);
      _recognition = null;
    }
  }

  void _cancelListening() {
    _autoStopTimer?.cancel();
    _autoStopTimer = null;
    if (_recognition != null) {
      _recognition!.callMethod('abort'.toJS);
      _recognition = null;
    }
  }
}
