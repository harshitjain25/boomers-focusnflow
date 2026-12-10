enum GroupRole { owner, member }

class StudyGroup {
  final String id;
  final String courseId;
  final String name;
  final int capacity;
  final int memberCount;
  final int membershipVersion;

  // Proposed application limits.
  static const int minimumCapacity = 2;
  static const int maximumCapacity = 20;
  static const int maximumNameLength = 80;

  const StudyGroup({
    required this.id,
    required this.courseId,
    required this.name,
    required this.capacity,
    required this.memberCount,
    this.membershipVersion = 0,
  });

  // Parse discoverable group information from Firestore.
  factory StudyGroup.fromMap(String id, Map<String, dynamic> data) {
    return StudyGroup(
      id: id,
      courseId: data['courseId'] is String ? data['courseId'] as String : '',
      name: data['name'] is String ? data['name'] as String : '',
      capacity: data['capacity'] is int ? data['capacity'] as int : 0,
      memberCount: data['memberCount'] is int ? data['memberCount'] as int : -1,
      membershipVersion: data['membershipVersion'] is int
          ? data['membershipVersion'] as int
          : -1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'name': name.trim(),
      'capacity': capacity,
      'memberCount': memberCount,
      'membershipVersion': membershipVersion,
    };
  }

  // Validate a proposed group name.
  static bool isValidName(String name) {
    final trimmedName = name.trim();

    return trimmedName.isNotEmpty && trimmedName.length <= maximumNameLength;
  }

  // Validate the proposed capacity.
  static bool isValidCapacity(int capacity) {
    return capacity >= minimumCapacity && capacity <= maximumCapacity;
  }

  // Check whether the group data is internally consistent.
  bool get isValid {
    return id.trim().isNotEmpty &&
        courseId.trim().isNotEmpty &&
        isValidName(name) &&
        isValidCapacity(capacity) &&
        memberCount >= 1 &&
        memberCount <= capacity &&
        membershipVersion >= 0;
  }

  bool get isFull {
    return isValid && memberCount == capacity;
  }

  int get availableSpots {
    if (!isValid) {
      return 0;
    }

    return capacity - memberCount;
  }

  // Local eligibility check for the UI.
  // Actual membership permission will be enforced by
  // Firestore transactions and security rules.
  bool canJoin({required bool isAlreadyMember}) {
    return isValid && !isAlreadyMember && availableSpots > 0;
  }

  bool belongsToCourse(String selectedCourseId) {
    return courseId == selectedCourseId;
  }

  bool matchesSearch(String query) {
    final normalizedQuery = query.trim().toLowerCase();

    if (normalizedQuery.isEmpty) {
      return true;
    }

    return name.toLowerCase().contains(normalizedQuery);
  }
}

class GroupMembership {
  final String userId;
  final GroupRole role;

  const GroupMembership({required this.userId, required this.role});

  bool get isOwner => role == GroupRole.owner;

  // Owners may remove ordinary members, not themselves
  // or another owner.
  bool canRemove(GroupMembership target) {
    return isOwner &&
        userId.isNotEmpty &&
        target.userId.isNotEmpty &&
        userId != target.userId &&
        target.role == GroupRole.member;
  }
}
