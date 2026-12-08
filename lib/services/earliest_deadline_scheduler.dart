import '../models/study_task.dart';
import '../models/user_profile.dart';

typedef ScheduledStudyBlock = ({StudyTask task, DateTime start, DateTime end});

typedef _TimeRange = ({DateTime start, DateTime end});

class StudySchedule {
  const StudySchedule({required this.blocks, required this.unscheduled});

  final List<ScheduledStudyBlock> blocks;
  final List<StudyTask> unscheduled;
}

StudySchedule scheduleByEarliestDeadline({
  required Iterable<StudyTask> tasks,
  required List<StudyWindow> availability,
  required DateTime now,
  bool prioritizeBySlack = false,
}) {
  final free = _nextSevenDays(availability, now.toLocal());
  final pending = tasks.where((task) => !task.completed).toList()
    ..sort((first, second) {
      if (prioritizeBySlack) {
        final firstSlack =
            first.dueAt.difference(now).inMinutes - first.durationMinutes;
        final secondSlack =
            second.dueAt.difference(now).inMinutes - second.durationMinutes;
        final bySlack = firstSlack.compareTo(secondSlack);
        if (bySlack != 0) return bySlack;
      }
      final byDeadline = first.dueAt.compareTo(second.dueAt);
      return byDeadline == 0 ? first.id.compareTo(second.id) : byDeadline;
    });
  final blocks = <ScheduledStudyBlock>[];
  final unscheduled = <StudyTask>[];

  for (final task in pending) {
    final index = free.indexWhere((window) {
      final cutoff = window.end.isBefore(task.dueAt) ? window.end : task.dueAt;
      return task.durationMinutes > 0 &&
          cutoff.difference(window.start).inMinutes >= task.durationMinutes;
    });
    if (index == -1) {
      unscheduled.add(task);
      continue;
    }

    final window = free[index];
    final end = window.start.add(Duration(minutes: task.durationMinutes));
    blocks.add((task: task, start: window.start, end: end));
    if (end.isAtSameMomentAs(window.end)) {
      free.removeAt(index);
    } else {
      free[index] = (start: end, end: window.end);
    }
  }

  blocks.sort((first, second) => first.start.compareTo(second.start));
  return StudySchedule(blocks: blocks, unscheduled: unscheduled);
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
