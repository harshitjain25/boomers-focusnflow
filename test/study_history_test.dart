import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/services/study_history.dart';

void main() {
  StudyTask task(String id, {int? actual, int difficulty = 2}) => StudyTask(
    id: id,
    title: id,
    dueAt: DateTime(2026, 12, 14),
    durationMinutes: 30,
    completed: actual != null,
    actualMinutes: actual,
    estimatedAtCompletion: actual == null ? null : 30,
    difficulty: difficulty,
  );

  test('three comparable history samples adjust working estimates without mutation', () {
    final tasks = [
      task('new'),
      task('a', actual: 30),
      task('b', actual: 45),
      task('c', actual: 60),
    ];
    final adjusted = adjustFromHistory(tasks);
    expect(adjusted.first.durationMinutes, 45);
    expect(tasks.first.durationMinutes, 30);
    expect(adjusted[1], same(tasks[1]));
  });
  test('limited comparable history leaves estimates unchanged', () {
    final tasks = [
      task('new'),
      task('a', actual: 60),
      task('b', actual: 60),
      task('c', actual: 60, difficulty: 3),
    ];
    expect(historySampleCount(tasks.first, tasks), 2);
    expect(adjustFromHistory(tasks).first.durationMinutes, 30);
  });
}
