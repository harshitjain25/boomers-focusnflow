enum FocusTimerStatus { idle, running, paused }

class FocusTimer {
  const FocusTimer({
    this.status = FocusTimerStatus.idle,
    this.durationSeconds = 1500,
    this.remainingSeconds = 1500,
    this.version = 0,
    this.updatedAt,
  });

  final FocusTimerStatus status;
  final int durationSeconds;
  final int remainingSeconds;
  final int version;
  final DateTime? updatedAt;

  DateTime? get endsAt =>
      status == FocusTimerStatus.running && updatedAt != null
      ? updatedAt!.add(Duration(seconds: remainingSeconds))
      : null;

  int remainingAt(DateTime now) {
    final end = endsAt;
    if (end == null) return remainingSeconds;
    final ms = end.difference(now).inMilliseconds;
    return ((ms + 999) ~/ 1000).clamp(0, remainingSeconds).toInt();
  }
}
