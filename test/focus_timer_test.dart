import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/focus_timer.dart';

void main() {
  final anchor = DateTime.utc(2026, 12, 11, 12);
  test('default timer is 25 minutes', () {
    expect(const FocusTimer().remainingAt(anchor), 1500);
  });
  test('running timer uses the shared anchor and expires at zero', () {
    final timer = FocusTimer(
      status: FocusTimerStatus.running,
      durationSeconds: 60,
      remainingSeconds: 60,
      updatedAt: anchor,
    );
    expect(timer.endsAt, anchor.add(const Duration(minutes: 1)));
    expect(
      timer.remainingAt(anchor.add(const Duration(milliseconds: 10500))),
      50,
    );
    expect(timer.remainingAt(anchor.add(const Duration(minutes: 2))), 0);
    expect(timer.remainingAt(anchor.subtract(const Duration(seconds: 5))), 60);
  });
  test('paused timer keeps the same remaining time', () {
    final timer = FocusTimer(
      status: FocusTimerStatus.paused,
      durationSeconds: 60,
      remainingSeconds: 29,
      updatedAt: anchor,
    );
    expect(timer.remainingAt(anchor.add(const Duration(minutes: 5))), 29);
  });
}
