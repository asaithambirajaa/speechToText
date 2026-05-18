# speech_to_text_package

[![pub package](https://img.shields.io/pub/v/speech_to_text_package.svg)](https://pub.dev/packages/speech_to_text_package)
[![license](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)

A Flutter speech-to-text plugin with native platform support for **iOS**, **Android**, **macOS**, **Linux**, and **Web**. Uses platform-native speech recognition APIs — no third-party dependencies.

## Features

- Real-time speech-to-text with partial results
- Native implementations per platform:
  - **Android** — `SpeechRecognizer` API
  - **iOS/macOS** — `SFSpeechRecognizer` (Speech framework)
  - **Linux** — Method channel stub (integrate with Vosk/PocketSphinx)
  - **Web** — Web Speech API (`SpeechRecognition`)
- Locale/language support
- Callbacks for results, errors, and listening state

## Platform Requirements

| Platform | Min Version |
|----------|-------------|
| Flutter  | 3.0+        |
| Android  | API 21+     |
| iOS      | 12.0+       |
| macOS    | 10.15+      |
| Web      | Chrome 33+  |

## Getting Started

### Android
Add to `AndroidManifest.xml`:
```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
```

### iOS / macOS
Add to `Info.plist`:
```xml
<key>NSSpeechRecognitionUsageDescription</key>
<string>This app needs speech recognition access</string>
<key>NSMicrophoneUsageDescription</key>
<string>This app needs microphone access</string>
```

For macOS, also enable the **Audio Input** entitlement in your `.entitlements` file.

## Usage

```dart
import 'package:speech_to_text_package/speech_to_text_package.dart';

final speech = SpeechToText();

// Initialize
speech.onResult = (text, isFinal) => print('$text (final: $isFinal)');
speech.onError = (error) => print('Error: $error');
await speech.initialize();

// Start listening
await speech.startListening(locale: 'en-US');

// Stop listening
await speech.stopListening();
```

## Example

See the [example](example/) directory for a complete sample app.

## Additional Information

- The Linux implementation provides a method channel stub. Integrate a speech engine like [Vosk](https://alphacephei.com/vosk/) for actual recognition.
- Web support requires a browser with the Web Speech API (Chrome, Edge).
