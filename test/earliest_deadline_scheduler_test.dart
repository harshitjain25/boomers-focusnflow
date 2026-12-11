import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/models/user_profile.dart';
import 'package:focus_n_flow/services/earliest_deadline_scheduler.dart';
import 'package:focus_n_flow/services/saved_plan_service.dart';
import 'package:focus_n_flow/services/schedule_explanations.dart';

void main() {
  final monday = DateTime(2026, 12, 7, 16);
  const fourToFive = StudyWindow(
    weekday: DateTime.monday,
    startMinute: 960,
    endMinute: 1020,
  );

  StudyTask task(
    String id,
    DateTime dueAt,
    int duration, {
    bool completed = false,
    List<String> prerequisites = const [],
  }) {
    return StudyTask(
      id: id,
      title: id,
      dueAt: dueAt,
      durationMinutes: duration,
      completed: completed,
      prerequisiteIds: prerequisites,
    );
  }

  test('gives the only exact-fit slot to the earliest deadline', () {
    final early = task('early', monday.add(const Duration(hours: 1)), 60);
    final later = task('later', monday.add(const Duration(hours: 2)), 60);
    final schedule = scheduleByEarliestDeadline(
      tasks: [later, early],
      availability: [fourToFive],
      now: monday,
    );

    expect(schedule.blocks.single.task, early);
    expect(schedule.blocks.single.start, monday);
    expect(schedule.blocks.single.end, early.dueAt);
    expect(schedule.unscheduled, [later]);
  });

  group('schedule explanations', () {
    final deadline = monday.add(const Duration(hours: 1));

    Map<String, String> explain(
      ScheduleAlgorithm algorithm,
      List<StudyTask> tasks, {
      int breakAfterMinutes = 0,
    }) {
      final schedule = algorithm == ScheduleAlgorithm.boundedSearch
          ? scheduleWithBoundedSearch(
              tasks: tasks,
              availability: [fourToFive],
              now: monday,
              breakAfterMinutes: breakAfterMinutes,
            ).schedule
          : scheduleByEarliestDeadline(
              tasks: tasks,
              availability: [fourToFive],
              now: monday,
              prioritizeBySlack: algorithm == ScheduleAlgorithm.slackPriority,
              respectPrerequisites:
                  algorithm == ScheduleAlgorithm.prerequisiteAware,
            );
      return explainSchedule(
        schedule: schedule,
        algorithm: algorithm,
        now: monday,
        tasks: tasks,
        breakAfterMinutes: breakAfterMinutes,
      );
    }

    test(
      'earliest deadline explains the first slot and exact-deadline finish',
      () {
        final early = task('early', deadline, 60);
        final later = task('later', deadline.add(const Duration(hours: 1)), 60);
        final explanations = explain(ScheduleAlgorithm.earliestDeadline, [
          later,
          early,
        ]);

        expect(explanations.keys, ['early']);
        expect(
          explanations['early'],
          allOf(
            contains('earlier deadlines go first'),
            contains('first available slot that fit 60 minutes'),
            contains('Ends exactly at the deadline'),
            isNot(contains('prerequisite')),
            isNot(contains('priority')),
          ),
        );
      },
    );

    test('slack priority explains urgency using planning-time slack', () {
      final short = task('short', deadline, 20);
      final urgent = task(
        'urgent',
        deadline.add(const Duration(minutes: 5)),
        60,
      );
      final explanations = explain(ScheduleAlgorithm.slackPriority, [
        short,
        urgent,
      ]);

      expect(explanations.keys, ['urgent']);
      expect(
        explanations['urgent'],
        allOf(
          contains('5 minutes of slack'),
          contains('Less slack means higher urgency'),
          contains('Ends 5 minutes before the deadline'),
        ),
      );
    });

    test('prerequisite-aware explains scheduled and already completed prerequisites', () {
      final done = task('done', deadline, 20, completed: true);
      final prep = task('prep', deadline, 20, prerequisites: ['done']);
      final dependent = task(
        'dependent',
        deadline,
        20,
        prerequisites: ['prep', 'done'],
      );
      final standalone = task('standalone', deadline, 20);
      final explanations = explain(ScheduleAlgorithm.prerequisiteAware, [
        dependent,
        standalone,
        prep,
        done,
      ]);

      expect(explanations.keys, ['prep', 'dependent', 'standalone']);
      expect(explanations['prep'], contains('already marked complete'));
      expect(
        explanations['dependent'],
        allOf(
          contains('after its scheduled prerequisites finish'),
          contains('other prerequisites were already marked complete'),
        ),
      );
      expect(explanations['standalone'], isNot(contains('prerequisite')));
    });

    test(
      'bounded search explains its objectives, constraints and actual break',
      () {
        final prep = task('prep', deadline, 25);
        final dependent = task(
          'dependent',
          deadline,
          25,
          prerequisites: ['prep'],
        );
        final explanations = explain(ScheduleAlgorithm.boundedSearch, [
          dependent,
          prep,
        ], breakAfterMinutes: 30);

        expect(explanations['prep'], isNot(contains('gap')));
        expect(
          explanations['dependent'],
          allOf(<Matcher>[
            contains('Fits 25 minutes into your availability'),
            contains('more tasks first'),
            contains('importance: medium, difficulty: medium'),
            contains('then more study time, then a lighter busiest day'),
            contains('50 minutes of study are scheduled'),
            contains('Ends exactly at the deadline'),
            contains('after its scheduled prerequisites finish'),
            contains('gap of at least 10 minutes'),
            contains('30-minute study limit'),
          ]),
        );
      },
    );

    test(
      'saved blocks retain explanations and legacy blocks can omit them',
      () {
        final studyTask = task('task', deadline, 60);
        final schedule = scheduleWithBoundedSearch(
          tasks: [studyTask],
          availability: [fourToFive],
          now: monday,
        ).schedule;
        final explanation = explain(ScheduleAlgorithm.boundedSearch, [
          studyTask,
        ])['task']!;
        final saved = encodeSavedStudyBlock(
          schedule.blocks.single,
          explanation,
        );
        final legacy = Map<String, dynamic>.of(saved)..remove('explanation');

        expect(savedStudyBlockExplanation(saved), explanation);
        expect(savedStudyBlockExplanation(legacy), isNull);
        expect(legacy['title'], studyTask.title);
        expect(legacy['start'], saved['start']);
        expect(legacy['end'], saved['end']);
      },
    );
  });

  test('merges overlapping availability without double-booking it', () {
    const overlapping = StudyWindow(
      weekday: DateTime.monday,
      startMinute: 990,
      endMinute: 1050,
    );
    final deadline = monday.add(const Duration(hours: 2));
    final first = task('a', deadline, 60);
    final second = task('b', deadline, 30);
    final third = task('c', deadline, 30);
    final schedule = scheduleByEarliestDeadline(
      tasks: [third, second, first],
      availability: [overlapping, fourToFive],
      now: monday,
    );

    expect(schedule.blocks.map((block) => block.task), [first, second]);
    expect(schedule.blocks.first.end, schedule.blocks.last.start);
    expect(schedule.blocks.last.end, monday.add(const Duration(minutes: 90)));
    expect(schedule.unscheduled, [third]);
  });

  test('skips finished tasks and cannot schedule before now or after due', () {
    final now = monday.add(const Duration(minutes: 15, seconds: 10));
    final deadline = monday.add(const Duration(minutes: 45));
    final tooLong = task('too long', deadline, 30);
    final fits = task('fits', deadline, 29);
    final done = task('done', deadline, 29, completed: true);
    final schedule = scheduleByEarliestDeadline(
      tasks: [tooLong, fits, done],
      availability: [fourToFive],
      now: now,
    );

    expect(schedule.blocks.single.task, fits);
    expect(
      schedule.blocks.single.start,
      monday.add(const Duration(minutes: 16)),
    );
    expect(schedule.blocks.single.end, deadline);
    expect(schedule.unscheduled, [tooLong]);
  });

  test('bounded search balances workload across two days', () {
    final deadline = DateTime(2026, 12, 8, 17);

    const tuesdayWindow = StudyWindow(
      weekday: DateTime.tuesday,
      startMinute: 960,
      endMinute: 1020,
    );

    final tasks = [task('a', deadline, 30), task('b', deadline, 30)];

    final availability = [fourToFive, tuesdayWindow];

    final baseline = scheduleByEarliestDeadline(
      tasks: tasks,
      availability: availability,
      now: monday,
    );

    final balanced = scheduleWithBoundedSearch(
      tasks: tasks,
      availability: availability,
      now: monday,
    ).schedule;

    expect(baseline.blocks.length, 2);
    expect(busiestDayMinutes(baseline.blocks), 60);

    expect(balanced.blocks.length, 2);
    expect(balanced.unscheduled, isEmpty);
    expect(busiestDayMinutes(balanced.blocks), 30);
  });
  test('bounded search prefers important and difficult tasks', () {
    final tasks = [
      StudyTask(
        id: 'a',
        title: 'Low priority task',
        dueAt: monday.add(const Duration(hours: 1)),
        durationMinutes: 60,
        completed: false,
        importance: 1,
        difficulty: 1,
      ),
      StudyTask(
        id: 'b',
        title: 'High priority task',
        dueAt: monday.add(const Duration(hours: 1)),
        durationMinutes: 60,
        completed: false,
        importance: 3,
        difficulty: 3,
      ),
    ];

    final result = scheduleWithBoundedSearch(
      tasks: tasks,
      availability: [fourToFive],
      now: monday,
    ).schedule;

    expect(result.blocks.length, 1);
    expect(result.blocks.single.task.id, 'b');
    expect(result.unscheduled.single.id, 'a');
  });
  test('identifies deadline risk warnings correctly', () {
    final safe = task('Safe task', monday.add(const Duration(hours: 2)), 30);

    final tight = task('Tight task', monday.add(const Duration(hours: 1)), 30);

    final overdue = task(
      'Overdue task',
      monday.subtract(const Duration(hours: 1)),
      30,
    );

    final atRisk = task('Risky task', monday.add(const Duration(hours: 1)), 60);

    final future = task('Future task', monday.add(const Duration(days: 8)), 60);

    final missing = task(
      'Missing estimate',
      monday.add(const Duration(hours: 3)),
      0,
    );

    final schedule = StudySchedule(
      blocks: [
        (
          task: safe,
          start: monday,
          end: monday.add(const Duration(minutes: 30)),
        ),
        (
          task: tight,
          start: monday.add(const Duration(minutes: 30)),
          end: monday.add(const Duration(hours: 1)),
        ),
      ],
      unscheduled: [overdue, atRisk, future, missing],
    );

    final warnings = deadlineRiskWarnings(schedule, monday);

    expect(warnings, hasLength(5));

    expect(warnings, contains('Overdue task: Overdue'));

    expect(warnings, contains('Risky task: At risk of missing the deadline'));

    expect(warnings, contains('Future task: Outside planning horizon'));

    expect(warnings, contains('Missing estimate: Missing duration estimate'));

    expect(warnings, contains('Tight task: Tight deadline (0 min remaining)'));
  });

  test('sensitivity analysis compares duration and availability', () {
    final deadline = monday.add(const Duration(hours: 1));

    final tasks = [task('a', deadline, 30), task('b', deadline, 30)];

    final results = runSensitivityAnalysis(
      tasks: tasks,
      availability: [fourToFive],
      now: monday,
    );

    expect(results.length, 3);

    expect(results[0].schedule.blocks.length, 2);
    expect(results[0].schedule.unscheduled, isEmpty);
    expect(busiestDayMinutes(results[0].schedule.blocks), 48);

    expect(results[1].schedule.blocks.length, 1);
    expect(results[1].schedule.unscheduled.length, 1);

    expect(results[2].schedule.blocks.length, 1);
    expect(results[2].schedule.unscheduled.length, 1);

    expect(tasks[0].durationMinutes, 30);
    expect(tasks[1].durationMinutes, 30);
    expect(fourToFive.startMinute, 960);
    expect(fourToFive.endMinute, 1020);
  });
}
