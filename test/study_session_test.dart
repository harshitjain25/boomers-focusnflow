import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/study_session.dart';

void main() {
  final base = DateTime.utc(2026, 12, 10);

  DateTime at(int hour, [int minute = 0]) {
    return base.add(Duration(hours: hour, minutes: minute));
  }

  StudySession session({
    String id = 's1',
    String groupId = 'g1',
    String proposerId = 'owner',
    String title = 'Study Session',
    DateTime? start,
    DateTime? end,
    int version = 1,
    List<String> acceptedIds = const ['student'],
  }) {
    return StudySession(
      id: id,
      groupId: groupId,
      proposerId: proposerId,
      title: title,
      startAt: start ?? at(14),
      endAt: end ?? at(16),
      version: version,
      acceptedIds: acceptedIds,
    );
  }

  group('Study session validation', () {
    test('Valid session passes validation', () {
      expect(session().isValid, isTrue);
    });

    test('Empty title is rejected', () {
      expect(session(title: '   ').isValid, isFalse);
    });

    test('Oversized title is rejected', () {
      expect(session(title: List.filled(81, 'A').join()).isValid, isFalse);
    });

    test('End before start is rejected', () {
      expect(session(start: at(16), end: at(14)).isValid, isFalse);
    });

    test('Zero duration is rejected', () {
      expect(session(start: at(14), end: at(14)).isValid, isFalse);
    });

    test('Session shorter than 15 minutes is rejected', () {
      expect(session(start: at(14), end: at(14, 14)).isValid, isFalse);
    });

    test('Exactly 15 minutes is accepted', () {
      expect(session(start: at(14), end: at(14, 15)).isValid, isTrue);
    });

    test('Exactly three hours is accepted', () {
      expect(session(start: at(14), end: at(17)).isValid, isTrue);
    });

    test('Session longer than three hours is rejected', () {
      expect(session(start: at(14), end: at(17, 1)).isValid, isFalse);
    });

    test('Duplicate attendees are rejected', () {
      expect(session(acceptedIds: ['student', 'student']).isValid, isFalse);
    });

    test('Invalid version is rejected', () {
      expect(session(version: 0).isValid, isFalse);
    });
  });

  group('Time overlap detection', () {
    test('Partially overlapping sessions conflict', () {
      final a = session();
      final b = session(id: 's2', start: at(15), end: at(17));

      expect(a.overlaps(b), isTrue);
    });

    test('Identical time ranges conflict', () {
      expect(session().overlaps(session(id: 's2')), isTrue);
    });

    test('Contained session conflicts', () {
      final a = session();
      final b = session(id: 's2', start: at(14, 30), end: at(15));

      expect(a.overlaps(b), isTrue);
    });

    test('Back-to-back session is allowed', () {
      final a = session();
      final b = session(id: 's2', start: at(16), end: at(17));

      expect(a.overlaps(b), isFalse);
    });

    test('Session ending at existing start is allowed', () {
      final a = session();
      final b = session(id: 's2', start: at(13), end: at(14));

      expect(a.overlaps(b), isFalse);
    });

    test('Separated sessions do not overlap', () {
      final a = session();
      final b = session(id: 's2', start: at(17), end: at(18));

      expect(a.overlaps(b), isFalse);
    });

    test('Overnight overlap is detected', () {
      final a = session(start: at(23), end: at(25));

      final b = session(id: 's2', start: at(24), end: at(26));

      expect(a.overlaps(b), isTrue);
    });
  });

  group('Attendee and cross-group conflict detection', () {
    test('Same student across groups has a conflict', () {
      final existing = session(groupId: 'g1');

      final requested = session(
        id: 's2',
        groupId: 'g2',
        start: at(15),
        end: at(17),
      );

      expect(requested.conflictsFor('student', [existing]), isTrue);
    });

    test('Different attendees do not conflict', () {
      final existing = session(acceptedIds: ['another_student']);

      final requested = session(id: 's2', groupId: 'g2');

      expect(requested.conflictsFor('student', [existing]), isFalse);
    });

    test('Unaccepted proposals do not reserve time', () {
      final existing = session(acceptedIds: []);

      final requested = session(id: 's2');

      expect(requested.conflictsFor('student', [existing]), isFalse);
    });

    test('Same session does not conflict with itself', () {
      final existing = session();

      expect(existing.conflictsFor('student', [existing]), isFalse);
    });

    test('Same session ID in another group still conflicts', () {
      final existing = session(groupId: 'g1');
      final requested = session(groupId: 'g2');

      expect(requested.conflictsFor('student', [existing]), isTrue);
    });
  });

  group('Session status and permissions', () {
    test('No attendees means proposed status', () {
      expect(session(acceptedIds: []).status, StudySessionStatus.proposed);
    });

    test('Accepted attendees mean confirmed status', () {
      expect(session().status, StudySessionStatus.confirmed);
    });

    test('Only proposer can revise session', () {
      final value = session();

      expect(value.canRevise('owner'), isTrue);
      expect(value.canRevise('student'), isFalse);
    });
  });
}
