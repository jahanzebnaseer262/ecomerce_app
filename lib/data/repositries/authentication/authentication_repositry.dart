import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/features/personalization/controllers/notification_controller.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/authentication/screens/login/login.dart';
import 'package:e_commerce/features/authentication/screens/onBoarding/onboarding_screen.dart';
import 'package:e_commerce/features/authentication/screens/signup.widgets/verify_email.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/controllers/user_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/features/shop/controllers/wishlist_controller.dart';
import 'package:cloudflare_turnstile/cloudflare_turnstile.dart';
import 'package:e_commerce/utils/constants/supabase_config.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthenticationRepository extends GetxController {
  static AuthenticationRepository get instance => Get.find();

  ///variables
  final deviceStorage = GetStorage();
  final supaBase = Supabase.instance.client;

  ///called from main.dart on app launch
  @override
  void onReady() {
    FlutterNativeSplash.remove();
    screenRedirect();
  }

  ///Function to show relevant screen
  /// - logged in with a confirmed email  -> Home (NavigationMenu)
  /// - logged in, email not confirmed    -> Verify Email
  /// - not logged in, first app launch   -> Onboarding
  /// - not logged in, launched before    -> Login
  screenRedirect() async {
    final session = supaBase.auth.currentSession;

    if (session != null) {
      final user = session.user;
      if (user.emailConfirmedAt != null) {
        Get.offAll(() => const NavigationMenu());
      } else {
        Get.offAll(() => VerifyEmailScreen(email: user.email));
      }
    } else {
      // Local storage: remember whether onboarding was already shown
      deviceStorage.writeIfNull('isFirstTime', true);

      deviceStorage.read('isFirstTime') != true
          ? Get.offAll(() => const LoginScreen())
          : Get.offAll(() => const OnBoardingScreen());
    }
  }

  static const String emailNotConfirmedMessage =
      'Please verify your email first. Enter the code we sent you.';

  /// Turns any error into a short message that can be shown to the user.
  /// Cloudflare Turnstile: an invisible check that a real person (not a bot)
  /// is signing up or logging in. Supabase verifies the token when CAPTCHA
  /// protection is switched on. Each token can be used only once.
  static Future<String?> captchaToken() async {
    if (SupabaseConfig.turnstileSiteKey.isEmpty) return null;
    final turnstile = CloudflareTurnstile.invisible(siteKey: SupabaseConfig.turnstileSiteKey);
    try {
      final token = await turnstile.getToken().timeout(const Duration(seconds: 30));
      if (token == null || token.isEmpty) throw Exception('no token');
      return token;
    } catch (e) {
      if (kDebugMode) debugPrint('Turnstile error: $e');
      throw Exception('The security check could not be completed. '
          'Please check your connection and try again.');
    } finally {
      await turnstile.dispose();
    }
  }

  static String errorMessage(Object e) {
    if (e is AuthException) {
      switch (e.code) {
        case 'captcha_failed':
          return 'The security check failed. Please try again.';
        case 'invalid_credentials':
          return 'Wrong email or password.';
        case 'email_not_confirmed':
          return emailNotConfirmedMessage;
        case 'user_already_exists':
        case 'email_exists':
          return 'This email is already registered. Please log in instead.';
        case 'otp_expired':
          return 'This code is wrong or has expired. Request a new one.';
        case 'over_email_send_rate_limit':
          return 'Too many emails sent. Please wait a few minutes and try again.';
        case 'over_request_rate_limit':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'weak_password':
          return 'This password is too weak. Choose a stronger one.';
        case 'same_password':
          return 'The new password must be different from the old one.';
        case 'signup_disabled':
          return 'New sign-ups are currently disabled.';
      }
      // The database refused the sign-up details (handle_new_user rules)
      if (e.message.contains('Database error saving new user')) {
        return 'Some details are not valid. Please check your name, username and phone number.';
      }
      if (e is AuthRetryableFetchException) {
        return 'Could not reach the server. Check your internet connection.';
      }
      return e.message;
    }
    if (e is PostgrestException) return e.message;
    final text = e.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  //Email and password sign in
  ///Email Authentication-- Registration
  /// Creates the account and returns its user id. Supabase then emails a
  /// verification code. Throws an [Exception] with a user-facing message.
  Future<String?> signUpUser({
    required String email,
    required String password,
    Map<String, dynamic>? profileData,
  }) async {
    try {
      // profileData (names, username, phone) is stored with the account;
      // a database trigger copies it into the 'users' table (supabase/setup.sql).
      final userCredential = await supaBase.auth.signUp(
        email: email,
        password: password,
        data: profileData,
        captchaToken: await captchaToken(),
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Unable to create the account. Please try again.');
      }

      // When email confirmation is on, Supabase does not reveal that an
      // email is taken: it returns a user with no identities instead.
      if (user.identities != null && user.identities!.isEmpty) {
        throw Exception(
            'This email is already registered. Please log in instead.');
      }

      return user.id;
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  ///Email verification
  /// Checks the code from the "Confirm your signup" email. On success the
  /// user is logged in.
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    try {
      await supaBase.auth.verifyOTP(
        email: email,
        token: code,
        type: OtpType.signup,
      );
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  /// Sends the sign-up verification code again.
  Future<void> resendVerificationEmail(String email) async {
    try {
      await supaBase.auth.resend(
          email: email, type: OtpType.signup, captchaToken: await captchaToken());
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  ///Email Authentication-- Signin
  /// Throws an [Exception] with a user-facing message when login fails.
  Future<void> logInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await supaBase.auth.signInWithPassword(
        email: email,
        password: password,
        captchaToken: await captchaToken(),
      );
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  ///Forgot password
  /// Emails a password reset code.
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await supaBase.auth.resetPasswordForEmail(email, captchaToken: await captchaToken());
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  /// Checks the reset code, sets the new password, then logs out so the
  /// user logs in again with the new password.
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await supaBase.auth.verifyOTP(
        email: email,
        token: code,
        type: OtpType.recovery,
      );
      await supaBase.auth.updateUser(UserAttributes(password: newPassword));
      await supaBase.auth.signOut();
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  ///[Logout]
  Future<void> logOut() async {
    try {
      await supaBase.auth.signOut();
    } catch (e) {
      if (kDebugMode) debugPrint('Error logging out: $e');
    }
    _clearUserData();
    Get.offAll(() => const LoginScreen());
  }

  ///Delete account
  /// Removes the user's profile pictures, then deletes the account on the
  /// server (the delete_my_account database function in supabase/setup.sql).
  Future<void> deleteAccount() async {
    try {
      final userId = supaBase.auth.currentUser?.id;
      if (userId == null) throw Exception('Please log in again.');

      final files = await supaBase.storage.from('uploads').list(path: userId);
      if (files.isNotEmpty) {
        await supaBase.storage
            .from('uploads')
            .remove(files.map((f) => '$userId/${f.name}').toList());
      }

      await supaBase.rpc('delete_my_account');
      await supaBase.auth.signOut();
      _clearUserData();
    } catch (e) {
      throw Exception(errorMessage(e));
    }
  }

  /// Forget the previous user's details kept in memory.
  void _clearUserData() {
    if (Get.isRegistered<UserController>()) {
      Get.delete<UserController>(force: true);
    }
    // Cart, wishlist, addresses and orders belong to the user too
    if (Get.isRegistered<CartController>()) Get.delete<CartController>(force: true);
    if (Get.isRegistered<WishlistController>()) Get.delete<WishlistController>(force: true);
    if (Get.isRegistered<AddressController>()) Get.delete<AddressController>(force: true);
    if (Get.isRegistered<OrderController>()) Get.delete<OrderController>(force: true);
    if (Get.isRegistered<ReservationController>()) Get.delete<ReservationController>(force: true);
    if (Get.isRegistered<CouponController>()) Get.delete<CouponController>(force: true);
    if (Get.isRegistered<NotificationController>()) Get.delete<NotificationController>(force: true);
  }

  /* federated identity and social sign in*/

  ///Google Authentication

  Future<void> googleSignInWithSupabase() async {
    try {
      if (SupabaseConfig.googleWebClientId.isEmpty) {
        throw Exception('Google sign-in is not configured');
      }

      if (kIsWeb) {
        // Web: go to Google's page; Google sends the user back to this site
        // and Supabase finishes the sign-in when the app loads again.
        await supaBase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
        );
        return;
      }

      // Android: Google's own account picker. serverClientId makes Google
      // issue a token for our web client, which Supabase checks.
      final googleSignIn = GoogleSignIn(
        serverClientId: SupabaseConfig.googleWebClientId,
        scopes: const ['email', 'profile'],
      );
      await googleSignIn.signOut(); // always let the user choose an account
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return; // cancelled by the user

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null) throw Exception('Google did not return an ID token');

      await supaBase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: googleAuth.accessToken,
      );

      screenRedirect();
    } catch (e) {
      if (kDebugMode) debugPrint('Google sign-in error: $e');
      TLoaders.errorSnackBar(
          title: 'Google sign-in unavailable',
          message: 'Google sign-in is not set up yet. Please use email.');
    }
  }
}
