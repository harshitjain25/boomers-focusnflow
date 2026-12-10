import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/session_notification.dart';

void main() {
  final eventTime = DateTime.utc(2027, 1, 1, 14);

  Map<String, dynamic> sampleData({String id = 'notification_001'}) {
    return {
      'notificationId': id,
      'groupId': 'group_001',
      'sessionId': 'session_001',
      'recipientId': 'student_001',
      'actorId': 'owner_001',
      'type': 'SESSION_PROPOSED',
      'title': 'New study session',
      'body': 'A new session was proposed.',
      'sessionTitle': 'Computer Vision Review',
      'sessionVersion': 1,
      'occurredAt': Timestamp.fromDate(eventTime),
      'createdAt': Timestamp.fromDate(eventTime),
      'readAt': null,
    };
  }

  // Test 1
  test('Parses all supported notification types', () {
    final types = {
      'SESSION_PROPOSED': SessionNotificationType.proposed,

      'SESSION_ACCEPTED': SessionNotificationType.accepted,

      'SESSION_REVISED': SessionNotificationType.revised,
    };

    for (final entry in types.entries) {
      final data = sampleData();

      data['type'] = entry.key;

      final notification = SessionNotification.fromMap(
        'notification_001',
        data,
      );

      expect(notification, isNotNull);
      expect(notification!.type, entry.value);
      expect(notification.isUnread, isTrue);
    }
  });

  // Test 2
  test('Read notification preserves UTC timestamps', () {
    final data = sampleData();

    data['readAt'] = Timestamp.fromDate(
      eventTime.add(const Duration(minutes: 5)),
    );

    final notification = SessionNotification.fromMap('notification_001', data)!;

    expect(notification.isUnread, isFalse);
    expect(notification.occurredAt.isUtc, isTrue);
    expect(notification.createdAt.isUtc, isTrue);
    expect(notification.readAt!.isUtc, isTrue);
    expect(notification.occurredAt, eventTime);
  });

  // Test 3
  test('Unknown notification type is rejected', () {
    final data = sampleData();

    data['type'] = 'UNKNOWN_TYPE';

    expect(SessionNotification.fromMap('notification_001', data), isNull);
  });

  // Test 4
  test('Mismatched document identifier is rejected', () {
    expect(SessionNotification.fromMap('incorrect_id', sampleData()), isNull);
  });

  // Test 5
  test('Malformed notification timestamps are rejected', () {
    final data = sampleData();

    data['occurredAt'] = 'invalid timestamp';

    expect(SessionNotification.fromMap('notification_001', data), isNull);
  });

  // Test 6
  test('Invalid session version is rejected', () {
    final data = sampleData();

    data['sessionVersion'] = 0;

    expect(SessionNotification.fromMap('notification_001', data), isNull);
  });

  // Test 7
  test('Self-notifications are rejected', () {
    final data = sampleData();

    data['actorId'] = 'student_001';

    expect(SessionNotification.fromMap('notification_001', data), isNull);
  });

  // Test 8
  test('Notifications have stable newest-first ordering', () {
    final firstData = sampleData(id: 'notification_a');

    final secondData = sampleData(id: 'notification_b');

    final newestData = sampleData(id: 'notification_c');

    newestData['occurredAt'] = Timestamp.fromDate(
      eventTime.add(const Duration(minutes: 10)),
    );

    final notifications = [
      SessionNotification.fromMap('notification_a', firstData)!,

      SessionNotification.fromMap('notification_b', secondData)!,

      SessionNotification.fromMap('notification_c', newestData)!,
    ];

    notifications.sort(SessionNotification.compareNewestFirst);

    expect(notifications.map((item) => item.id).toList(), [
      'notification_c',
      'notification_b',
      'notification_a',
    ]);
  });
}
