enum StudySessionStatus { proposed, confirmed }

class StudySession {
  final String id;
  final String groupId;
  final String proposerId;
  final String title;

  final DateTime startAt;
  final DateTime endAt;

  final int version;
  final List<String> acceptedIds;

  static const int maximumTitleLength = 80;
  static const Duration minimumDuration = Duration(minutes: 15);
  static const Duration maximumDuration = Duration(hours: 3);

  StudySession({
    required this.id,
    required this.groupId,
    required this.proposerId,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.version,
    required List<String> acceptedIds,
  }) : acceptedIds = List.unmodifiable(acceptedIds);

  Duration get duration => endAt.difference(startAt);

  StudySessionStatus get status {
    return acceptedIds.isEmpty
        ? StudySessionStatus.proposed
        : StudySessionStatus.confirmed;
  }

  static bool isValidTitle(String title) {
    final cleanTitle = title.trim();

    return cleanTitle.isNotEmpty && cleanTitle.length <= maximumTitleLength;
  }

  static bool isValidTimeRange(DateTime start, DateTime end) {
    final duration = end.difference(start);

    return duration >= minimumDuration && duration <= maximumDuration;
  }

  bool get isValid {
    return id.isNotEmpty &&
        groupId.isNotEmpty &&
        proposerId.isNotEmpty &&
        version >= 1 &&
        isValidTitle(title) &&
        isValidTimeRange(startAt, endAt) &&
        acceptedIds.every((id) => id.isNotEmpty) &&
        acceptedIds.toSet().length == acceptedIds.length;
  }

  bool hasAccepted(String uid) {
    return acceptedIds.contains(uid);
  }

  bool canRevise(String uid) {
    return isValid && proposerId == uid;
  }

  bool overlaps(StudySession other) {
    return rangesOverlap(startAt, endAt, other.startAt, other.endAt);
  }

  static bool rangesOverlap(
    DateTime firstStart,
    DateTime firstEnd,
    DateTime secondStart,
    DateTime secondEnd,
  ) {
    return firstStart.isBefore(firstEnd) &&
        secondStart.isBefore(secondEnd) &&
        firstStart.isBefore(secondEnd) &&
        secondStart.isBefore(firstEnd);
  }

  // Local preview only. The trusted backend performs
  // the authoritative conflict check.
  bool conflictsFor(String uid, Iterable<StudySession> existingSessions) {
    return existingSessions.any((existing) {
      final sameSession = existing.groupId == groupId && existing.id == id;

      return !sameSession &&
          existing.isValid &&
          existing.hasAccepted(uid) &&
          overlaps(existing);
    });
  }
}
