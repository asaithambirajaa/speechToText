import 'package:flutter_test/flutter_test.dart';
import 'package:speech_to_text_package/speech_to_text_package.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SpeechToText initializes with isInitialized false', () {
    final speech = SpeechToText();
    expect(speech.isInitialized, false);
  });
}
