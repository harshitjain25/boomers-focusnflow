import '../models/study_task.dart';
import '../models/user_profile.dart';

typedef ScheduledStudyBlock = ({StudyTask task, DateTime start, DateTime end});

typedef _TimeRange = ({DateTime start, DateTime end});

class StudySchedule {
  const StudySchedule({
    required this.blocks,
    required this.unscheduled,
    this.unscheduledReasons = const {},
  });

  final List<ScheduledStudyBlock> blocks;
  final List<StudyTask> unscheduled;
  final Map<String, String> unscheduledReasons;
}

Map<DateTime, int> studyMinutesByDay(Iterable<ScheduledStudyBlock> blocks) {
  final dailyMinutes = <DateTime, int>{};

  for (final block in blocks) {
    var start = block.start.toLocal();
    final end = block.end.toLocal();

    while (start.isBefore(end)) {
      final day = DateTime(start.year, start.month, start.day);
      final nextDay = DateTime(start.year, start.month, start.day + 1);
      final cutoff = end.isBefore(nextDay) ? end : nextDay;

      dailyMinutes[day] =
          (dailyMinutes[day] ?? 0) + cutoff.difference(start).inMinutes;

      start = cutoff;
    }
  }

  return dailyMinutes;
}

int busiestDayMinutes(Iterable<ScheduledStudyBlock> blocks) {
  return studyMinutesByDay(blocks).values.fold<int>(
    0,
    (maximum, minutes) => minutes > maximum ? minutes : maximum,
  );
}

List<String> deadlineRiskWarnings(StudySchedule schedule, DateTime now) {
  final warnings = <String>[];
  final localNow = now.toLocal();

  final horizonEnd = DateTime(localNow.year, localNow.month, localNow.day + 7);

  for (final task in schedule.unscheduled) {
    if (!task.dueAt.isAfter(now)) {
      warnings.add('${task.title}: Overdue');
    } else if (task.durationMinutes <= 0) {
      warnings.add('${task.title}: Missing duration estimate');
    } else if (task.dueAt.isAfter(horizonEnd)) {
      warnings.add('${task.title}: Outside planning horizon');
    } else {
      warnings.add('${task.title}: At risk of missing the deadline');
    }
  }

  for (final block in schedule.blocks) {
    final remaining = block.task.dueAt.difference(block.end);

    if (remaining <= const Duration(minutes: 30)) {
      warnings.add(
        '${block.task.title}: Tight deadline '
        '(${remaining.inMinutes} min remaining)',
      );
    }
  }

  return warnings;
}

typedef SensitivityScenario = ({
  String label,
  StudySchedule schedule,
  bool hitLimit,
});

List<SensitivityScenario> runSensitivityAnalysis({
  required List<StudyTask> tasks,
  required List<StudyWindow> availability,
  required DateTime now,
  int breakAfterMinutes = 0,
}) {
  List<StudyTask> scaleDurations(int percent) {
    return [
      for (final task in tasks)
        if (task.completed || task.durationMinutes <= 0)
          task
        else
          StudyTask(
            id: task.id,
            title: task.title,
            dueAt: task.dueAt,
            durationMinutes: (task.durationMinutes * percent + 99) ~/ 100,
            completed: task.completed,
            prerequisiteIds: task.prerequisiteIds,
            importance: task.importance,
            difficulty: task.difficulty,
          ),
    ];
  }

  final reducedAvailability = [
    for (final window in availability)
      StudyWindow(
        weekday: window.weekday,
        startMinute: window.startMinute,
        endMinute:
            window.startMinute +
            ((window.endMinute - window.startMinute) * 80 ~/ 100),
      ),
  ];

  SensitivityScenario run(
    String label,
    List<StudyTask> scenarioTasks,
    List<StudyWindow> scenarioAvailability,
  ) {
    final result = scheduleWithBoundedSearch(
      tasks: scenarioTasks,
      availability: scenarioAvailability,
      now: now,
      breakAfterMinutes: breakAfterMinutes,
    );

    return (label: label, schedule: result.schedule, hitLimit: result.hitLimit);
  }

  return [
    run('20% shorter tasks', scaleDurations(80), availability),
    run('20% longer tasks', scaleDurations(120), availability),
    run('20% less study availability', tasks, reducedAvailability),
  ];
}

