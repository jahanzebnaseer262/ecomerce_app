import 'dart:async';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkManager extends GetxController {
  static NetworkManager get instance => Get.find();

  final Connectivity _connectivity = Connectivity();
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  final Rx<ConnectivityResult> _connectionStatus = ConnectivityResult.none.obs;

  /// Initialize network monitoring
  @override
  void onInit() {
    super.onInit();
    _connectivitySubscription =
        _connectivity.onConnectivityChanged.listen(_updateConnectionStatus);
  }

  /// Update connectivity status (handling List<ConnectivityResult>)
  Future<void> _updateConnectionStatus(List<ConnectivityResult> results) async {
    if (results.isNotEmpty) {
      _connectionStatus.value = results.first;
    }

    if (_connectionStatus.value == ConnectivityResult.none) {
      TLoaders.warningSnackBar(title: 'No Internet Connection');
    }
  }

  /// Check if the device is connected to the internet.
  /// Shows a "No Internet Connection" message when it is not.
  Future<bool> isConnected() async {
    try {
      final results = await _connectivity.checkConnectivity();

      // checkConnectivity() returns a list (e.g. [wifi] or [none])
      if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
        TLoaders.warningSnackBar(
            title: 'No Internet Connection',
            message: 'Please check your connection and try again.');
        return false;
      }
      return true;
    } catch (e) {
      // If the check itself fails, let the request try; it will report
      // its own error if there really is no connection.
      return true;
    }
  }


  /// Cleanup: Stop listening to connectivity changes
  @override
  void onClose() {
    _connectivitySubscription.cancel();
    super.onClose();
  }
}
