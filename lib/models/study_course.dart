class StudyCourse {
  final String id;
  final String code;
  final String name;
  final String semester;

  const StudyCourse({
    required this.id,
    required this.code,
    required this.name,
    required this.semester,
  });

  // Convert a Firestore document into a course.
  factory StudyCourse.fromMap(String id, Map<String, dynamic> data) {
    return StudyCourse(
      id: id,
      code: data['code'] is String ? data['code'] as String : '',
      name: data['name'] is String ? data['name'] as String : '',
      semester: data['semester'] is String ? data['semester'] as String : '',
    );
  }

  // Convert the course into a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {'code': code, 'name': name, 'semester': semester};
  }

  bool get isValid {
    return id.trim().isNotEmpty &&
        code.trim().isNotEmpty &&
        name.trim().isNotEmpty &&
        semester.trim().isNotEmpty;
  }

  String get displayName => '$code - $name';

  // Search using the course code or course name.
  bool matchesSearch(String query) {
    final normalizedQuery = query.trim().toLowerCase();

    if (normalizedQuery.isEmpty) {
      return true;
    }

    return code.toLowerCase().contains(normalizedQuery) ||
        name.toLowerCase().contains(normalizedQuery);
  }
}
