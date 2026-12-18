import 'dart:async';

/// Tells the app the session can no longer be renewed, so it must show the
/// sign-in screen. Plain Dart on purpose; the session controller listens.
class SessionExpiredNotifier {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() {
    if (!_controller.isClosed) _controller.add(null);
  }

  Future<void> dispose() => _controller.close();
}
