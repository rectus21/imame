import 'dart:async';

/// Runs asynchronous tasks strictly in the order they were added.
///
/// A failed task is still reported to its caller, but does not poison the
/// queue or prevent later tasks from running.
class SerialTaskQueue {
  Future<void> _tail = Future<void>.value();

  Future<void> add(Future<void> Function() task) {
    final operation = _tail.then((_) => task());
    _tail = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return operation;
  }

  Future<void> drain() => _tail;
}
