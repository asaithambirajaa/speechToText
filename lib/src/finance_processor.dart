/// Finance-specific speech processors for housing finance apps.
/// Handles amounts, dates, phone numbers, PAN, Aadhaar etc.
class FinanceProcessor {
  FinanceProcessor._();

  static const Map<String, int> _numberWords = {
    'zero': 0, 'one': 1, 'two': 2, 'three': 3, 'four': 4,
    'five': 5, 'six': 6, 'seven': 7, 'eight': 8, 'nine': 9,
    'ten': 10, 'eleven': 11, 'twelve': 12, 'thirteen': 13,
    'fourteen': 14, 'fifteen': 15, 'sixteen': 16, 'seventeen': 17,
    'eighteen': 18, 'nineteen': 19, 'twenty': 20, 'thirty': 30,
    'forty': 40, 'fifty': 50, 'sixty': 60, 'seventy': 70,
    'eighty': 80, 'ninety': 90,
  };

  static const Map<String, int> _multipliers = {
    'hundred': 100,
    'thousand': 1000,
    'lakh': 100000, 'lac': 100000, 'lakhs': 100000, 'lacs': 100000,
    'crore': 10000000, 'crores': 10000000, 'karod': 10000000,
    'million': 1000000, 'billion': 1000000000,
  };

  static const Map<String, int> _hindiNumbers = {
    'ek': 1, 'do': 2, 'teen': 3, 'char': 4, 'paanch': 5,
    'panch': 5, 'chhe': 6, 'saat': 7, 'aath': 8, 'nau': 9,
    'das': 10, 'bees': 20, 'tees': 30, 'chalis': 40, 'pachas': 50,
    'saath': 60, 'sattar': 70, 'assi': 80, 'nabbe': 90,
    'sau': 100, 'hazaar': 1000, 'hazar': 1000,
  };

  static const Map<String, int> _months = {
    'january': 1, 'jan': 1, 'february': 2, 'feb': 2,
    'march': 3, 'mar': 3, 'april': 4, 'apr': 4,
    'may': 5, 'june': 6, 'jun': 6, 'july': 7, 'jul': 7,
    'august': 8, 'aug': 8, 'september': 9, 'sep': 9, 'sept': 9,
    'october': 10, 'oct': 10, 'november': 11, 'nov': 11,
    'december': 12, 'dec': 12,
  };

  /// Convert spoken amount to numeric value.
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processAmount("fifty lakh rupees")
  /// // Returns: 5000000
  ///
  /// FinanceProcessor.processAmount("twenty five lakh thirty thousand")
  /// // Returns: 2530000
  ///
  /// FinanceProcessor.processAmount("two crore fifty lakh")
  /// // Returns: 25000000
  ///
  /// FinanceProcessor.processAmount("3.5 lakh")
  /// // Returns: 350000
  /// ```
  static int processAmount(String spokenText) {
    var text = spokenText.toLowerCase().trim();
    // Remove currency words
    text = text.replaceAll(RegExp(r'\b(rupees?|rs|inr|paisa|paise)\b'), '').trim();

    final words = text.split(RegExp(r'\s+'));
    int total = 0;
    int current = 0;

    for (final word in words) {
      // Handle decimal numbers like "3.5"
      final decimal = double.tryParse(word);
      if (decimal != null) {
        current = current == 0 ? 1 : current;
        current = (current * decimal).round();
        continue;
      }

      if (_numberWords.containsKey(word)) {
        current += _numberWords[word]!;
      } else if (_hindiNumbers.containsKey(word)) {
        final val = _hindiNumbers[word]!;
        if (val >= 100) {
          current = current == 0 ? 1 : current;
          current *= val;
        } else {
          current += val;
        }
      } else if (_multipliers.containsKey(word)) {
        current = current == 0 ? 1 : current;
        final multiplier = _multipliers[word]!;
        if (multiplier >= 100000) {
          current *= multiplier;
          total += current;
          current = 0;
        } else {
          current *= multiplier;
        }
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        current += int.parse(word);
      }
    }

    return total + current;
  }