int remainingSlackMinutes(StudyTask task, DateTime now) =>
    task.dueAt.difference(now).inMinutes - task.durationMinutes;

const studyBreakDuration = Duration(minutes: 10);

bool requiresStudyBreak(
  int breakAfterMinutes,
  int studyMinutes,
  StudyTask task,
) =>
    breakAfterMinutes > 0 &&
    studyMinutes > 0 &&
    studyMinutes + task.durationMinutes > breakAfterMinutes;

StudySchedule scheduleByEarliestDeadline({
  required Iterable<StudyTask> tasks,
  required List<StudyWindow> availability,
  required DateTime now,
  bool prioritizeBySlack = false,
  bool respectPrerequisites = false,
}) {
  final free = _nextSevenDays(availability, now.toLocal());
  final tasksById = {for (final task in tasks) task.id: task};
  final remaining = tasksById.values.where((task) => !task.completed).toList()
    ..sort((first, second) {
      if (prioritizeBySlack) {
        final firstSlack = remainingSlackMinutes(first, now);
        final secondSlack = remainingSlackMinutes(second, now);
        final bySlack = firstSlack.compareTo(secondSlack);
        if (bySlack != 0) return bySlack;
      }

      final byDeadline = first.dueAt.compareTo(second.dueAt);
      return byDeadline == 0 ? first.id.compareTo(second.id) : byDeadline;
    });

  final pendingIds = remaining.map((task) => task.id).toSet();
  final scheduledEnds = <String, DateTime>{};
  final blocks = <ScheduledStudyBlock>[];
  final unscheduled = <StudyTask>[];
  final reasons = <String, String>{};

  while (remaining.isNotEmpty) {
    final nextIndex = respectPrerequisites
        ? remaining.indexWhere(
            (task) => !task.prerequisiteIds.any(pendingIds.contains),
          )
        : 0;

    if (nextIndex == -1) {
      for (final task in remaining) {
        unscheduled.add(task);
        reasons[task.id] = 'Circular prerequisite or depends on one';
      }
      break;
    }

    final task = remaining.removeAt(nextIndex);
    pendingIds.remove(task.id);
    var earliestStart = now;
    String? reason;

    if (task.durationMinutes <= 0) {
      reason = 'Add a positive time estimate';
    } else if (respectPrerequisites) {
      for (final prerequisiteId in task.prerequisiteIds) {
        final prerequisite = tasksById[prerequisiteId];
        if (prerequisite == null) {
          reason = 'A prerequisite is missing';
          break;
        }
        if (prerequisite.completed) continue;

        final prerequisiteEnd = scheduledEnds[prerequisiteId];
        if (prerequisiteEnd == null) {
          reason = 'Prerequisite could not be scheduled: ${prerequisite.title}';
          break;
        }
        if (prerequisiteEnd.isAfter(earliestStart)) {
          earliestStart = prerequisiteEnd;
        }
      }
    }

    if (reason != null) {
      unscheduled.add(task);
      reasons[task.id] = reason;
      continue;
    }

    final windowIndex = free.indexWhere((window) {
      final start = window.start.isAfter(earliestStart)
          ? window.start
          : earliestStart;
      final cutoff = window.end.isBefore(task.dueAt) ? window.end : task.dueAt;
      return cutoff.difference(start).inMinutes >= task.durationMinutes;
    });

    if (windowIndex == -1) {
      unscheduled.add(task);
      reasons[task.id] = 'No available slot before the deadline';
      continue;
    }

    final window = free.removeAt(windowIndex);
    final start = window.start.isAfter(earliestStart)
        ? window.start
        : earliestStart;
    final end = start.add(Duration(minutes: task.durationMinutes));
    blocks.add((task: task, start: start, end: end));
    scheduledEnds[task.id] = end;

    free.insertAll(windowIndex, [
      if (window.start.isBefore(start)) (start: window.start, end: start),
      if (end.isBefore(window.end)) (start: end, end: window.end),
    ]);
  }

  blocks.sort((first, second) => first.start.compareTo(second.start));
  return StudySchedule(
    blocks: blocks,
    unscheduled: unscheduled,
    unscheduledReasons: reasons,
  );
}

