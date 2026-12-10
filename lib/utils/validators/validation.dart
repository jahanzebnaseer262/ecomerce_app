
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
  static String? validateAddressPhone(String? value){
    final phone = (value ?? '').replaceAll(RegExp(r'[\s-]'), '');
    if (phone.isEmpty) return 'Phone number is required';
    if (!RegExp(r'^\+?\d{10,15}$').hasMatch(phone)) {
      return 'Enter 10-15 digits, e.g. 03001234567';
    }
    return null;
  }

  /// Required text with a maximum length (address fields).
  static String? validateRequiredText(String fieldName, String? value, {int max = 100}){
    final text = (value ?? '').trim();
    if (text.isEmpty) return '$fieldName is required';
    if (text.length > max) return '$fieldName is too long';
    return null;
  }

  /// Optional text with a maximum length (address fields).
  static String? validateOptionalText(String fieldName, String? value, {int max = 100}){
    if ((value ?? '').trim().length > max) return '$fieldName is too long';
    return null;
  }
}