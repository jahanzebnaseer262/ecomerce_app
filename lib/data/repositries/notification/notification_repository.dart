import 'package:e_commerce/features/shop/models/notification_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The signed-in user's order updates and email setting.
/// Notifications are created by the database when an order changes;
/// the app can only read them and mark them as read.
class NotificationRepository {
  final _db = Supabase.instance.client;

  String get _userId => _db.auth.currentUser?.id ?? '';

  Future<List<NotificationModel>> getNotifications() async {
    try {
      final rows = await _db
          .from('notifications')
          .select('id, kind, title, body, created_at, readAt')
          .order('created_at', ascending: false)
          .limit(50);
      return rows.map(NotificationModel.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load your notifications. Please try again.');
    }
  }

  Future<void> markRead(int id) async {
    try {
      await _db.from('notifications').update({'readAt': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
    } catch (e) {
      throw Exception('Could not update the notification.');
    }
  }

  Future<void> markAllRead() async {
    try {
      await _db
          .from('notifications')
          .update({'readAt': DateTime.now().toUtc().toIso8601String()})
          .isFilter('readAt', null);
    } catch (e) {
      throw Exception('Could not update the notifications.');
    }
  }

  Future<bool> getEmailSetting() async {
    try {
      final row = await _db.from('users').select('emailNotifications').eq('id', _userId).single();
      return row['emailNotifications'] != false;
    } catch (e) {
      throw Exception('Could not load your email setting.');
    }
  }

  Future<void> setEmailSetting(bool enabled) async {
    try {
      await _db.from('users').update({'emailNotifications': enabled}).eq('id', _userId);
    } catch (e) {
      throw Exception('Could not save your email setting. Please try again.');
    }
  }
}
