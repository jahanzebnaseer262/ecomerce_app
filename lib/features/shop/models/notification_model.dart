/// An order update shown in Notifications (from the notifications table).
class NotificationModel {
  final int id;
  final String kind; // order_placed, payment_received, order_shipped, ...
  final String title;
  final String body;
  final DateTime date;
  final DateTime? readAt;

  const NotificationModel({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.date,
    this.readAt,
  });

  bool get isRead => readAt != null;

  NotificationModel markedRead() =>
      NotificationModel(id: id, kind: kind, title: title, body: body, date: date, readAt: DateTime.now());

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: (json['id'] as num).toInt(),
        kind: json['kind'] ?? '',
        title: json['title'] ?? '',
        body: json['body'] ?? '',
        date: DateTime.tryParse(json['created_at'] ?? '')?.toLocal() ?? DateTime.now(),
        readAt: DateTime.tryParse(json['readAt'] ?? '')?.toLocal(),
      );
}
