import 'dart:async';

import '../../../core/config.dart';
import '../../../core/datetime_utils.dart';
import '../domain/notification_item.dart';
import '../domain/notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  @override
  Future<List<NotificationItem>> list() async {
    // Fetch all notifications and sort client-side by distance from now, because
    // PostgREST doesn't accept complex SQL functions in order().
    // This keeps both real notifications and seed data visible, with newest first.
    final d = await sb.from('notifications').select().limit(200);
    final items = (d as List).map((e) => NotificationItem.fromMap(Map<String, dynamic>.from(e))).toList();

    final now = syriaNow();
    items.sort((a, b) {
      final aDiff = a.createdAt.difference(now).inSeconds.abs();
      final bDiff = b.createdAt.difference(now).inSeconds.abs();
      return aDiff.compareTo(bDiff);
    });

    return items.take(100).toList();
  }

  @override
  Future<void> read(String id) => sb.from('notifications').update({'is_read': true}).eq('id', id);
}