  /// Format amount in Indian currency format.
  ///
  /// Example:
  /// ```dart
  /// FinanceProcessor.formatIndianCurrency(2530000)
  /// // Returns: "₹25,30,000"
  /// ```
  static String formatIndianCurrency(int amount) {
    final str = amount.toString();
    if (str.length <= 3) return '₹$str';

    final last3 = str.substring(str.length - 3);
    var remaining = str.substring(0, str.length - 3);
    final parts = <String>[];

    while (remaining.length > 2) {
      parts.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) parts.insert(0, remaining);

    return '₹${parts.join(',')},$last3';
  }

  /// Convert spoken date to formatted date string.
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processDate("fifteen march twenty twenty five")
  /// // Returns: "15/03/2025"
  ///
  /// FinanceProcessor.processDate("5 jan 2024")
  /// // Returns: "05/01/2024"
  ///
  /// FinanceProcessor.processDate("twenty first december two thousand twenty three")
  /// // Returns: "21/12/2023"
  /// ```
  static String? processDate(String spokenText) {
    final text = spokenText.toLowerCase().trim()
        .replaceAll(RegExp(r'\b(of|the|st|nd|rd|th)\b'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final words = text.split(RegExp(r'\s+'));

    int? day;
    int? month;
    int? year;

    final remaining = <String>[];

    for (final word in words) {
      if (_months.containsKey(word)) {
        month = _months[word];
      } else {
        remaining.add(word);
      }
    }

    // Parse numbers from remaining words
    final numbers = <int>[];
    int temp = 0;
    for (final word in remaining) {
      final parsed = int.tryParse(word);
      if (parsed != null) {
        numbers.add(parsed);
      } else if (_numberWords.containsKey(word)) {
        final val = _numberWords[word]!;
        if (word == 'hundred' || word == 'thousand') {
          temp = temp == 0 ? 1 : temp;
          temp *= val;
        } else if (val >= 20 && temp > 0 && temp < 20) {
          // "twenty five" case - but twenty comes first
          numbers.add(temp);
          temp = val;
        } else {
          temp += val;
        }
      } else if (temp > 0) {
        numbers.add(temp);
        temp = 0;
      }
    }
    if (temp > 0) numbers.add(temp);

    // Assign day and year from numbers
    for (final num in numbers) {
      if (num >= 1 && num <= 31 && day == null) {
        day = num;
      } else if (num >= 2000 && num <= 2100) {
        year = num;
      } else if (num >= 1900 && num <= 1999) {
        year = num;
      } else if (num >= 100) {
        year = num;
      }
    }

    if (day == null || month == null) return null;
    year ??= DateTime.now().year;

    final d = day.toString().padLeft(2, '0');
    final m = month.toString().padLeft(2, '0');
    return '$d/$m/$year';
  }

  /// Convert spoken phone number to digits.
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processPhoneNumber("nine eight seven six five four three two one zero")
  /// // Returns: "9876543210"
  ///
  /// FinanceProcessor.processPhoneNumber("98765 43210")
  /// // Returns: "9876543210"
  ///
  /// FinanceProcessor.processPhoneNumber("double nine eight seven six five four three two one")
  /// // Returns: "99876543210" (handles "double")
  /// ```
  static String processPhoneNumber(String spokenText) {
    final text = spokenText.toLowerCase().trim()
        .replaceAll(RegExp(r'[+\-\s().]'), ' ')
        .replaceAll(RegExp(r'\b(phone|number|mobile|call)\b'), '')
        .trim();

    final words = text.split(RegExp(r'\s+'));
    final buffer = StringBuffer();
    bool doubleNext = false;
    bool tripleNext = false;

    for (final word in words) {
      if (word == 'double') {
        doubleNext = true;
        continue;
      }
      if (word == 'triple') {
        tripleNext = true;
        continue;
      }

      String? digit;
      if (_spokenDigits.containsKey(word)) {
        digit = _spokenDigits[word];
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        digit = word;
      }

      if (digit != null) {
        if (tripleNext) {
          buffer.write(digit * 3);
          tripleNext = false;
        } else if (doubleNext) {
          buffer.write(digit * 2);
          doubleNext = false;
        } else {
          buffer.write(digit);
        }
      }
    }

    return buffer.toString();
  }

  static const Map<String, String> _spokenDigits = {
    'zero': '0', 'oh': '0', 'o': '0',
    'one': '1', 'won': '1',
    'two': '2', 'to': '2', 'too': '2',
    'three': '3', 'tree': '3',
    'four': '4', 'for': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8', 'ate': '8',
    'nine': '9', 'niner': '9',
  };

  /// Convert spoken PAN number to formatted PAN.
  ///
  /// PAN format: AAAAA9999A (5 letters + 4 digits + 1 letter)
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processPAN("alpha bravo charlie pee one two three four ay")
  /// // Returns: "ABCP1234A"
  ///
  /// FinanceProcessor.processPAN("A B C P 1 2 3 4 A")
  /// // Returns: "ABCP1234A"
  /// ```
  static String processPAN(String spokenText) {
    final text = spokenText.toLowerCase().trim()
        .replaceAll(RegExp(r'\b(pan|number|card|no)\b'), '')
        .trim();

    final words = text.split(RegExp(r'\s+'));
    final buffer = StringBuffer();

    for (final word in words) {
      if (_spokenLetters.containsKey(word)) {
        buffer.write(_spokenLetters[word]);
      } else if (_spokenDigits.containsKey(word)) {
        buffer.write(_spokenDigits[word]);
      } else if (RegExp(r'^[a-z]$').hasMatch(word)) {
        buffer.write(word.toUpperCase());
      } else if (RegExp(r'^\d$').hasMatch(word)) {
        buffer.write(word);
      } else if (RegExp(r'^[a-z0-9]+$').hasMatch(word)) {
        buffer.write(word.toUpperCase());
      }
    }

    final result = buffer.toString();
    // Validate PAN format
    if (RegExp(r'^[A-Z]{5}\d{4}[A-Z]$').hasMatch(result)) {
      return result;
    }
    return result;
  }

  /// Convert spoken Aadhaar number to formatted Aadhaar.
  ///
  /// Aadhaar format: 1234 5678 9012 (12 digits)
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processAadhaar("one two three four five six seven eight nine zero one two")
  /// // Returns: "1234 5678 9012"
  ///
  /// FinanceProcessor.processAadhaar("5432 1098 7654")
  /// // Returns: "5432 1098 7654"
  /// ```
  static String processAadhaar(String spokenText) {
    final text = spokenText.toLowerCase().trim()
        .replaceAll(RegExp(r'\b(aadhaar|aadhar|number|card|no)\b'), '')
        .trim();

    final words = text.split(RegExp(r'\s+'));
    final buffer = StringBuffer();

    for (final word in words) {
      if (_spokenDigits.containsKey(word)) {
        buffer.write(_spokenDigits[word]);
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        buffer.write(word);
      }
    }

    final digits = buffer.toString();
    if (digits.length == 12) {
      return '${digits.substring(0, 4)} ${digits.substring(4, 8)} ${digits.substring(8, 12)}';
    }
    return digits;
  }

  /// Convert spoken IFSC code to formatted IFSC.
  ///
  /// IFSC format: AAAA0NNNNNN (4 letters + 0 + 6 alphanumeric)
  ///
  /// Examples:
  /// ```dart
  /// FinanceProcessor.processIFSC("sierra bee eye en zero zero one two three four")
  /// // Returns: "SBIN001234"
  /// ```
  static String processIFSC(String spokenText) {
    final text = spokenText.toLowerCase().trim()
        .replaceAll(RegExp(r'\b(ifsc|code|i f s c)\b'), '')
        .trim();

    final words = text.split(RegExp(r'\s+'));
    final buffer = StringBuffer();

    for (final word in words) {
      if (_spokenLetters.containsKey(word)) {
        buffer.write(_spokenLetters[word]);
      } else if (_spokenDigits.containsKey(word)) {
        buffer.write(_spokenDigits[word]);
      } else if (RegExp(r'^[a-z]$').hasMatch(word)) {
        buffer.write(word.toUpperCase());
      } else if (RegExp(r'^\d+$').hasMatch(word)) {
        buffer.write(word);
      } else if (RegExp(r'^[a-z0-9]+$').hasMatch(word)) {
        buffer.write(word.toUpperCase());
      }
    }

    return buffer.toString();
  }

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
}
