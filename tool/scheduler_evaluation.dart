// ignore_for_file: avoid_print

import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/models/user_profile.dart';
import 'package:focus_n_flow/services/earliest_deadline_scheduler.dart';

final now = DateTime(2026, 12, 7, 15);
StudyTask t(String id, int min, int hour, {List<String> deps = const []}) =>
    StudyTask(
      id: id,
      title: id,
      dueAt: DateTime(2026, 12, 7, hour),
      durationMinutes: min,
      completed: false,
      prerequisiteIds: deps,
    );
StudyWindow w(int start, int end) =>
    StudyWindow(weekday: DateTime.monday, startMinute: start, endMinute: end);
void evaluate(String name, List<StudyTask> tasks, List<StudyWindow> slots) {
  final methods = <String, StudySchedule Function()>{
    'EDF': () =>
        scheduleByEarliestDeadline(tasks: tasks, availability: slots, now: now),
    if (tasks.every((t) => t.durationMinutes > 0))
      'Slack': () => scheduleByEarliestDeadline(
        tasks: tasks,
        availability: slots,
        now: now,
        prioritizeBySlack: true,
      ),
    'Prereq': () => scheduleByEarliestDeadline(
      tasks: tasks,
      availability: slots,
      now: now,
      respectPrerequisites: true,
    ),
    'Bounded': () => scheduleWithBoundedSearch(
      tasks: tasks,
      availability: slots,
      now: now,
    ).schedule,
  };
  for (final entry in methods.entries) {
    final s = entry.value();
    final durations = <int>[];
    for (var i = 0; i < 31; i++) {
      final watch = Stopwatch()..start();
      entry.value();
      watch.stop();
      durations.add(watch.elapsedMicroseconds);
    }
    durations.sort();
    var overlaps = 0, violations = 0, late = 0;
    for (var i = 0; i < s.blocks.length; i++) {
      final b = s.blocks[i];
      if (b.end.isAfter(b.task.dueAt)) late++;
      for (var j = i + 1; j < s.blocks.length; j++) {
        final c = s.blocks[j];
        if (b.start.isBefore(c.end) && c.start.isBefore(b.end)) overlaps++;
      }
      for (final dep in b.task.prerequisiteIds) {
        if (!s.blocks.any((x) => x.task.id == dep && !x.end.isAfter(b.start)) &&
            !tasks.any((x) => x.id == dep && x.completed)) {
          violations++;
        }
      }
    }
    final missing = s.unscheduled
        .where((t) => t.durationMinutes > 0)
        .fold<int>(0, (a, t) => a + t.durationMinutes);
    print(
      '$name | ${entry.key} | ${s.blocks.length}/${tasks.length} | $missing | ${busiestDayMinutes(s.blocks)} | $overlaps | $violations | $late | ${durations[15]} | ${s.blocks.map((b) => b.task.id).join(",")}',
    );
  }
}

void main() {
  print(
    'case | algorithm | scheduled | missing min | peak min | overlaps | dependency violations | late blocks | median µs | order',
  );
  evaluate(
    'Normal',
    [
      t('outline', 30, 18),
      t('draft', 60, 18, deps: ['outline']),
      t('quiz', 30, 17),
    ],
    [w(960, 1080)],
  );
  evaluate('Boundary', [t('a', 30, 17)], [w(990, 1020)]);
  evaluate('Overload', [t('a', 30, 17), t('b', 30, 17)], [w(990, 1020)]);
  evaluate(
    'Missing estimate',
    [t('missing', 0, 18), t('valid', 30, 18)],
    [w(960, 1080)],
  );
  evaluate(
    'Cycle',
    [
      t('a', 30, 18, deps: ['b']),
      t('b', 30, 18, deps: ['a']),
    ],
    [w(960, 1080)],
  );
  final p = UserProfile(
    uid: 'demo',
    displayName: 'Demo',
    courseIds: [],
    allowGroupContact: false,
    availability: [w(960, 1080)],
    classBlocks: [w(990, 1050)],
  );
  evaluate('Class overlap', [
    t('a', 60, 18),
    t('b', 30, 18),
  ], p.schedulingAvailability);
  evaluate(
    'Longer draft',
    [
      t('outline', 30, 18),
      t('draft', 90, 18, deps: ['outline']),
      t('quiz', 30, 17),
    ],
    [w(960, 1080)],
  );
  evaluate(
    'Search benefit',
    [
      StudyTask(
        id: 'outline',
        title: 'outline',
        dueAt: DateTime(2026, 12, 7, 17, 0),
        durationMinutes: 30,
        completed: false,
      ),
      StudyTask(
        id: 'practice',
        title: 'practice',
        dueAt: DateTime(2026, 12, 7, 17, 15),
        durationMinutes: 60,
        completed: false,
      ),
      StudyTask(
        id: 'draft',
        title: 'draft',
        dueAt: DateTime(2026, 12, 7, 17, 30),
        durationMinutes: 30,
        completed: false,
        prerequisiteIds: ['outline'],
      ),
    ],
    [w(900, 960), w(990, 1050)],
  );
}
