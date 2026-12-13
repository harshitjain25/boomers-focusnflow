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

DateTime _localDay(DateTime time) {
  final local = time.toLocal();
  return DateTime(local.year, local.month, local.day);
}

DateTime _nextLocalDay(DateTime day) =>
    DateTime(day.year, day.month, day.day + 1);

Iterable<({DateTime day, Duration duration})> studyPortionsByDay(
  DateTime start,
  DateTime end,
) sync* {
  var cursor = start.toLocal();
  while (cursor.isBefore(end)) {
    final day = _localDay(cursor);
    final midnight = _nextLocalDay(day);
    final cutoff = end.isBefore(midnight) ? end : midnight;
    yield (day: day, duration: cutoff.difference(cursor));
    cursor = cutoff;
  }
}

Map<DateTime, int> studyMinutesByDay(Iterable<ScheduledStudyBlock> blocks) {
  final dailyMinutes = <DateTime, int>{};
  for (final block in blocks) {
    for (final portion in studyPortionsByDay(block.start, block.end)) {
      dailyMinutes[portion.day] =
          (dailyMinutes[portion.day] ?? 0) + portion.duration.inMinutes;
    }
  }
  return dailyMinutes;
}

class _DailyStudyBudget {
  _DailyStudyBudget(int minutes) : limit = Duration(minutes: minutes);

  final Duration limit;
  final _used = <DateTime, Duration>{};

  Duration remaining(DateTime day) => limit - (_used[day] ?? Duration.zero);

  void record(ScheduledStudyBlock block, {bool remove = false}) {
    for (final portion in studyPortionsByDay(block.start, block.end)) {
      final used = _used[portion.day] ?? Duration.zero;
      _used[portion.day] = remove
          ? used - portion.duration
          : used + portion.duration;
    }
  }

  bool fits(DateTime start, DateTime end) => studyPortionsByDay(
    start,
    end,
  ).every((portion) => portion.duration <= remaining(portion.day));

  String get rejection =>
      'No available slot within the ${limit.inMinutes}-minute daily study limit';
}

