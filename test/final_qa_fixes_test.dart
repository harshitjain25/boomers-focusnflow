import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/models/user_profile.dart';
import 'package:focus_n_flow/screens/home_screen.dart';
import 'package:focus_n_flow/services/earliest_deadline_scheduler.dart';
import 'package:focus_n_flow/services/planner_computation.dart';

void main() {
  test('greeting uses a non-blank trimmed name or Student fallback', () {
    expect(resolveGreetingName('  ', null), 'Student');
    expect(resolveGreetingName('', '  Alex  '), 'Alex');
    expect(resolveGreetingName('  Sam ', 'Alex'), 'Sam');
    expect(resolveGreetingName(null, ' '), 'Student');
  });

  test('isolate worker preserves daily cap including sensitivity', () async {
    final now = DateTime(2026, 12, 7, 9);
    final deadline = DateTime(2026, 12, 9, 12);
    final tasks = [
      for (final id in ['a', 'b'])
        StudyTask(
          id: id,
          title: id,
          dueAt: deadline,
          durationMinutes: 30,
          completed: false,
        ),
    ];
    final request = (
      tasks: tasks,
      availability: const [
        StudyWindow(weekday: 1, startMinute: 540, endMinute: 660),
        StudyWindow(weekday: 2, startMinute: 540, endMinute: 660),
      ],
      now: now,
      maxDailyStudyMinutes: 30,
      breakAfterMinutes: 0,
    );
    final result = await compute(computePlanningSchedules, request);
    for (final schedule in [
      result.baseline,
      result.slack!,
      result.prerequisiteAware,
      result.boundedSearch.schedule,
    ]) {
      expect(schedule.blocks.length, 2);
      expect(busiestDayMinutes(schedule.blocks), 30);
    }
    for (final scenario in result.sensitivityResults) {
      expect(
        busiestDayMinutes(scenario.schedule.blocks),
        lessThanOrEqualTo(30),
      );
    }
    expect(tasks.every((task) => task.durationMinutes == 30), isTrue);
  });

  test('large bounded search retains feasible seeded solution', () {
    final now = DateTime(2026, 12, 7, 9);
    final tasks = [
      for (var i = 0; i < 70; i++)
        StudyTask(
          id: 'task-$i',
          title: 'Task $i',
          dueAt: DateTime(2026, 12, 13, 18),
          durationMinutes: 10,
          completed: false,
        ),
    ];
    final availability = [
      for (var day = 1; day <= 7; day++)
        StudyWindow(weekday: day, startMinute: 540, endMinute: 720),
    ];
    final result = scheduleWithBoundedSearch(
      tasks: tasks,
      availability: availability,
      now: now,
    );
    expect(result.schedule.blocks.length, 70);
    expect(result.hitLimit, isTrue);
    expect(result.schedule.unscheduled, isEmpty);
    final blocks = result.schedule.blocks;
    for (var i = 1; i < blocks.length; i++) {
      expect(blocks[i].start.isBefore(blocks[i - 1].end), isFalse);
    }
  });
  test('single-day 70-task QA scenario returns proven optimal seed', () {
    final now = DateTime(2026, 12, 7, 15);
    final tasks = List.generate(
      70,
      (i) => StudyTask(
        id: 'task_${i.toString().padLeft(2, '0')}',
        title: 'Study task',
        dueAt: DateTime(2026, 12, 7, 18),
        durationMinutes: 1,
        completed: false,
      ),
    );
    const availability = [
      StudyWindow(weekday: 1, startMinute: 900, endMinute: 1080),
    ];
    final samples = <int>[];
    for (var i = 0; i < 8; i++) {
      final result = scheduleWithBoundedSearch(
        tasks: tasks,
        availability: availability,
        now: now,
      );
      expect(result.schedule.blocks.length, 70);
      expect(busiestDayMinutes(result.schedule.blocks), 70);
      expect(result.schedule.unscheduled, isEmpty);
      expect(result.hitLimit, isFalse);
      if (i > 0) samples.add(result.elapsedMicroseconds);
    }
    samples.sort();
    // Host debug evidence; no device latency or timing threshold asserted.
    debugPrint(
      'QA 70-task median (7 measured runs, microseconds): ${samples[3]}',
    );
  });
}
