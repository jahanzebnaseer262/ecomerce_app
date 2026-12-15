
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../features/shop/models/address_model.dart';

class TValidator{

  static String? validateEmptyText(String? fieldName, String? value){
    if(value==null || value.isEmpty){
      return '$fieldName is required';
    }
    return null;
  }

  // ---------------------------------------------------------------- accounts
  // The same rules are enforced by the database (handle_new_user and
  // users_format_check in supabase/setup.sql).

  static final RegExp _email = RegExp(r'^[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}$');

  static String? validateEmail(String? value) {
    final text = (value ?? '').trim().toLowerCase();
    if (text.isEmpty) return 'Email is required';
    if (text.length > 254 || !_email.hasMatch(text) || text.contains('..')) {
      return 'Invalid email address';
    }
    return null;
  }

  /// New password: 8-64 visible characters with upper and lower case
  /// letters, a number and a special character.
  static String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length < 8) return 'Password must be at least 8 characters';
    if (text.length > 64) return 'Password must be at most 64 characters';
    if (!RegExp(r'^[\x21-\x7E]+$').hasMatch(text)) {
      return 'Use letters, numbers and symbols only (no spaces)';
    }
    if (!text.contains(RegExp(r'[A-Z]'))) return 'Password must contain an uppercase letter';
    if (!text.contains(RegExp(r'[a-z]'))) return 'Password must contain a lowercase letter';
    if (!text.contains(RegExp(r'[0-9]'))) return 'Password must contain a number';
    if (!text.contains(RegExp(r'[^A-Za-z0-9]'))) return 'Password must contain a special character';
    return null;
  }

  /// Password on the login screen (older accounts may have simpler ones).
  static String? validateLoginPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password is required';
    if (text.length > 64 || !RegExp(r'^[\x21-\x7E]+$').hasMatch(text)) {
      return 'Invalid password';
    }
    return null;
  }

  /// First or last name: letters only, 2-30 characters.
  static String? validateNamePart(String fieldName, String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return '$fieldName is required';
    if (text.length < 2) return '$fieldName is too short';
    if (text.length > 30) return '$fieldName is too long';
    if (!RegExp(r"^\p{L}+([ '\-]\p{L}+)*\.?$", unicode: true).hasMatch(text)) {
      return 'Use letters only';
    }
    if (looksLikeGibberish(text, maxConsonants: 5)) return 'Please enter your real ${fieldName.toLowerCase()}';
    return null;
  }

  /// Username: 3-30 lower case letters, digits, . or _, starting with a letter.
  static String? validateUsername(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Username is required';
    if (!RegExp(r'^[a-z][a-z0-9._]{2,29}$').hasMatch(text) || text.contains('..')) {
      return '3-30 characters: a-z, 0-9, . or _, starting with a letter';
    }
    return null;
  }

  /// Sign-up phone: a real mobile number. Pakistani numbers can be written
  /// as 03XX XXXXXXX; other countries need their country code (+44 ...).
  static String? validatePhoneNumber(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Phone number is required';
    try {
      final phone = PhoneNumber.parse(text, callerCountry: IsoCode.PK);
      if (!phone.isValid(type: PhoneNumberType.mobile)) return 'Enter a valid mobile number';
      return null;
    } catch (_) {
      return 'Enter a valid mobile number';
    }
  }

  /// Sign-up phone in international form (+923001234567).
  static String normalizeAccountPhone(String value) {
    try {
      return PhoneNumber.parse(value.trim(), callerCountry: IsoCode.PK).international;
    } catch (_) {
      return value.trim();
    }
  }

  /// Coupon code: 3-20 letters and digits.
  static bool isCouponFormat(String value) => RegExp(r'^[A-Z0-9]{3,20}$').hasMatch(value.trim().toUpperCase());

  /// The verification / reset code sent by email (6 digits by default).
  static String? validateCode(String? value){
    if(value==null || value.trim().isEmpty){
      return 'Code is required';
    }
    if(!RegExp(r'^\d{6,10}$').hasMatch(value.trim())){
      return 'Enter the code from the email (numbers only)';
    }
    return null;
  }







  /// Phone number for a delivery address: 10-15 digits, may start with +
  /// (e.g. 03001234567 or +923001234567). Spaces and dashes are ignored.
  // ---------------------------------------------------------------- addresses
  // Country, state and city are chosen from lists (geo_* tables). These rules
  // are the same as in the server function supabase/functions/addresses,
  // which checks them again before saving.

  /// A name word: letters of any language, with ' or - inside (O'Brien, Al-Amin).
  static final RegExp _nameWord = RegExp(r"^\p{L}+(['\-]\p{L}+)*\.?$", unicode: true);

  /// Keyboard-mash such as "cdnodccdjnjcnsjcdn": the same character 4+ times,
  /// a very long word, or a long run of consonants.
  static bool looksLikeGibberish(String text, {int maxConsonants = 6}) {
    if (RegExp(r'(.)\1{3,}', caseSensitive: false).hasMatch(text)) return true;
    final run = RegExp('[bcdfghjklmnpqrstvwxz]{$maxConsonants,}', caseSensitive: false);
    return text.split(RegExp(r"[\s,./#\-']+")).any((w) => w.length > 25 || run.hasMatch(w));
  }

  /// Full name: first and last name, letters only.
  static String? validatePersonName(String? value) {
    final text = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return 'Name is required';
    if (text.length > 60) return 'Name is too long';
    final words = text.split(' ');
    if (!words.every(_nameWord.hasMatch)) return 'Use letters only (no numbers or symbols)';
    if (words.where((w) => w.replaceAll(RegExp(r"['\-.]"), '').length >= 2).length < 2) {
      return 'Enter first and last name';
    }
    if (looksLikeGibberish(text, maxConsonants: 5)) return 'Please enter your real name';
    return null;
  }

  /// Street address: house/street number plus street, block or area name,
  /// e.g. "House 12, Street 4, G-9/3".
  static String? validateStreet(String? value) {
    final text = (value ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (text.isEmpty) return 'Street address is required';
    if (text.length < 8) return 'Enter the full street address';
    if (text.length > 200) return 'Street address is too long';
    if (!RegExp(r"^[\p{L}\p{N} ,.#/\-'()]+$", unicode: true).hasMatch(text)) {
      return 'Use letters, numbers and , . # / - only';
    }
    if (!RegExp(r'\p{N}', unicode: true).hasMatch(text)) return 'Add your house or street number';
    if (RegExp(r'\p{L}{2,}', unicode: true).allMatches(text).length < 2) {
      return 'Add the street, block or area name';
    }
    if (looksLikeGibberish(text)) return 'Please enter a real street address';
    return null;
  }

  /// Postal code: the country's format, the state's prefix where known and,
  /// in Pakistan, the city's postal range (e.g. Lahore 54xxx).
  static String? validatePostalCode(String? value,
      {required GeoCountry? country, GeoState? state, GeoCity? city}) {
    if (country == null || !country.hasPostalCodes) return null;
    final code = (value ?? '').trim().toUpperCase();
    if (code.isEmpty) return 'Postal code is required';
    if (!RegExp('^(?:${country.postalRegex})\$', caseSensitive: false).hasMatch(code)) {
      return country.postalExample == null
          ? 'Not a valid postal code for ${country.name}'
          : 'Not a valid postal code (e.g. ${country.postalExample})';
    }
    final prefix = state?.postalPrefix;
    if (prefix != null && prefix.isNotEmpty &&
        !RegExp('^(?:$prefix)', caseSensitive: false).hasMatch(code)) {
      return 'This postal code is not in ${state!.name}';
    }
    if (city != null && city.postalPrefixes.isNotEmpty && !city.postalPrefixes.contains(code.substring(0, 2))) {
      return 'This postal code is not in ${city.name}';
    }
    return null;
  }

  /// Mobile number that really exists in the chosen country
  /// (Google's libphonenumber rules), e.g. 0300 1234567 in Pakistan.
  static String? validateAddressPhone(String? value, {String? countryCode}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Mobile number is required';
    final iso = _isoCode(countryCode);
    if (iso == null) return 'Choose the country first';
    try {
      final phone = PhoneNumber.parse(text, callerCountry: iso);
      if (phone.isoCode != iso) return 'This number is not from the chosen country';
      if (!phone.isValid(type: PhoneNumberType.mobile)) return 'Enter a valid mobile number';
      return null;
    } catch (_) {
      return 'Enter a valid mobile number';
    }
  }

  /// The phone number in international form, e.g. +923001234567.
  static String normalizePhone(String value, {String? countryCode}) {
    final iso = _isoCode(countryCode);
    try {
      return PhoneNumber.parse(value.trim(), callerCountry: iso).international;
    } catch (_) {
      return value.trim();
    }
  }

  static bool isPakistanCode(String? code) => (code ?? '').toUpperCase() == 'PK';

  static IsoCode? _isoCode(String? code) {
    if (code == null) return null;
    for (final iso in IsoCode.values) {
      if (iso.name == code.toUpperCase()) return iso;
    }
    return null;
  }
}