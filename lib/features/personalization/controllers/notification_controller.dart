import 'package:e_commerce/data/repositries/notification/notification_repository.dart';
import 'package:e_commerce/features/shop/models/notification_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

/// Notifications screen: order updates and the "email me" setting.
class NotificationController extends GetxController {
  static NotificationController get instance => Get.isRegistered<NotificationController>()
      ? Get.find()
      : Get.put(NotificationController());

  final _repository = NotificationRepository();
  final items = <NotificationModel>[].obs;
  final isLoading = false.obs;
  final emailEnabled = true.obs;
  final isSavingSetting = false.obs;

  int get unreadCount => items.where((n) => !n.isRead).length;

  @override
  void onInit() {
    super.onInit();
    refreshAll();
  }

  Future<void> refreshAll() async {
    try {
      isLoading.value = true;
      final results = await Future.wait([_repository.getNotifications(), _repository.getEmailSetting()]);
      items.assignAll(results[0] as List<NotificationModel>);
      emailEnabled.value = results[1] as bool;
    } catch (e) {
      _showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markRead(NotificationModel n) async {
    if (n.isRead) return;
    final index = items.indexWhere((i) => i.id == n.id);
    if (index >= 0) items[index] = n.markedRead();
    try {
      await _repository.markRead(n.id);
    } catch (_) {
      // Not important enough to bother the customer
    }
  }

  Future<void> markAllRead() async {
    if (unreadCount == 0) return;
    final before = items.toList();
    items.assignAll(before.map((n) => n.isRead ? n : n.markedRead()).toList());
    try {
      await _repository.markAllRead();
    } catch (e) {
      items.assignAll(before);
      _showError(e);
    }
  }

  Future<void> setEmailEnabled(bool enabled) async {
    if (isSavingSetting.value) return;
    final before = emailEnabled.value;
    emailEnabled.value = enabled;
    try {
      isSavingSetting.value = true;
      await _repository.setEmailSetting(enabled);
      TLoaders.hideSnackBar();
      TLoaders.customToast(
          message: enabled ? 'You will get order emails' : 'Order emails switched off',
          duration: const Duration(milliseconds: 1500));
    } catch (e) {
      emailEnabled.value = before;
      _showError(e);
    } finally {
      isSavingSetting.value = false;
    }
  }

  void _showError(Object e) => TLoaders.errorSnackBar(
      title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
}