List<_TimeRange> _nextSevenDays(List<StudyWindow> availability, DateTime now) {
  const millisecondsPerMinute = Duration.millisecondsPerMinute;
  final nextMinute = DateTime.fromMillisecondsSinceEpoch(
    ((now.millisecondsSinceEpoch + millisecondsPerMinute - 1) ~/
            millisecondsPerMinute) *
        millisecondsPerMinute,
  );
  final intervals = <_TimeRange>[];
  for (var offset = 0; offset < 7; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    for (final window in availability) {
      if (window.weekday != day.weekday ||
          window.startMinute < 0 ||
          window.endMinute > Duration.minutesPerDay ||
          window.startMinute >= window.endMinute) {
        continue;
      }

      final start = _atMinute(day, window.startMinute);
      final end = _atMinute(day, window.endMinute);
      final usableStart = start.isBefore(nextMinute) ? nextMinute : start;
      if (usableStart.isBefore(end)) {
        intervals.add((start: usableStart, end: end));
      }
    }
  }

  intervals.sort((first, second) => first.start.compareTo(second.start));
  final merged = <_TimeRange>[];
  for (final interval in intervals) {
    if (merged.isEmpty || interval.start.isAfter(merged.last.end)) {
      merged.add(interval);
    } else if (interval.end.isAfter(merged.last.end)) {
      merged.last = (start: merged.last.start, end: interval.end);
    }
  }
  return merged;
}

DateTime _atMinute(DateTime day, int minute) {
  return DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);
}

