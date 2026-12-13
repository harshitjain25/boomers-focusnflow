import '../models/study_task.dart';
import 'earliest_deadline_scheduler.dart';

enum ScheduleAlgorithm {
  earliestDeadline,
  slackPriority,
  prerequisiteAware,
  boundedSearch,
}

/// Explains the final blocks in chronological order, keyed by task ID.
Map<String, String> explainSchedule({
  required StudySchedule schedule,
  required ScheduleAlgorithm algorithm,
  required DateTime now,
  required Iterable<StudyTask> tasks,
  int breakAfterMinutes = 0,
  int maxDailyStudyMinutes = 0,
}) {
  final bounded = algorithm == ScheduleAlgorithm.boundedSearch;
  final checksPrerequisites =
      bounded || algorithm == ScheduleAlgorithm.prerequisiteAware;
  final completedIds = {
    if (checksPrerequisites)
      for (final task in tasks)
        if (task.completed) task.id,
  };
  final dailyMinutes = bounded || maxDailyStudyMinutes > 0
      ? studyMinutesByDay(schedule.blocks)
      : const <DateTime, int>{};
  final explanations = <String, String>{};
  var previousEnd = now;
  var studyMinutes = 0;

  for (final block in schedule.blocks) {
    final task = block.task;
    final duration = task.durationMinutes;
    final buffer = task.dueAt.difference(block.end);
    final deadline = buffer == Duration.zero
        ? 'Ends exactly at the deadline.'
        : buffer < const Duration(minutes: 1)
        ? 'Ends less than a minute before the deadline.'
        : 'Ends ${_minutes(buffer.inMinutes)} before the deadline.';
    final parts = <String>[];
    switch (algorithm) {
      case ScheduleAlgorithm.earliestDeadline:
        parts.add(
          'Tasks with earlier deadlines go first. This was the first '
          'available slot that fit ${_minutes(duration)} by the deadline.',
        );
      case ScheduleAlgorithm.slackPriority:
        parts.add(
          'At planning time, this task had '
          '${_minutes(remainingSlackMinutes(task, now))} of slack after '
          'subtracting its study time. Less slack means higher urgency. '
          'This was the first available slot that fit ${_minutes(duration)} '
          'by the deadline.',
        );
      case ScheduleAlgorithm.prerequisiteAware:
        parts.add(
          'Ready tasks with earlier deadlines go first. This was the first '
          'available slot that fit ${_minutes(duration)} by the deadline.',
        );
      case ScheduleAlgorithm.boundedSearch:
        final localStart = block.start.toLocal();
        final day = DateTime(localStart.year, localStart.month, localStart.day);
        parts.add(
          'Fits ${_minutes(duration)} into your availability. '
          'The plan favors more tasks first, then higher combined priority '
          '(importance: ${task.importanceLabel.toLowerCase()}, '
          'difficulty: ${task.difficultyLabel.toLowerCase()}), then more '
          'study time, then a lighter busiest day.',
        );
        if (maxDailyStudyMinutes <= 0) {
          parts.add(
            '${_minutes(dailyMinutes[day]!)} of study are scheduled on the day '
            'this block starts.',
          );
        }
    }
    parts.add(deadline);
    if (maxDailyStudyMinutes > 0) {
      final days = studyPortionsByDay(block.start, block.end).toList();
      final limit = '$maxDailyStudyMinutes-minute';
      final totals = days.map(
        (portion) => _minutes(dailyMinutes[portion.day]!),
      );
      parts.add(
        days.length == 1
            ? 'This day has ${totals.single} of scheduled study with a $limit daily limit.'
            : 'This block spans ${days.length} days. The daily study totals '
                  'are ${totals.join(', ')} with a $limit daily limit.',
      );
    }

    if (checksPrerequisites && task.prerequisiteIds.isNotEmpty) {
      final completedCount = task.prerequisiteIds
          .where(completedIds.contains)
          .length;
      if (completedCount == task.prerequisiteIds.length) {
        parts.add('All prerequisites were already marked complete.');
      } else {
        parts.add('This was placed after its scheduled prerequisites finish.');
        if (completedCount > 0) {
          parts.add('The other prerequisites were already marked complete.');
        }
      }
    }

    if (bounded) {
      if (requiresStudyBreak(breakAfterMinutes, studyMinutes, task)) {
        parts.add(
          'A gap of at least ${_minutes(studyBreakDuration.inMinutes)} precedes '
          'this block because continuing would exceed your '
          '$breakAfterMinutes-minute study limit.',
        );
      }
      if (block.start.difference(previousEnd) >= studyBreakDuration) {
        studyMinutes = 0;
      }
      studyMinutes += duration;
      previousEnd = block.end;
    }
    explanations[task.id] = parts.join(' ');
  }
  return explanations;
}

String _minutes(int minutes) =>
    '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
