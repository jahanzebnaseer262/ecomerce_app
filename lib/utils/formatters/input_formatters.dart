import 'package:flutter/services.dart';

/// What may be typed into each account field. Characters that do not
/// belong to a field cannot be entered at all; the validators in
/// TValidator and the database (setup.sql) check the result again.
class TInputFormatters {
  TInputFormatters._();

  /// Email: letters, digits and . _ % + - @ only, lower case, max 254.
  static final List<TextInputFormatter> email = [
    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._%+\-@]')),
    LengthLimitingTextInputFormatter(254),
    _LowerCaseFormatter(),
  ];

  /// Password: visible ASCII characters only (no spaces or emoji), max 64.
  static final List<TextInputFormatter> password = [
    FilteringTextInputFormatter.allow(RegExp(r'[\x21-\x7E]')),
    LengthLimitingTextInputFormatter(64),
  ];

  /// First or last name: letters of any language, space, ' . -, max 30.
  static final List<TextInputFormatter> namePart = [
    FilteringTextInputFormatter.allow(RegExp(r"[\p{L} '.\-]", unicode: true)),
    LengthLimitingTextInputFormatter(30),
  ];

  /// Username: lower case letters, digits, . and _, max 30.
  static final List<TextInputFormatter> username = [
    _LowerCaseFormatter(),
    FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9._]')),
    LengthLimitingTextInputFormatter(30),
  ];

  /// Phone: digits, + and spaces/dashes/brackets for readability, max 20.
  static final List<TextInputFormatter> phone = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
    LengthLimitingTextInputFormatter(20),
  ];

  /// Email codes: digits only, max 10.
  static final List<TextInputFormatter> code = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(10),
  ];

  /// Coupon codes: letters and digits, upper case, max 20.
  static final List<TextInputFormatter> coupon = [
    _UpperCaseFormatter(),
    FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
    LengthLimitingTextInputFormatter(20),
  ];
}

class _LowerCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toLowerCase());
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
