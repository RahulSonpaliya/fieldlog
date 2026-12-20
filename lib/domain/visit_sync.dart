abstract interface class VisitSync {
  /// Leave unacknowledged visits in the queue when connectivity is lost.
  void pause();
  Future<void> drain({
    required void Function(int id) onSending,
    required Future<void> Function() onDelivered,
  });
}

abstract interface class FailureSwitch {
  bool get armed;
  set armed(bool value);
}
