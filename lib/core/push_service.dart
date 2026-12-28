/// Push notifications as the app sees them, so demo mode never loads Firebase.
abstract class PushService {
  /// Fires whenever the notification list may have changed.
  Stream<void> get onNewNotification;

  /// Set by the app so a notification tap can open the notifications screen.
  void Function()? onNotificationTap;

  Future<void> ensureInitialized();
  Future<void> registerForCurrentUser();
}
