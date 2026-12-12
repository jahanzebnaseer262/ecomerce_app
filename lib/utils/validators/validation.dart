
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../features/shop/models/address_model.dart';

class TValidator{

  static String? validateEmptyText(String? fieldName, String? value){
    if(value==null || value.isEmpty){
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateEmail(String? value){
if(value==null || value.isEmpty){
//check error using text widget
  return 'Email is required';
}

//Regular expression for email vallidation

  final emailRegExp=RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

if(!emailRegExp.hasMatch(value)){
  return 'Invalid email address';

}
return null;
  }

  static String? validatePassword(String? value){
    if(value==null || value.isEmpty){
//check error using text widget
      return 'Password is required';
    }
    // check for minimum password length
    if(value.length<6){
      return 'Password must be at least 6 characters';
    }
    // check for uppercase letters

    if(!value.contains(RegExp(r'[A-Z]'))){
      return 'Password must contain at least one uppercase letter';

    }
    if(!value.contains(RegExp(r'[0-9]'))){
      return 'Password must contain at least one number';

    }

    if (!value.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) {
      return 'Password must contain at least one special character';
    }

    return null;
  }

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

  static String? validatePhoneNumber(String? value){
    if(value==null || value.isEmpty){
//check error using text widget
      return 'Phone is required';
    }

    //assuming a 10 digit us phone number format
    final phoneRegExp= RegExp(r'^\d{10}$');


    if (!phoneRegExp.hasMatch(value)) {
      return 'Invalid phone number';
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