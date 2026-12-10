import 'package:e_commerce/data/repositries/orders/order_repository.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Items that another shopper is paying for by card right now.
/// They are held for up to 30 minutes, then go back on sale if unpaid.
class ReservationController extends GetxController {
  /// Created on first use and kept until logout.
  static ReservationController get instance => Get.isRegistered<ReservationController>()
      ? Get.find()
      : Get.put(ReservationController(), permanent: true);

  final _repository = OrderRepository();

  /// "productId|variantId" -> when the first held item becomes free again.
  final _availableAt = <String, DateTime>{}.obs;
  DateTime? _lastFetch;

  static String _key(String productId, String? variantId) => '$productId|${variantId ?? ''}';

  /// Reload the list (at most every few seconds unless [force]).
  Future<void> refreshReservations({bool force = false}) async {
    if (!force && _lastFetch != null &&
        DateTime.now().difference(_lastFetch!) < const Duration(seconds: 5)) {
      return;
    }
    try {
      final rows = await _repository.getReservations();
      _lastFetch = DateTime.now();
      final map = <String, DateTime>{};
      for (final row in rows) {
        final at = DateTime.tryParse(row['availableAt'] ?? '')?.toLocal();
        if (at == null) continue;
        final productId = row['productId'] as String;
        final variantId = row['variantId'] as String?;
        // Per size, and for the product as a whole
        for (final key in {_key(productId, variantId), _key(productId, null)}) {
          final current = map[key];
          if (current == null || at.isBefore(current)) map[key] = at;
        }
      }
      _availableAt.assignAll(map);
    } catch (_) {
      // Not important enough to bother the customer: keep the old list.
    }
  }

  /// When a held product (or size) may be on sale again; null if it is not held.
  DateTime? availableAt(String productId, [String? variantId]) {
    final at = _availableAt[_key(productId, variantId)];
    return at != null && at.isAfter(DateTime.now()) ? at : null;
  }

  bool isReserved(String productId, [String? variantId]) => availableAt(productId, variantId) != null;

  /// e.g. "about 12 minutes"
  static String minutesUntil(DateTime at) {
    final minutes = (at.difference(DateTime.now()).inSeconds / 60).ceil().clamp(1, 60);
    return 'about $minutes ${minutes == 1 ? 'minute' : 'minutes'}';
  }

  /// The message shown when someone tries to buy a held item.
  static void showReservedDialog({String? itemName, required DateTime? availableAt}) {
    final when = availableAt == null ? 'soon' : 'in ${minutesUntil(availableAt)}';
    showMessage(
      'Reserved by another shopper',
      'Someone is completing their purchase of '
          '${itemName == null ? 'this item' : '"$itemName"'} right now. '
          "If they don't finish, it will be available again $when.",
    );
  }

  /// The server's message when an item in the cart was reserved at checkout,
  /// e.g. 'Just reserved by another shopper: "Nike Air" is being purchased...'.
  /// Returns false if [message] is not that kind of message.
  static bool showIfReservedMessage(String message) {
    const prefix = 'Just reserved by another shopper:';
    if (!message.startsWith(prefix)) return false;
    showMessage('Just reserved by another shopper', message.substring(prefix.length).trim());
    return true;
  }

  static void showMessage(String title, String message) {
    Get.dialog(
      AlertDialog(
        icon: const Icon(Icons.hourglass_top_rounded, color: Colors.orange, size: 36),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('OK', style: TextStyle(color: TColors.primary)),
          ),
        ],
      ),
    );
  }
}
