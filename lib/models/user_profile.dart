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

class UserProfile {
  final String uid;
  final String displayName;
  final List<String> courseIds;
  final bool allowGroupContact;
  final List<StudyWindow> availability;

  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.courseIds,
    required this.allowGroupContact,
    required this.availability,
  });

  factory UserProfile.fromMap(String uid, Map<String, dynamic> map) {
    return UserProfile(
      uid: uid,
      displayName: map['displayName'] as String? ?? '',
      courseIds: (map['courseIds'] as List? ?? []).whereType<String>().toList(),
      allowGroupContact: map['allowGroupContact'] == true,
      availability: (map['availability'] as List? ?? [])
          .map(
            (item) =>
                StudyWindow.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'courseIds': courseIds,
      'allowGroupContact': allowGroupContact,
      'availability': availability.map((window) => window.toMap()).toList(),
    };
  }
}
