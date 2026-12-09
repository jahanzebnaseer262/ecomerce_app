import 'package:e_commerce/common/widgets/widgets_login_signup/Success/success_screen.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/constants/text_strings.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../data/repositries/authentication/authentication_repositry.dart';

class VerifyEmailController extends GetxController {
  static VerifyEmailController get instance => Get.find();

  /// The 6-digit code from the "Confirm your signup" email.
  final code = TextEditingController();
  GlobalKey<FormState> codeFormKey = GlobalKey<FormState>();
  final isResending = false.obs;

  ///Check the code and log the user in
  Future<void> checkEmailVerificationStatus(String? email) async {
    if (email == null || email.isEmpty) {
      TLoaders.warningSnackBar(
          title: 'Email missing',
          message: 'Please close this screen and log in again.');
      return;
    }
    if (!codeFormKey.currentState!.validate()) return;

    if (!await NetworkManager.instance.isConnected()) return;

    try {
      TFullScreenLoader.openLoadingDialog(
          'Verifying your code...', TImages.dockerAnimation);

      await AuthenticationRepository.instance
          .verifyEmailCode(email: email, code: code.text.trim());

      TFullScreenLoader.stopLoading();

      Get.off(() => SuccessScreen(
            title: TTexts.yourAccountCreatedTitle,
            image: TImages.staticSuccessIllustration,
            subTitle: TTexts.yourAccountCreatedSubTitle,
            onPressed: () => AuthenticationRepository.instance.screenRedirect(),
          ));
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TLoaders.errorSnackBar(
          title: 'Verification failed',
          message: AuthenticationRepository.errorMessage(e));
    }
  }

  ///Send the verification code again
  Future<void> sendEmailVerification(String? email) async {
    if (email == null || email.isEmpty || isResending.value) return;
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      isResending.value = true;
      await AuthenticationRepository.instance.resendVerificationEmail(email);
      TLoaders.successSnackBar(
          title: 'Code sent', message: 'Please check your inbox for a new code.');
    } catch (e) {
      TLoaders.errorSnackBar(
          title: 'Could not resend',
          message: AuthenticationRepository.errorMessage(e));
    } finally {
      isResending.value = false;
    }
  }
}