/// Yields the earliest feasible start on each possible start day in a window.
/// Without a budget, keeps the original single candidate per window.
Iterable<DateTime> _slotStarts(
  _TimeRange window,
  DateTime earliest,
  StudyTask task,
  _DailyStudyBudget? budget,
) sync* {
  var start = window.start.isAfter(earliest) ? window.start : earliest;
  final cutoff = window.end.isBefore(task.dueAt) ? window.end : task.dueAt;
  final duration = Duration(minutes: task.durationMinutes);
  if (budget == null) {
    if (cutoff.difference(start) >= duration) yield start;
    return;
  }

  while (cutoff.difference(start) >= duration) {
    final day = _localDay(start);
    final midnight = _nextLocalDay(day);
    final remaining = budget.remaining(day);
    // If the whole task exceeds today's remaining time, only a block
    // starting close enough to midnight can fit on this start day.
    if (duration > remaining) {
      final earliestCrossing = midnight.subtract(remaining);
      if (earliestCrossing.isAfter(start)) start = earliestCrossing;
    }
    // Moving later on the same start day can only add work to later days.
    if (start.isBefore(midnight) &&
        cutoff.difference(start) >= duration &&
        budget.fits(start, start.add(duration))) {
      yield start;
    }
    start = midnight;
  }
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
  int maxDailyStudyMinutes = 0,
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
      maxDailyStudyMinutes: maxDailyStudyMinutes,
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
  int maxDailyStudyMinutes = 0,
}) {
  final free = _nextSevenDays(availability, now.toLocal());
  final budget = maxDailyStudyMinutes > 0
      ? _DailyStudyBudget(maxDailyStudyMinutes)
      : null;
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

    var windowIndex = 0;
    DateTime? start;
    var blockedByBudget = false;
    for (; windowIndex < free.length; windowIndex++) {
      final window = free[windowIndex];
      start = _slotStarts(window, earliestStart, task, budget).firstOrNull;
      if (start != null) break;
      if (budget != null &&
          _slotStarts(window, earliestStart, task, null).isNotEmpty) {
        blockedByBudget = true;
      }
    }

    if (start == null) {
      unscheduled.add(task);
      reasons[task.id] = blockedByBudget
          ? budget!.rejection
          : 'No available slot before the deadline';
      continue;
    }

    final window = free.removeAt(windowIndex);
    final end = start.add(Duration(minutes: task.durationMinutes));
    final block = (task: task, start: start, end: end);
    blocks.add(block);
    budget?.record(block);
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
  int maxDailyStudyMinutes = 0,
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
  final budget = maxDailyStudyMinutes > 0
      ? _DailyStudyBudget(maxDailyStudyMinutes)
      : null;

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
    maxDailyStudyMinutes: maxDailyStudyMinutes,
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
  final currentDailyMinutes = <DateTime, int>{};
  var states = 0;
  var hitLimit = false;

  void search(
    DateTime nextStart,
    int scheduledMinutes,
    int studyMinutes,
    int priority,
    int dailyLoad,
  ) {
    if (states >= maxStates) {
      hitLimit = true;
      return;
    }
    states++;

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
        for (final start in _slotStarts(window, earliest, task, budget)) {
          final end = start.add(Duration(minutes: task.durationMinutes));
          final continuedMinutes =
              start.difference(nextStart) >= studyBreakDuration
              ? 0
              : studyMinutes;

          final block = (task: task, start: start, end: end);
          // Update only the days affected by this block instead of
          // rescanning the entire partial schedule at every search state.
          final portions = studyPortionsByDay(start, end).toList();
          var nextDailyLoad = dailyLoad;
          for (final portion in portions) {
            if (portion.duration.inMinutes == 0) continue;
            final used =
                (currentDailyMinutes[portion.day] ?? 0) +
                portion.duration.inMinutes;
            currentDailyMinutes[portion.day] = used;
            if (used > nextDailyLoad) nextDailyLoad = used;
          }
          current.add(block);
          budget?.record(block);
          scheduledIds.add(task.id);
          search(
            end,
            scheduledMinutes + task.durationMinutes,
            continuedMinutes + task.durationMinutes,
            priority + task.priorityScore,
            nextDailyLoad,
          );
          for (final portion in portions) {
            if (portion.duration.inMinutes == 0) continue;
            final remaining =
                currentDailyMinutes[portion.day]! - portion.duration.inMinutes;
            if (remaining == 0) {
              currentDailyMinutes.remove(portion.day);
            } else {
              currentDailyMinutes[portion.day] = remaining;
            }
          }
          scheduledIds.remove(task.id);
          budget?.record(block, remove: true);
          current.removeLast();

          if (states >= maxStates) {
            hitLimit = true;
            return;
          }
        }
      }

      if (states >= maxStates) {
        hitLimit = true;
        return;
      }
    }
  }

  // If the valid seed already schedules every task, its first three
  // objective values cannot improve. Peak daily minutes cannot be lower
  // than the average over all available local calendar days. Equality
  // proves the final objective is also optimal, so avoid needless search
  // (notably a large list fitting into a single study day).
  final availableDays = {
    for (final window in windows)
      for (final portion in studyPortionsByDay(window.start, window.end))
        portion.day,
  };
  final seedIsOptimal =
      pending.isEmpty ||
      (bestBlocks.length == pending.length &&
          availableDays.isNotEmpty &&
          bestDailyLoad ==
              (bestMinutes + availableDays.length - 1) ~/ availableDays.length);
  if (!seedIsOptimal) search(now, 0, 0, 0, 0);

  var result = initialSchedule;
  final keptInitial = identical(bestBlocks, initialSchedule.blocks);
  if (!keptInitial || budget != null) {
    final bestById = {for (final block in bestBlocks) block.task.id: block};
    final unscheduled = keptInitial
        ? initialSchedule.unscheduled
        : pending.where((task) => !bestById.containsKey(task.id)).toList();

    // Diagnose the final plan against its own workload, including when search
    // selected a different set of tasks than the initial greedy plan.
    final emptyBudget = budget == null
        ? null
        : _DailyStudyBudget(maxDailyStudyMinutes);
    if (budget != null) {
      for (final block in bestBlocks) {
        budget.record(block);
      }
    }

    bool blockedByDailyLimit(StudyTask task) {
      if (budget == null || task.durationMinutes <= 0) return false;
      var earliest = now;
      for (final id in task.prerequisiteIds) {
        if (completedIds.contains(id)) continue;
        final prerequisite = bestById[id];
        if (prerequisite == null) return false;
        if (prerequisite.end.isAfter(earliest)) earliest = prerequisite.end;
      }

      if (windows.any(
            (window) => _slotStarts(window, earliest, task, null).isNotEmpty,
          ) &&
          !windows.any(
            (window) =>
                _slotStarts(window, earliest, task, emptyBudget).isNotEmpty,
          )) {
        return true;
      }

      final duration = Duration(minutes: task.durationMinutes);
      bool respectsBreaks(DateTime start, int index) {
        if (breakAfterMinutes <= 0) return true;
        var previousEnd = now;
        var consecutive = 0;
        for (var i = 0; i <= bestBlocks.length; i++) {
          final block = i == index
              ? (task: task, start: start, end: start.add(duration))
              : bestBlocks[i < index ? i : i - 1];
          if (block.start.isBefore(
            earliestAfterBreak(previousEnd, consecutive, block.task),
          )) {
            return false;
          }
          if (block.start.difference(previousEnd) >= studyBreakDuration) {
            consecutive = 0;
          }
          consecutive += block.task.durationMinutes;
          previousEnd = block.end;
        }
        return true;
      }

      var couldFitWithoutLimit = false;
      for (var i = 0; i <= bestBlocks.length; i++) {
        final previousEnd = i == 0 ? now : bestBlocks[i - 1].end;
        final nextStart = i == bestBlocks.length
            ? task.dueAt
            : bestBlocks[i].start;
        final afterPrerequisites = previousEnd.isAfter(earliest)
            ? previousEnd
            : earliest;
        final afterBreak = previousEnd.add(studyBreakDuration);
        for (final window in windows) {
          final gap = (
            start: window.start,
            end: window.end.isBefore(nextStart) ? window.end : nextStart,
          );
          for (final ready in [
            afterPrerequisites,
            if (breakAfterMinutes > 0 && afterBreak.isAfter(afterPrerequisites))
              afterBreak,
          ]) {
            if (_slotStarts(
              gap,
              ready,
              task,
              budget,
            ).any((start) => respectsBreaks(start, i))) {
              return false;
            }
            couldFitWithoutLimit |= _slotStarts(
              gap,
              ready,
              task,
              null,
            ).any((start) => respectsBreaks(start, i));
          }
        }
      }
      return couldFitWithoutLimit;
    }

    String reasonFor(StudyTask task) {
      if (blockedByDailyLimit(task)) return budget!.rejection;
      final initialReason = initialSchedule.unscheduledReasons[task.id];
      if (keptInitial &&
          initialReason != null &&
          initialReason != budget?.rejection) {
        return initialReason;
      }
      return task.durationMinutes <= 0
          ? 'Add a positive time estimate'
          : 'Could not fit in the selected schedule';
    }

    result = StudySchedule(
      blocks: bestBlocks,
      unscheduled: unscheduled,
      unscheduledReasons: {
        for (final task in unscheduled) task.id: reasonFor(task),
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
