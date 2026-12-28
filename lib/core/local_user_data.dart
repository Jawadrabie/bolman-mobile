/// Something on this device that belongs to the signed-in user.
abstract interface class LocalUserData {
  /// Called at logout, so the next person on this phone sees nothing.
  Future<void> clear();
}
