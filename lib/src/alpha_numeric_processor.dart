/// Converts spoken speech text into alphanumeric format.
/// Useful for loan numbers, account numbers, reference IDs etc.
///
/// Example: "el en dash one two three four five" → "LN-12345"
/// Example: "H F zero zero one two three" → "HF00123"
class AlphaNumericProcessor {
  AlphaNumericProcessor._();

  static const Map<String, String> _spokenDigits = {
    'zero': '0', 'oh': '0', 'o': '0',
    'one': '1', 'won': '1',
    'two': '2', 'to': '2', 'too': '2',
    'three': '3', 'tree': '3',
    'four': '4', 'for': '4', 'fore': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8', 'ate': '8',
    'nine': '9', 'niner': '9',
  };

  static const Map<String, String> _spokenLetters = {
    'ay': 'A', 'a': 'A', 'alpha': 'A',
    'bee': 'B', 'be': 'B', 'bravo': 'B',
    'see': 'C', 'sea': 'C', 'charlie': 'C',
    'dee': 'D', 'delta': 'D',
    'ee': 'E', 'echo': 'E',
    'ef': 'F', 'eff': 'F', 'foxtrot': 'F',
    'gee': 'G', 'golf': 'G',
    'aitch': 'H', 'ach': 'H', 'hotel': 'H',
    'eye': 'I', 'india': 'I',
    'jay': 'J', 'juliet': 'J',
    'kay': 'K', 'kilo': 'K',
    'el': 'L', 'ell': 'L', 'lima': 'L',
    'em': 'M', 'mike': 'M',
    'en': 'N', 'november': 'N',
    'oo': 'O', 'oscar': 'O',
    'pee': 'P', 'papa': 'P',
    'queue': 'Q', 'cue': 'Q', 'quebec': 'Q',
    'are': 'R', 'ar': 'R', 'romeo': 'R',
    'es': 'S', 'ess': 'S', 'sierra': 'S',
    'tee': 'T', 'tea': 'T', 'tango': 'T',
    'you': 'U', 'uniform': 'U',
    'vee': 'V', 'victor': 'V',
    'double': 'W', 'doubleyou': 'W', 'whiskey': 'W',
    'ex': 'X', 'xray': 'X', 'x-ray': 'X',
    'why': 'Y', 'wye': 'Y', 'yankee': 'Y',
    'zee': 'Z', 'zed': 'Z', 'zulu': 'Z',
  };

  static const Map<String, String> _spokenSymbols = {
    'dash': '-', 'hyphen': '-', 'minus': '-',
    'slash': '/', 'forward slash': '/',
    'dot': '.', 'point': '.', 'period': '.',
    'hash': '#', 'number': '#',
    'at': '@', 'at the rate': '@',
    'underscore': '_', 'under score': '_',
    'space': ' ',
    'star': '*', 'asterisk': '*',
  };

  /// Convert spoken text to alphanumeric string.
  ///
  /// [spokenText] - Raw speech recognition output
  /// [forceUpperCase] - Convert all letters to uppercase (default: true)
  ///
  /// Examples:
  /// ```dart
  /// AlphaNumericProcessor.process("el en dash one two three four five")
  /// // Returns: "LN-12345"
  ///
  /// AlphaNumericProcessor.process("H F zero zero one two three")
  /// // Returns: "HF00123"
  ///
  /// AlphaNumericProcessor.process("loan number 12345")
  /// // Returns: "LN12345" (with prefixMap)
  /// ```
  static String process(String spokenText, {bool forceUpperCase = true}) {
    final words = spokenText.toLowerCase().trim().split(RegExp(r'\s+'));
    final buffer = StringBuffer();

    for (final word in words) {
      if (_spokenDigits.containsKey(word)) {
        buffer.write(_spokenDigits[word]);
      } else if (_spokenLetters.containsKey(word)) {
        buffer.write(_spokenLetters[word]);
      } else if (_spokenSymbols.containsKey(word)) {
        buffer.write(_spokenSymbols[word]);
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        // Already a number
        buffer.write(word);
      } else if (RegExp(r'^[a-z]$').hasMatch(word)) {
        // Single letter
        buffer.write(forceUpperCase ? word.toUpperCase() : word);
      } else if (RegExp(r'^[a-z0-9\-_/.#@*]+$').hasMatch(word)) {
        // Already alphanumeric code
        buffer.write(forceUpperCase ? word.toUpperCase() : word);
      }
      // Skip unrecognized natural language words
    }

    return buffer.toString();
  }

  /// Process with a custom prefix map for domain-specific terms.
  ///
  /// Example:
  /// ```dart
  /// AlphaNumericProcessor.processWithPrefixes(
  ///   "loan number one two three four five",
  ///   prefixes: {'loan number': 'LN', 'home loan': 'HL', 'account': 'AC'},
  /// )
  /// // Returns: "LN12345"
  /// ```
  static String processWithPrefixes(
    String spokenText, {
    required Map<String, String> prefixes,
    bool forceUpperCase = true,
  }) {
    var text = spokenText.toLowerCase().trim();

    // Replace known prefixes
    for (final entry in prefixes.entries) {
      if (text.startsWith(entry.key.toLowerCase())) {
        text = '${entry.value} ${text.substring(entry.key.length)}';
        break;
      }
    }

    return process(text, forceUpperCase: forceUpperCase);
  }

  /// Process text keeping numbers as individual digits.
  /// "double one two three" → "W123" not "W1 2 3"
  ///
  /// Useful when speech engine outputs "12345" as a single number.
  static String processKeepNumbers(String spokenText, {bool forceUpperCase = true}) {
    final words = spokenText.toLowerCase().trim().split(RegExp(r'\s+'));
    final buffer = StringBuffer();

    for (final word in words) {
      if (_spokenDigits.containsKey(word)) {
        buffer.write(_spokenDigits[word]);
      } else if (_spokenLetters.containsKey(word)) {
        buffer.write(_spokenLetters[word]);
      } else if (_spokenSymbols.containsKey(word)) {
        buffer.write(_spokenSymbols[word]);
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        buffer.write(word);
      } else if (RegExp(r'^[a-z]$').hasMatch(word)) {
        buffer.write(forceUpperCase ? word.toUpperCase() : word);
      } else if (RegExp(r'^[a-z0-9\-_/.#@*]+$').hasMatch(word)) {
        buffer.write(forceUpperCase ? word.toUpperCase() : word);
      }
    }

    return buffer.toString();
  }
}
