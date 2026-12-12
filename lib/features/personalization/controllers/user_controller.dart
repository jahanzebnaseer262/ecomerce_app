import 'dart:async';

import 'package:e_commerce/data/repositries/authentication/authentication_repositry.dart';
import 'package:e_commerce/data/repositries/user/user_repository.dart';
import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/features/personalization/screens/profile/re_authenticate.dart';
import 'package:e_commerce/user_model.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../utils/constants/size.dart';
class UserController extends GetxController{
  static UserController get instance=> Get.find();
  Rx<UserModel> user= UserModel.empty().obs;
  final userRepository= Get.put(UserRepository());

final verifyEmail= TextEditingController();
  final password= TextEditingController();
  final hidePassword= true.obs;
  GlobalKey<FormState> reAuthFormKey= GlobalKey<FormState>();

  final supaBase = Supabase.instance.client;



  @override
  void onInit() {
    super.onInit();

    fetchUserRecord();
  }


  // Future<void> saveUserRecord() async {
  //   try {
  //     final supabase = Supabase.instance.client;
  //     final user = supabase.auth.currentUser;
  //
  //     if (user == null) {
  //       TLoaders.warningSnackBar(
  //         title: 'User not found',
  //         message: 'Please log in before saving your information.',
  //       );
  //       return;
  //     }
  //
  //    // final nameParts= UserModel.nameParts(user.)
  //
  //     // Define user data
  //     final userData = UserModel(
  //         id: user.id,
  //         username: user.,
  //         email: email,
  //         phoneNumber: phoneNumber,
  //         firstName: firstName,
  //         lastName: lastName,
  //         profilePicture: profilePicture){
  //
  //     };
  //
  //     // Insert or update the user record
  //     final response = await supabase
  //         .from('users')
  //         .upsert([userData], onConflict: ['id']);
  //
  //     // Check if the request was successful
  //     if (response == null) {
  //       TLoaders.warningSnackBar(
  //         title: 'Data not saved',
  //         message: 'Something went wrong while saving your information. Try again.',
  //       );
  //     } else {
  //       TLoaders.successSnackBar(
  //         title: 'Success',
  //         message: 'Your information has been saved successfully!',
  //       );
  //     }
  //   } catch (e) {
  //     TLoaders.warningSnackBar(
  //       title: 'Error',
  //       message: 'Something went wrong while saving your information. Please try again.',
  //     );
  //   }
  // }

Future<void> fetchUserRecord() async{
  try{
    final id= supaBase.auth.currentUser?.id;
final user= userRepository.fetchUserDetails(id!);
this.user(await user);
  }catch(e){
    user(UserModel.empty());
  }
}

//delete account warning pop up
Future deleteAccountWarningPopUp(){
    return Get.defaultDialog(
      contentPadding: EdgeInsets.all(TSizes.md),
      title: 'Delete Account',
      middleText: 'Are you sure you want to delete your account',
      confirm: ElevatedButton(
          onPressed: ()async =>deleteUserAccount(),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, side:const BorderSide(color: Colors.red)),

          child: Padding(
            padding: const EdgeInsets.all(TSizes.lg),
            child: Text('Delete'),
          )),
      cancel: OutlinedButton(
          onPressed: ()=>Navigator.of(Get.overlayContext!).pop(),
          child: Text('Cancel'))
    );
}


void deleteUserAccount() async {
  // Close the warning pop up
  Navigator.of(Get.overlayContext!).pop();

  final provider = supaBase.auth.currentUser?.appMetadata['provider'];

  ///First reAuthenticate user
  if (provider == 'email') {
    // Email & password users confirm their password first
    verifyEmail.text = supaBase.auth.currentUser?.email ?? '';
    password.clear();
    Get.to(() => const ReAuthenticateLoginForm());
  } else {
    // Google users: they confirmed in the pop up
    await _deleteAccountNow();
  }
}

///Check the password on the Re-Authenticate screen, then delete the account
Future<void> reAuthenticateEmailAndPasswordUser() async {
  if (!reAuthFormKey.currentState!.validate()) return;
  if (!await NetworkManager.instance.isConnected()) return;

  final currentEmail = supaBase.auth.currentUser?.email ?? '';
  if (verifyEmail.text.trim().toLowerCase() != currentEmail.toLowerCase()) {
    TLoaders.warningSnackBar(
        title: 'Wrong email', message: 'Enter the email of this account.');
    return;
  }

  try {
    TFullScreenLoader.openLoadingDialog('Processing...', TImages.dockerAnimation);
    await supaBase.auth.signInWithPassword(
        email: currentEmail,
        password: password.text.trim(),
        captchaToken: await AuthenticationRepository.captchaToken());
    TFullScreenLoader.stopLoading();
  } catch (e) {
    TFullScreenLoader.stopLoading();
    TLoaders.errorSnackBar(
        title: 'oh snap!', message: AuthenticationRepository.errorMessage(e));
    return;
  }

  await _deleteAccountNow();
}

Future<void> _deleteAccountNow() async {
  try {
    TFullScreenLoader.openLoadingDialog(
        'Deleting your account...', TImages.dockerAnimation);
    await AuthenticationRepository.instance.deleteAccount();
    TFullScreenLoader.stopLoading();
    TLoaders.successSnackBar(
        title: 'Account deleted', message: 'Your account has been removed.');
    Get.offAll(() => const LoginScreen());
  } catch (e) {
    TFullScreenLoader.stopLoading();
    TLoaders.errorSnackBar(
        title: 'oh snap!', message: AuthenticationRepository.errorMessage(e));
  }
}

  var imageUrl = RxString('');

  Future<void> pickAndUploadImage() async {
    try {
      // Pick Image
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true, // Ensure binary data is available
      );

      if (result == null) return; // User canceled

      final userId = supaBase.auth.currentUser?.id;
      if (userId == null) {
        Get.snackbar("Error", "Please log in again to change your picture");
        return;
      }

      // Get file name & bytes. Each user may only write inside their own
      // folder (<user id>/...), enforced by the storage rules in supabase/setup.sql.
      final fileBytes = result.files.single.bytes;
      final ext = (result.files.single.extension ?? 'jpeg').toLowerCase();
      final contentType = switch (ext) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';

      if (fileBytes == null) {
        Get.snackbar("Error", "Failed to read image data");
        return;
      }

      // ✅ Upload the file to Supabase Storage
      await supaBase.storage.from('uploads').uploadBinary(
        fileName,
        fileBytes,
        fileOptions: FileOptions(cacheControl: '3600', contentType: contentType),
      );

      // ✅ Get Public URL AFTER uploading
      String publicUrl = supaBase.storage.from('uploads').getPublicUrl(fileName);

      // ✅ Save the URL to Supabase Table
      Map<String, dynamic> json = {'profilePicture': publicUrl};

      await userRepository.updateSingleField(userId, json);

      // ✅ Update local state
      user.value.profilePicture = publicUrl;

      Get.snackbar("Success", "Image uploaded successfully!");
    } catch (e) {
      Get.snackbar("Error", "Upload failed: $e");
      print("supabase excepetion: $e");
    }
  }





}