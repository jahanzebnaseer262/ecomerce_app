import 'package:e_commerce/utils/validators/validation.dart';
import 'package:e_commerce/features/authentication/screens/signup.widgets/verify_email.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../../../../data/repositries/authentication/authentication_repositry.dart';

class SignUpController extends GetxController {
  static SignUpController get instance => Get.find();

  ///variables
  final hidePassword = true.obs; //observable for hiding/showing password
  final privacyPolicy = true.obs;
  final email = TextEditingController();
  final userName = TextEditingController();
  final lastName = TextEditingController();
  final firstName = TextEditingController();
  final password = TextEditingController();
  final phoneNumber = TextEditingController();
  GlobalKey<FormState> signupFormKey = GlobalKey<FormState>();

  ///SignUp
  Future<void> signUp() async {
    //form validation
    if (!signupFormKey.currentState!.validate()) return;

    //privacyPolicy check
    if (!privacyPolicy.value) {
      TLoaders.warningSnackBar(
          title: 'Accept privacy policy',
          message:
              'In order to create account you have to accept privacy policy');
      return;
    }

    //check Network connectivity
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      //start loading
      TFullScreenLoader.openLoadingDialog(
          'we are processing your information...',
          'assets/images/animations/141594-animation-of-docer.json');

      // Register the user in Supabase Auth. The profile details travel with
      // the sign-up request and a database trigger creates the 'users' row,
      // so it works even before the email is confirmed (supabase/setup.sql).
      final String? userId = await AuthenticationRepository.instance.signUpUser(
        email: email.text.trim().toLowerCase(),
        password: password.text,
        profileData: {
          'firstName': firstName.text.trim().replaceAll(RegExp(r'\s+'), ' '),
          'lastName': lastName.text.trim().replaceAll(RegExp(r'\s+'), ' '),
          'username': userName.text.trim().toLowerCase(),
          'phoneNumber': TValidator.normalizeAccountPhone(phoneNumber.text),
        },
      );

      if (userId == null) {
        TFullScreenLoader.stopLoading();
        TLoaders.errorSnackBar(title: 'Sign Up Failed', message: 'Unable to create user.');
        return;
      }



      //RemoveLoader
      TFullScreenLoader.stopLoading();

      //show success message
      TLoaders.successSnackBar(
          title: 'Congratulations',
      message: 'Your account has been created. Enter the code we emailed you.',
      );

      password.clear();
      Get.to(()=> VerifyEmailScreen(email: email.text.trim(),));

    } catch (e) {
      //Remove loader
      TFullScreenLoader.stopLoading();
      //show the reason to the user
      TLoaders.errorSnackBar(
          title: 'Sign Up Failed',
          message: AuthenticationRepository.errorMessage(e));
    }
  }
}


