import 'notification_item.dart';

abstract interface class NotificationRepository {
  Future<List<NotificationItem>> list();
  Future<void> read(String id);
}
