import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

import '../../../core/app_failure.dart';
import '../../../core/push_service.dart';
import '../../../core/safe_cubit.dart';
import '../domain/notification_item.dart';
import '../domain/notification_repository.dart';

class NotificationsState extends Equatable {
  final bool loading;
  final List<NotificationItem> items;
  final AppFailure? error;

  const NotificationsState({this.loading = false, this.items = const [], this.error});

  int get unread => items.where((x) => !x.read).length;

  @override
  List<Object?> get props => [loading, items, error];
}

class NotificationsCubit extends SafeCubit<NotificationsState> {
  final NotificationRepository r;
  StreamSubscription<void>? _fcmSub;
  AppLifecycleListener? _lifecycle;
  bool _loading = false;
  bool _reloadQueued = false;

  NotificationsCubit(this.r, PushService push) : super(const NotificationsState()) {
    // Auto-refresh whenever a new notification arrives (FCM or Supabase realtime)
    _fcmSub = push.onNewNotification.listen((_) => load());
    // Pushes that land while the app is backgrounded produce no stream event, so
    // resync the list every time the user comes back to the app.
    _lifecycle = AppLifecycleListener(onResume: load);
  }

  Future<void> load() async {
    if (isClosed) return;
    // Realtime insert + FCM message can fire back to back; collapse the burst
    // into one extra fetch instead of hammering the API.
    if (_loading) {
      _reloadQueued = true;
      return;
    }
    _loading = true;
    // Keep the current list on screen while refreshing so the page never blinks
    // back to the empty state.
    safeEmit(NotificationsState(loading: true, items: state.items));
    try {
      final items = await r.list();
      assert(() {
        // ignore: avoid_print
        print('Bolman notifications: fetched ${items.length} row(s)');
        return true;
      }());
      safeEmit(NotificationsState(items: items));
    } catch (e) {
      // Swallowing this used to leave the page stuck on the empty state with no
      // hint that the query itself had failed.
      assert(() {
        // ignore: avoid_print
        print('Bolman notifications load error: $e');
        return true;
      }());
      safeEmit(NotificationsState(items: state.items, error: AppFailure.from(e)));
    } finally {
      _loading = false;
      if (_reloadQueued && !isClosed) {
        _reloadQueued = false;
        await load();
      }
    }
  }

  Future<void> read(String id) async {
    // Flip the flag locally first so the badge and the tile react immediately,
    // then confirm against the server.
    safeEmit(NotificationsState(
      items: [
        for (final n in state.items)
          if (n.id == id) n.copyWith(read: true) else n
      ],
    ));
    try {
      await r.read(id);
    } catch (_) {}
    await load();
  }

  @override
  Future<void> close() {
    _fcmSub?.cancel();
    _lifecycle?.dispose();
    return super.close();
  }
}
