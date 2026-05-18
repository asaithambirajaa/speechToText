import 'package:flutter/material.dart';
import 'package:speech_to_text_package/speech_to_text_package.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Housing Finance - Voice Input',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const HousingFinanceScreen(),
    );
  }
}

enum FieldType {
  loanNumber,
  amount,
  phone,
  pan,
  aadhaar,
  ifsc,
  date,
  name,
  address
}

class HousingFinanceScreen extends StatefulWidget {
  const HousingFinanceScreen({super.key});

  @override
  State<HousingFinanceScreen> createState() => _HousingFinanceScreenState();
}

class _HousingFinanceScreenState extends State<HousingFinanceScreen> {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _isCapturing = false; // true when actively capturing input after "start"
  double _soundLevel = 0;
  FieldType? _focusedField;
  String _selectedLocale = IndianLocales.english;

  static const List<FieldType> _fieldOrder = FieldType.values;

  static const Map<String, String> _languages = {
    IndianLocales.english: 'English (India)',
    IndianLocales.hindi: 'Hindi',
    IndianLocales.tamil: 'Tamil',
    IndianLocales.telugu: 'Telugu',
    IndianLocales.kannada: 'Kannada',
    IndianLocales.malayalam: 'Malayalam',
    IndianLocales.bengali: 'Bengali',
    IndianLocales.gujarati: 'Gujarati',
    IndianLocales.marathi: 'Marathi',
    IndianLocales.punjabi: 'Punjabi',
    IndianLocales.odia: 'Odia',
    IndianLocales.urdu: 'Urdu',
    WorldLocales.englishUS: 'English (US)',
    WorldLocales.spanishSpain: 'Spanish',
    WorldLocales.frenchFrance: 'French',
    WorldLocales.german: 'German',
    WorldLocales.japanese: 'Japanese',
    WorldLocales.korean: 'Korean',
    WorldLocales.chineseSimplified: 'Chinese',
    WorldLocales.arabicSaudi: 'Arabic',
  };

  final Map<FieldType, TextEditingController> _controllers = {
    for (final f in FieldType.values) f: TextEditingController(),
  };

  final Map<FieldType, FocusNode> _focusNodes = {
    for (final f in FieldType.values) f: FocusNode(),
  };

  @override
  void initState() {
    super.initState();
    for (final entry in _focusNodes.entries) {
      entry.value.addListener(() {
        if (entry.value.hasFocus) {
          setState(() => _focusedField = entry.key);
          if (!_isListening) _startListening();
        } else if (_focusedField == entry.key && !_anyFieldFocused()) {
          setState(() {
            _focusedField = null;
            _isCapturing = false;
          });
          _speech.cancelListening();
        }
      });
    }
    _initSpeech();
  }

  bool _anyFieldFocused() {
    return _focusNodes.values.any((node) => node.hasFocus);
  }

  Future<void> _initSpeech() async {
    _speech.onResult = (text, isFinal) {
      if (isFinal) _handleVoiceInput(text);
    };
    _speech.onError = (error) {
      setState(() => _isListening = false);
      // Auto-restart only if we should still be listening
      if (_isCapturing || _anyFieldFocused()) {
        _startListening();
      }
    };
    _speech.onSoundLevel = (level) {
      setState(() => _soundLevel = (level.clamp(-50, 0) + 50) / 50);
    };
    _speech.onListeningStarted = () => setState(() => _isListening = true);
    _speech.onListeningStopped = () => setState(() {
          _isListening = false;
          _soundLevel = 0;
        });

    await _speech.requestPermission();
    await _speech.initialize();
  }

