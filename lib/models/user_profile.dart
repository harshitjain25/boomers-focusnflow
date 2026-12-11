class StudyWindow {
  final int weekday;
  final int startMinute;
  final int endMinute;

  const StudyWindow({
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
  });

  Map<String, dynamic> toMap() {
    return {
      'weekday': weekday,
      'startMinute': startMinute,
      'endMinute': endMinute,
    };
  }

  factory StudyWindow.fromMap(Map<String, dynamic> map) {
    return StudyWindow(
      weekday: map['weekday'] as int,
      startMinute: map['startMinute'] as int,
      endMinute: map['endMinute'] as int,
    );
  }
}

const dailyStudyLimitOptions = <int, String>{
  0: 'No limit',
  30: '30 minutes',
  60: '1 hour',
  120: '2 hours',
  180: '3 hours',
  240: '4 hours',
  360: '6 hours',
  480: '8 hours',
};

class UserProfile {
  final String uid;
  final String displayName;
  final List<String> courseIds;
  final bool allowGroupContact;
  final List<StudyWindow> availability;
  final List<StudyWindow> classBlocks;
  final int breakAfterMinutes;
  final int maxDailyStudyMinutes;

  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.courseIds,
    required this.allowGroupContact,
    required this.availability,
    this.classBlocks = const [],
    this.breakAfterMinutes = 0,
    this.maxDailyStudyMinutes = 0,
  });

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    List<StudyWindow> readWindows(String field) {
      return (map[field] as List? ?? const [])
          .map(
            (item) =>
                StudyWindow.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    }

    final savedBreak = map['breakAfterMinutes'];
    final savedLimit = map['maxDailyStudyMinutes'];

    return UserProfile(
      uid: uid,
      displayName: map['displayName'] as String? ?? '',
      courseIds: (map['courseIds'] as List? ?? []).whereType<String>().toList(),
      allowGroupContact: map['allowGroupContact'] == true,
      availability: readWindows('availability'),
      classBlocks: readWindows('classBlocks'),
      maxDailyStudyMinutes:
          savedLimit is int && dailyStudyLimitOptions.containsKey(savedLimit)
          ? savedLimit
          : 0,
      breakAfterMinutes:
          savedBreak is int && const [30, 60, 90].contains(savedBreak)
          ? savedBreak
          : 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'courseIds': courseIds,
      'allowGroupContact': allowGroupContact,
      'availability': availability.map((window) => window.toMap()).toList(),
      'classBlocks': classBlocks.map((window) => window.toMap()).toList(),
      'breakAfterMinutes': breakAfterMinutes,
      'maxDailyStudyMinutes': maxDailyStudyMinutes,
    };
  }

  List<StudyWindow> get schedulingAvailability {
    var free = [...availability];

    for (final classBlock in classBlocks) {
      final remaining = <StudyWindow>[];

      for (final window in free) {
        if (window.weekday != classBlock.weekday ||
            classBlock.endMinute <= window.startMinute ||
            classBlock.startMinute >= window.endMinute) {
          remaining.add(window);
          continue;
        }

        if (window.startMinute < classBlock.startMinute) {
          remaining.add(
            StudyWindow(
              weekday: window.weekday,
              startMinute: window.startMinute,
              endMinute: classBlock.startMinute,
            ),
          );
        }

        if (classBlock.endMinute < window.endMinute) {
          remaining.add(
            StudyWindow(
              weekday: window.weekday,
              startMinute: classBlock.endMinute,
              endMinute: window.endMinute,
            ),
          );
        }
      }

      free = remaining;
    }

    return free;
  }
}
