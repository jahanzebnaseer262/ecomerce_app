import 'package:e_commerce/utils/formatters/input_formatters.dart';
import 'package:e_commerce/data/repositries/authentication/authentication_repositry.dart';
import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/features/authentication/screens/password_configuration/reset_password.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:e_commerce/utils/validators/validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/size.dart';
import '../../../../utils/constants/text_strings.dart';
 class ForgotPassword extends StatelessWidget {
   const ForgotPassword({super.key});

   @override
   Widget build(BuildContext context) {
     final controller = Get.put(ForgetPasswordController());
     return Scaffold(
       appBar: AppBar(),
       body:  Padding(
         padding:  const EdgeInsets.all(TSizes.defaultSpace),
         child: Column(
           children: [
             //texts
Text(TTexts.forgetPasswordTitle, style: Theme.of(context).textTheme.headlineMedium),
          const    SizedBox(height: TSizes.spaceBtwItems,),
             Text(TTexts.forgetPasswordSubTitle, style: Theme.of(context).textTheme.labelMedium),
           const  SizedBox(height: TSizes.spaceBtwSections*2,),
             //text field
Form(
  key: controller.emailFormKey,
  child: TextFormField(
    controller: controller.email,
    keyboardType: TextInputType.emailAddress,
    inputFormatters: TInputFormatters.email,
    decoration: const InputDecoration(
  labelText: TTexts.email,
      prefixIcon: Icon(Iconsax.direct_right)
    ),
    validator: (value) => TValidator.validateEmail(value),
  ),
),
             const  SizedBox(height: TSizes.spaceBtwSections),
             SizedBox(width: double.infinity,
             child: ElevatedButton(
               onPressed: ()=> controller.sendPasswordResetEmail(),
               child: const Text(TTexts.submit),
             ),
             )
           ],
         ),
       ),
     );
   }
 }

/// Forgot password flow: email the reset code, then check the code and
/// set the new password (used by ForgotPassword and ResetPassword screens).
class ForgetPasswordController extends GetxController {
  static ForgetPasswordController get instance => Get.find();

  final email = TextEditingController();
  final code = TextEditingController();
  final newPassword = TextEditingController();
  final hidePassword = true.obs;
  final isResending = false.obs;
  GlobalKey<FormState> emailFormKey = GlobalKey<FormState>();
  GlobalKey<FormState> resetFormKey = GlobalKey<FormState>();

  ///Send the reset code and open the Reset Password screen
  Future<void> sendPasswordResetEmail() async {
    if (!emailFormKey.currentState!.validate()) return;
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      TFullScreenLoader.openLoadingDialog(
          'Processing your request...', TImages.dockerAnimation);
      await AuthenticationRepository.instance
          .sendPasswordResetEmail(email.text.trim());
      TFullScreenLoader.stopLoading();

      TLoaders.successSnackBar(
          title: 'Email sent',
          message: 'Check your inbox for the password reset code.');
      Get.to(() => ResetPassword(email: email.text.trim()));
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TLoaders.errorSnackBar(
          title: 'oh snap!', message: AuthenticationRepository.errorMessage(e));
    }
  }

  ///Send the reset code again
  Future<void> resendPasswordResetEmail(String email) async {
    if (isResending.value) return;
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      isResending.value = true;
      await AuthenticationRepository.instance.sendPasswordResetEmail(email);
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

  ///Check the code, save the new password, then go to Login
  Future<void> resetPassword(String email) async {
    if (!resetFormKey.currentState!.validate()) return;
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      TFullScreenLoader.openLoadingDialog(
          'Updating your password...', TImages.dockerAnimation);
      await AuthenticationRepository.instance.resetPasswordWithCode(
        email: email,
        code: code.text.trim(),
        newPassword: newPassword.text.trim(),
      );
      TFullScreenLoader.stopLoading();

      code.clear();
      newPassword.clear();
      TLoaders.successSnackBar(
          title: 'Password changed',
          message: 'Please log in with your new password.');
      Get.offAll(() => const LoginScreen());
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TLoaders.errorSnackBar(
          title: 'oh snap!', message: AuthenticationRepository.errorMessage(e));
    }
  }
}
