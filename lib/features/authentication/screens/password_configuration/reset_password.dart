import 'package:e_commerce/utils/formatters/input_formatters.dart';
import 'package:e_commerce/features/authentication/screens/password_configuration/forgot_password.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:e_commerce/utils/validators/validation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/image_strings.dart';
import '../../../../utils/constants/size.dart';
import '../../../../utils/constants/text_strings.dart';
class ResetPassword extends StatelessWidget {
  const ResetPassword({super.key, required this.email});

  /// The email the reset code was sent to.
  final String email;

  @override
  Widget build(BuildContext context) {
    final controller = ForgetPasswordController.instance;
    return Scaffold(

      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
         IconButton(onPressed: ()=>Get.back(),
             icon: const Icon(CupertinoIcons.clear))
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            children: [
              Image(
                  image: const AssetImage(TImages.deliveredEmailIllustration),
              width: THelperFunctions.screenWidth() *0.6,
              ),
        const  SizedBox(height: TSizes.spaceBtwSections,),
              Text(TTexts.changeYourPasswordTitle,
              style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,

              ),
              const  SizedBox(height: TSizes.spaceBtwItems,),
              Text(email,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
              const  SizedBox(height: TSizes.spaceBtwItems,),
              Text(TTexts.changeYourPasswordSubTitle,
                style: Theme.of(context).textTheme.labelMedium,
                textAlign: TextAlign.center,

              ),
              const  SizedBox(height: TSizes.spaceBtwSections,),
              //Code from the email and the new password
              Form(
                key: controller.resetFormKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: controller.code,
                      keyboardType: TextInputType.number,
                      inputFormatters: TInputFormatters.code,
                      maxLength: 10,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Iconsax.password_check),
                        labelText: TTexts.verificationCode,
                        counterText: '',
                      ),
                      validator: (value) => TValidator.validateCode(value),
                    ),
                    const SizedBox(height: TSizes.spaceBtwInputFields),
                    Obx(
                      () => TextFormField(
                        controller: controller.newPassword,
                        inputFormatters: TInputFormatters.password,
                        obscureText: controller.hidePassword.value,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Iconsax.password_check),
                          labelText: TTexts.newPassword,
                          suffixIcon: IconButton(
                              onPressed: () => controller.hidePassword.value =
                                  !controller.hidePassword.value,
                              icon: Icon(controller.hidePassword.value
                                  ? Iconsax.eye_slash
                                  : Iconsax.eye)),
                        ),
                        validator: (value) => TValidator.validatePassword(value),
                      ),
                    ),
                  ],
                ),
              ),
              const  SizedBox(height: TSizes.spaceBtwSections,),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => controller.resetPassword(email),
                  child: const Text(TTexts.done),
                ),
              ),
              const  SizedBox(height: TSizes.spaceBtwItems,),
              SizedBox(
                width: double.infinity,
                child: Obx(
                  () => TextButton(
                    onPressed: controller.isResending.value
                        ? null
                        : () => controller.resendPasswordResetEmail(email),
                    child: const Text(TTexts.resendCode),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
