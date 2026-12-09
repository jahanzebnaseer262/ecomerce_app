import 'package:e_commerce/data/repositries/authentication/authentication_repositry.dart';
import 'package:e_commerce/features/authentication/screens/signup.widgets/verify_email.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class LoginController extends GetxController{
  static LoginController get instance=> Get.find();

  GlobalKey<FormState> loginFormKey= GlobalKey<FormState>();
  final rememberMe= true.obs;
  final hidePassword= true.obs;
  final email= TextEditingController();
  final password= TextEditingController();
  final localStorage= GetStorage();

  @override
  void onInit() {
    super.onInit();
    // Passwords are never stored on the device. Remove one saved by an
    // older version of the app.
    localStorage.remove('Remember-me-Password');
    // Pre-fill the email when "Remember me" was used last time.
    email.text = localStorage.read('Remember-me-Email') ?? '';
  }

  Future<void> emailAndPasswordSignIn() async{
    //Form Validation
    if(!loginFormKey.currentState!.validate()) return;

    //Check internet connection
    if(!await NetworkManager.instance.isConnected()) return;

    //Remember only the email (never the password)
    if(rememberMe.value){
      localStorage.write('Remember-me-Email', email.text.trim());
    } else {
      localStorage.remove('Remember-me-Email');
    }

    try{
      //start loading
      TFullScreenLoader.openLoadingDialog('logging you in..','assets/images/animations/141594-animation-of-docer.json' );

      await AuthenticationRepository.instance.logInWithEmailAndPassword(
          email: email.text.trim(),
          password: password.text.trim());

      //stop loading
      TFullScreenLoader.stopLoading();
      password.clear();

      //Redirect
      AuthenticationRepository.instance.screenRedirect();
    } catch(e){
      TFullScreenLoader.stopLoading();
      final message = AuthenticationRepository.errorMessage(e);
      TLoaders.errorSnackBar(title: 'oh snap!', message: message);

      // Email not verified yet: open the Verify Email screen to enter the code
      if (message == AuthenticationRepository.emailNotConfirmedMessage) {
        Get.to(() => VerifyEmailScreen(email: email.text.trim()));
      }
    }
  }

  ///Google Sign in
  Future<void> googleSignIn() async {
    if (!await NetworkManager.instance.isConnected()) return;
    await AuthenticationRepository.instance.googleSignInWithSupabase();
  }
}
