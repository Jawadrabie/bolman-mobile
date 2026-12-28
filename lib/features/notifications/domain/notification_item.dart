import '../../../core/datetime_utils.dart';

class NotificationItem {
  final String id, title, message, type;
  final bool read;
  final DateTime createdAt;
  NotificationItem(
      {required this.id,
      required this.title,
      required this.message,
      required this.type,
      required this.read,
      required this.createdAt});
  factory NotificationItem.fromMap(Map<String, dynamic> m) => NotificationItem(
      id: m['id'],
      title: m['title'],
      message: m['message'],
      type: m['type'],
      read: m['is_read'] ?? false,
      createdAt: parseApiDateTime(m['created_at']));
  NotificationItem copyWith({bool? read}) => NotificationItem(
      id: id, title: title, message: message, type: type, read: read ?? this.read, createdAt: createdAt);
}