({StudySchedule schedule, bool hitLimit, int elapsedMicroseconds})
scheduleWithBoundedSearch({
  required Iterable<StudyTask> tasks,
  required List<StudyWindow> availability,
  required DateTime now,
  int breakAfterMinutes = 0,
}) {
  final stopwatch = Stopwatch()..start();
  const maxStates = 10000;
  const maxDepth = 64;

  final allTasks = tasks.toList();
  final pending = allTasks.where((task) => !task.completed).toList()
    ..sort((first, second) {
      final byDeadline = first.dueAt.compareTo(second.dueAt);
      return byDeadline == 0 ? first.id.compareTo(second.id) : byDeadline;
    });
  final completedIds = allTasks
      .where((task) => task.completed)
      .map((task) => task.id)
      .toSet();
  final windows = _nextSevenDays(availability, now.toLocal());

  DateTime earliestAfterBreak(
    DateTime previousEnd,
    int studyMinutes,
    StudyTask task,
  ) {
    if (requiresStudyBreak(breakAfterMinutes, studyMinutes, task)) {
      return previousEnd.add(studyBreakDuration);
    }
    return previousEnd;
  }

  final initialSchedule = scheduleByEarliestDeadline(
    tasks: allTasks,
    availability: availability,
    now: now,
    respectPrerequisites: true,
  );

  var bestBlocks = initialSchedule.blocks;
  if (breakAfterMinutes > 0) {
    final validPrefix = <ScheduledStudyBlock>[];
    var previousEnd = now;
    var studyMinutes = 0;

    for (final block in bestBlocks) {
      if (block.start.isBefore(
        earliestAfterBreak(previousEnd, studyMinutes, block.task),
      )) {
        break;
      }

      if (block.start.difference(previousEnd) >= studyBreakDuration) {
        studyMinutes = 0;
      }
      validPrefix.add(block);
      studyMinutes += block.task.durationMinutes;
      previousEnd = block.end;
    }

    if (validPrefix.length != bestBlocks.length) {
      bestBlocks = validPrefix;
    }
  }

  var bestMinutes = bestBlocks.fold<int>(
    0,
    (sum, block) => sum + block.task.durationMinutes,
  );
  var bestDailyLoad = busiestDayMinutes(bestBlocks);
  var bestPriority = bestBlocks.fold<int>(
    0,
    (sum, block) => sum + block.task.priorityScore,
  );
  final current = <ScheduledStudyBlock>[];
  final scheduledIds = <String>{};
  var states = 0;
  var hitLimit = false;

  void search(DateTime nextStart, int scheduledMinutes, int studyMinutes) {
    if (states >= maxStates) {
      hitLimit = true;
      return;
    }
    states++;

    final dailyLoad = busiestDayMinutes(current);

    final priority = current.fold<int>(
      0,
      (sum, block) => sum + block.task.priorityScore,
    );

    if (current.length > bestBlocks.length ||
        (current.length == bestBlocks.length && priority > bestPriority) ||
        (current.length == bestBlocks.length &&
            priority == bestPriority &&
            scheduledMinutes > bestMinutes) ||
        (current.length == bestBlocks.length &&
            priority == bestPriority &&
            scheduledMinutes == bestMinutes &&
            dailyLoad < bestDailyLoad)) {
      bestBlocks = List.of(current);
      bestMinutes = scheduledMinutes;
      bestDailyLoad = dailyLoad;
      bestPriority = priority;
    }

    if (current.length == pending.length) return;
    if (current.length >= maxDepth) {
      hitLimit = true;
      return;
    }

    for (final task in pending) {
      if (scheduledIds.contains(task.id) || task.durationMinutes <= 0) {
        continue;
      }

      final prerequisitesReady = task.prerequisiteIds.every(
        (id) => completedIds.contains(id) || scheduledIds.contains(id),
      );
      if (!prerequisitesReady) continue;

      final earliest = earliestAfterBreak(nextStart, studyMinutes, task);
      for (final window in windows) {
        final start = window.start.isAfter(earliest) ? window.start : earliest;
        final cutoff = window.end.isBefore(task.dueAt)
            ? window.end
            : task.dueAt;
        if (cutoff.difference(start).inMinutes < task.durationMinutes) {
          continue;
        }

        final end = start.add(Duration(minutes: task.durationMinutes));
        final continuedMinutes =
            start.difference(nextStart) >= studyBreakDuration
            ? 0
            : studyMinutes;

        current.add((task: task, start: start, end: end));
        scheduledIds.add(task.id);
        search(
          end,
          scheduledMinutes + task.durationMinutes,
          continuedMinutes + task.durationMinutes,
        );
        scheduledIds.remove(task.id);
        current.removeLast();

        if (states >= maxStates) {
          hitLimit = true;
          return;
        }
      }

      if (states >= maxStates) {
        hitLimit = true;
        return;
      }
    }
  }

  search(now, 0, 0);

  var result = initialSchedule;
  if (!identical(bestBlocks, initialSchedule.blocks)) {
    final bestIds = bestBlocks.map((block) => block.task.id).toSet();
    final unscheduled = pending
        .where((task) => !bestIds.contains(task.id))
        .toList();

    result = StudySchedule(
      blocks: bestBlocks,
      unscheduled: unscheduled,
      unscheduledReasons: {
        for (final task in unscheduled)
          task.id: task.durationMinutes <= 0
              ? 'Add a positive time estimate'
              : 'Could not fit in the selected schedule',
      },
    );
  }

  stopwatch.stop();
  return (
    schedule: result,
    hitLimit: hitLimit,
    elapsedMicroseconds: stopwatch.elapsedMicroseconds,
  );
}
