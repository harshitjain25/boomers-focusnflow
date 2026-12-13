import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/models/user_profile.dart';
import 'package:focus_n_flow/services/earliest_deadline_scheduler.dart';
import 'package:focus_n_flow/services/schedule_explanations.dart';
import 'package:focus_n_flow/services/study_history.dart';

void main() {
  final monday = DateTime(2026, 12, 7);
  final tuesday = DateTime(2026, 12, 8);
  final wednesday = DateTime(2026, 12, 9);
  final mondayDeadline = DateTime(2026, 12, 7, 18);
  final wednesdayDeadline = DateTime(2026, 12, 9, 18);

  const mondayWindow = StudyWindow(
    weekday: DateTime.monday,
    startMinute: 960,
    endMinute: 1080,
  );
  const threeDays = [
    mondayWindow,
    StudyWindow(weekday: DateTime.tuesday, startMinute: 960, endMinute: 1080),
    StudyWindow(weekday: DateTime.wednesday, startMinute: 960, endMinute: 1080),
  ];
  const overnight = [
    StudyWindow(weekday: DateTime.monday, startMinute: 1380, endMinute: 1440),
    StudyWindow(weekday: DateTime.tuesday, startMinute: 0, endMinute: 60),
  ];

  StudyTask task(
    String id,
    int duration,
    DateTime dueAt, {
    List<String> prerequisites = const [],
    int importance = 2,
  }) => StudyTask(
    id: id,
    title: id,
    dueAt: dueAt,
    durationMinutes: duration,
    completed: false,
    prerequisiteIds: prerequisites,
    importance: importance,
  );

  StudySchedule schedule(
    ScheduleAlgorithm algorithm,
    List<StudyTask> tasks, {
    List<StudyWindow> availability = const [mondayWindow],
    int? limit,
    int breakAfterMinutes = 0,
  }) {
    if (limit == null) {
      return algorithm == ScheduleAlgorithm.boundedSearch
          ? scheduleWithBoundedSearch(
              tasks: tasks,
              availability: availability,
              now: monday,
            ).schedule
          : scheduleByEarliestDeadline(
              tasks: tasks,
              availability: availability,
              now: monday,
              prioritizeBySlack: algorithm == ScheduleAlgorithm.slackPriority,
              respectPrerequisites:
                  algorithm == ScheduleAlgorithm.prerequisiteAware,
            );
    }
    if (algorithm == ScheduleAlgorithm.boundedSearch) {
      return scheduleWithBoundedSearch(
        tasks: tasks,
        availability: availability,
        now: monday,
        breakAfterMinutes: breakAfterMinutes,
        maxDailyStudyMinutes: limit,
      ).schedule;
    }
    return scheduleByEarliestDeadline(
      tasks: tasks,
      availability: availability,
      now: monday,
      prioritizeBySlack: algorithm == ScheduleAlgorithm.slackPriority,
      respectPrerequisites: algorithm == ScheduleAlgorithm.prerequisiteAware,
      maxDailyStudyMinutes: limit,
    );
  }

  for (final algorithm in ScheduleAlgorithm.values) {
    group(algorithm.name, () {
      test('omitting the limit matches explicit No limit', () {
        final tasks = [
          task('a', 45, mondayDeadline),
          task('b', 60, mondayDeadline),
        ];
        final defaults = schedule(algorithm, tasks);
        final unlimited = schedule(algorithm, tasks, limit: 0);
        expect(defaults.blocks, unlimited.blocks);
        expect(defaults.unscheduled, isEmpty);
        expect(studyMinutesByDay(defaults.blocks), {monday: 105});
      });

      test('allows an exact daily limit and rejects excess combined work', () {
        final tasks = [
          task('a', 35, mondayDeadline),
          task('b', 25, mondayDeadline),
          task('c', 25, mondayDeadline),
        ];
        final result = schedule(algorithm, tasks, limit: 60);
        expect(studyMinutesByDay(result.blocks), {monday: 60});
        expect(result.unscheduled, hasLength(1));
        expect(
          result.unscheduledReasons[result.unscheduled.single.id],
          contains('60-minute daily study limit'),
        );
      });

      test('reports oversized tasks and distinguishes unavailable time', () {
        final result = schedule(algorithm, [
          task('oversized', 61, mondayDeadline),
          task('too early', 30, DateTime(2026, 12, 7, 15)),
        ], limit: 60);
        expect(result.blocks, isEmpty);
        expect(
          result.unscheduledReasons['oversized'],
          contains('daily study limit'),
        );
        expect(
          result.unscheduledReasons['too early'],
          isNot(contains('daily study limit')),
        );
      });

      test('spills work into the next available days', () {
        final result = schedule(
          algorithm,
          [
            for (final id in ['a', 'b', 'c']) task(id, 40, wednesdayDeadline),
          ],
          availability: threeDays,
          limit: 60,
        );
        expect(result.unscheduled, isEmpty);
        expect(studyMinutesByDay(result.blocks), {
          monday: 40,
          tuesday: 40,
          wednesday: 40,
        });
      });

      test(
        'moves within an overnight window and splits the duration at midnight',
        () {
          final deadline = DateTime(2026, 12, 8, 0, 30);
          final tasks = [task('overnight', 60, deadline)];
          final result = schedule(
            algorithm,
            tasks,
            availability: overnight,
            limit: 30,
          );
          expect(result.blocks.single.start, DateTime(2026, 12, 7, 23, 30));
          expect(result.blocks.single.end, deadline);
          expect(studyMinutesByDay(result.blocks), {monday: 30, tuesday: 30});
          final explanations = explainSchedule(
            schedule: result,
            algorithm: algorithm,
            now: monday,
            tasks: tasks,
            maxDailyStudyMinutes: 30,
          );
          expect(explanations['overnight'], contains('spans 2 days'));
          expect(explanations['overnight'], contains('30-minute daily limit'));
        },
      );

      test('tracks previously used capacity on both sides of midnight', () {
        final result = schedule(
          algorithm,
          [
            task('first', 20, DateTime(2026, 12, 7, 23, 20)),
            task(
              'crossing',
              40,
              DateTime(2026, 12, 8, 0, 20),
              prerequisites: ['first'],
            ),
            task(
              'last',
              25,
              DateTime(2026, 12, 8, 1),
              prerequisites: ['crossing'],
            ),
          ],
          availability: overnight,
          limit: 40,
        );
        expect(result.blocks.map((block) => block.task.id), [
          'first',
          'crossing',
        ]);
        expect(studyMinutesByDay(result.blocks), {monday: 40, tuesday: 20});
        expect(
          result.unscheduledReasons['last'],
          contains('daily study limit'),
        );
      });
    });
  }

  for (final algorithm in [
    ScheduleAlgorithm.prerequisiteAware,
    ScheduleAlgorithm.boundedSearch,
  ]) {
    test('${algorithm.name} preserves prerequisite order across days', () {
      final result = schedule(
        algorithm,
        [
          task(
            'dependent',
            45,
            DateTime(2026, 12, 8, 18),
            prerequisites: ['prep'],
          ),
          task('prep', 45, wednesdayDeadline),
        ],
        availability: threeDays,
        limit: 60,
      );
      expect(result.blocks.map((block) => block.task.id), [
        'prep',
        'dependent',
      ]);
      expect(result.blocks.last.start, DateTime(2026, 12, 8, 16));
      expect(studyMinutesByDay(result.blocks), {monday: 45, tuesday: 45});
    });
  }

  test(
    'bounded search preserves priority, class exclusions, and study breaks',
    () {
      final profile = UserProfile.fromMap('student', {
        'availability': [mondayWindow.toMap()],
        'classBlocks': [
          const StudyWindow(
            weekday: DateTime.monday,
            startMinute: 960,
            endMinute: 980,
          ).toMap(),
        ],
        'maxDailyStudyMinutes': 60,
      });
      final result = schedule(
        ScheduleAlgorithm.boundedSearch,
        [
          task('a', 30, mondayDeadline, importance: 1),
          task('b', 30, mondayDeadline, importance: 3),
          task('c', 30, mondayDeadline, importance: 3),
        ],
        availability: profile.schedulingAvailability,
        limit: profile.maxDailyStudyMinutes,
        breakAfterMinutes: 30,
      );
      expect(result.blocks.map((block) => block.task.id), ['b', 'c']);
      expect(result.blocks.first.start, DateTime(2026, 12, 7, 16, 20));
      expect(
        result.blocks.last.start.difference(result.blocks.first.end),
        studyBreakDuration,
      );
      expect(studyMinutesByDay(result.blocks), {monday: 60});
    },
  );

  test(
    'bounded search does not blame the cap when a break blocks the slot',
    () {
      final result = schedule(
        ScheduleAlgorithm.boundedSearch,
        [
          task('first', 30, DateTime(2026, 12, 7, 16, 30)),
          task('second', 30, DateTime(2026, 12, 7, 17)),
        ],
        limit: 60,
        breakAfterMinutes: 30,
      );
      expect(result.blocks.single.task.id, 'first');
      expect(
        result.unscheduledReasons['second'],
        isNot(contains('daily study limit')),
      );
    },
  );

  test(
    'scenarios apply the same limit after changing estimates or availability',
    () {
      final scenarios = runSensitivityAnalysis(
        tasks: [task('a', 35, mondayDeadline), task('b', 35, mondayDeadline)],
        availability: [mondayWindow],
        now: monday,
        maxDailyStudyMinutes: 60,
      );
      expect(scenarios.map((scenario) => scenario.schedule.blocks.length), [
        2,
        1,
        1,
      ]);
      expect(
        scenarios.map(
          (scenario) => busiestDayMinutes(scenario.schedule.blocks),
        ),
        [56, 42, 35],
      );
    },
  );

  test('daily limit applies to history-adjusted estimates', () {
    final adjusted = adjustFromHistory([
      task('new', 40, mondayDeadline),
      for (var i = 0; i < 3; i++)
        StudyTask(
          id: 'done-$i',
          title: 'Completed task',
          dueAt: monday,
          durationMinutes: 40,
          completed: true,
          estimatedAtCompletion: 40,
          actualMinutes: 70,
        ),
    ]);
    expect(adjusted.first.durationMinutes, 70);
    final result = schedule(
      ScheduleAlgorithm.boundedSearch,
      adjusted,
      limit: 60,
    );
    expect(result.blocks, isEmpty);
    expect(result.unscheduledReasons['new'], contains('daily study limit'));
  });

  test(
    'profile defaults to No limit and round-trips all supported options',
    () {
      const options = {
        0: 'No limit',
        30: '30 minutes',
        60: '1 hour',
        120: '2 hours',
        180: '3 hours',
        240: '4 hours',
        360: '6 hours',
        480: '8 hours',
      };
      expect(dailyStudyLimitOptions, options);
      expect(UserProfile.fromMap('legacy', {}).maxDailyStudyMinutes, 0);
      expect(
        UserProfile.fromMap('legacy', {
          'maxDailyStudyMinutes': 45,
        }).maxDailyStudyMinutes,
        0,
      );
      for (final limit in options.keys) {
        final profile = UserProfile.fromMap('student', {
          'maxDailyStudyMinutes': limit,
        });
        expect(profile.toMap()['maxDailyStudyMinutes'], limit);
        expect(
          UserProfile.fromMap('student', profile.toMap()).maxDailyStudyMinutes,
          limit,
        );
      }
    },
  );
}