  void _handleVoiceInput(String text) {
    final lower = text.trim().toLowerCase();

    // Command: "start" — begin capturing for the focused field (or first field)
    if (lower == 'start') {
      setState(() => _isCapturing = true);
      if (_focusedField == null) {
        _focusNodes[_fieldOrder.first]!.requestFocus();
      }
      return;
    }

    // Command: "stop" — stop capturing and listening
    if (lower == 'stop' || lower == 'end') {
      setState(() {
        _isCapturing = false;
        _isListening = false;
      });
      _speech.cancelListening();
      FocusScope.of(context).unfocus();
      return;
    }

    // Command: "next" — move to next field or unfocus if last
    if (lower == 'next') {
      _moveToNextField();
      return;
    }

    // If not capturing, ignore input
    if (!_isCapturing || _focusedField == null) {
      return;
    }

    // Process actual speech input into the focused field
    final field = _focusedField!;
    final controller = _controllers[field]!;
    setState(() {
      switch (field) {
        case FieldType.loanNumber:
          controller.text = AlphaNumericProcessor.processWithPrefixes(
            text,
            prefixes: {
              'loan number': 'LN',
              'home loan': 'HL',
              'application': 'APP'
            },
          );
        case FieldType.amount:
          final amount = FinanceProcessor.processAmount(text);
          controller.text =
              amount > 0 ? FinanceProcessor.formatIndianCurrency(amount) : text;
        case FieldType.phone:
          controller.text = FinanceProcessor.processPhoneNumber(text);
        case FieldType.pan:
          controller.text = FinanceProcessor.processPAN(text);
        case FieldType.aadhaar:
          controller.text = FinanceProcessor.processAadhaar(text);
        case FieldType.ifsc:
          controller.text = FinanceProcessor.processIFSC(text);
        case FieldType.date:
          controller.text = FinanceProcessor.processDate(text) ?? text;
        case FieldType.name:
        case FieldType.address:
          controller.text = text;
      }
    });
  }

  void _moveToNextField() {
    if (_focusedField == null) return;
    final currentIndex = _fieldOrder.indexOf(_focusedField!);
    if (currentIndex < _fieldOrder.length - 1) {
      // Move to next field
      _focusNodes[_fieldOrder[currentIndex + 1]]!.requestFocus();
    } else {
      // Last field — unfocus and stop capturing
      FocusScope.of(context).unfocus();
      setState(() => _isCapturing = false);
    }
  }

  Future<void> _startListening() async {
    if (_isListening) await _speech.cancelListening();
    await Future.delayed(const Duration(milliseconds: 100));
    await _speech.startListening(locale: _selectedLocale, continuous: true);
  }

  @override
  void dispose() {
    _speech.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    for (final f in _focusNodes.values) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Housing Finance')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Language selector
              DropdownButtonFormField<String>(
                initialValue: _selectedLocale,
                decoration: const InputDecoration(
                  labelText: 'Speech Language',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.language),
                ),
                onChanged: _isListening
                    ? null
                    : (value) => setState(() => _selectedLocale = value!),
                items: _languages.entries
                    .map((e) =>
                        DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
              ),
              const SizedBox(height: 12),

              // Sound level indicator
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color:
                      _isCapturing ? Colors.red.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _isListening ? null : _startListening,
                      child: Icon(
                        _isCapturing ? Icons.graphic_eq : Icons.mic_none,
                        color: _isCapturing ? Colors.red : Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: _soundLevel,
                          backgroundColor: Colors.grey.shade300,
                          color: _isCapturing ? Colors.red : Colors.grey,
                          minHeight: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isCapturing
                          ? 'Capturing...'
                          : _isListening
                              ? 'Say "Start" to begin'
                              : 'Stopped. Tap mic to resume.',
                      style: TextStyle(
                        fontSize: 12,
                        color: _isCapturing ? Colors.red : Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Form fields
              _field('Loan Number', FieldType.loanNumber),
              _field('Loan Amount', FieldType.amount),
              _field('Applicant Name', FieldType.name),
              _field('Phone Number', FieldType.phone),
              _field('PAN Number', FieldType.pan),
              _field('Aadhaar Number', FieldType.aadhaar),
              _field('IFSC Code', FieldType.ifsc),
              _field('EMI Start Date', FieldType.date),
              _field('Property Address', FieldType.address),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, FieldType type) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _controllers[type],
        focusNode: _focusNodes[type],
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: _isListening && _focusedField == type
                  ? Colors.red
                  : Colors.blue,
              width: 2,
            ),
          ),
          suffixIcon: _isCapturing && _focusedField == type
              ? const Icon(Icons.mic, color: Colors.red)
              : null,
        ),
      ),
    );
  }
}
