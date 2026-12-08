import 'package:e_commerce/upload_test.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:get_storage/get_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'data/repositries/authentication/authentication_repositry.dart';
import 'preferred_size_widgets/app.dart';
import 'utils/constants/supabase_config.dart';
Future<void> main() async{
  // initialize firebase
  // await Firebase.initializeApp(
  //   options: DefaultFirebaseOptions.currentPlatform,
  // ).then((FirebaseApp value) => Get.put(AuthenticationRepository()));
  //
  ///widget binding
  final WidgetsBinding widgetsBinding= WidgetsFlutterBinding.ensureInitialized();

  ///Await splash until other item load
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  ///initialize local storage
  await GetStorage.init();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  ).then((_) {
    Get.put(AuthenticationRepository());
  });

  print("✅ Supabase Initialized: ${Supabase.instance.client.auth.currentUser?.id}");



  runApp( const App());
}
