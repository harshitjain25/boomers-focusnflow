import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/session_notification.dart';
import 'package:focus_n_flow/services/notification_service.dart';
import 'package:focus_n_flow/services/study_session_service.dart';
import 'package:focus_n_flow/screens/notifications_screen.dart';

SessionNotification sampleNotification({
  String id = 'notification_001',
  bool read = false,
}) {
  final time = DateTime.utc(2027, 1, 1, 14);

  return SessionNotification(
    id: id,
    groupId: 'group_001',
    sessionId: 'session_001',
    recipientId: 'student_001',
    actorId: 'owner_001',
    type: SessionNotificationType.proposed,
    title: 'New study session',
    body: 'A new Computer Vision session was proposed.',
    sessionTitle: 'Computer Vision Review',
    sessionVersion: 1,
    occurredAt: time,
    createdAt: time,
    readAt: read ? time : null,
  );
}

class FakeNotificationService implements NotificationService {
  List<SessionNotification> notifications;

  final SessionAccess initialAccess;

  final bool cached;
  final bool pending;

  int markReadCalls = 0;
  int inboxListenCalls = 0;

  String? lastReadId;

  final _accessController = StreamController<SessionAccess>.broadcast();

  final _inboxController = StreamController<NotificationSnapshot>.broadcast();

  FakeNotificationService({
    List<SessionNotification> notifications = const [],
    this.initialAccess = SessionAccess.member,
    this.cached = false,
    this.pending = false,
  }) : notifications = List.of(notifications);

  @override
  String? get currentUserId => 'student_001';

  @override
  bool get isAvailable => true;

  @override
  Stream<String?> watchAuthUserId() {
    return Stream.value(currentUserId);
  }

  @override
  Stream<SessionAccess> watchAccess(String groupId) async* {
    yield initialAccess;

    yield* _accessController.stream;
  }

  NotificationSnapshot _snapshot() {
    return NotificationSnapshot(
      notifications: notifications,
      isFromCache: cached,
      hasPendingWrites: pending,
    );
  }

  @override
  Stream<NotificationSnapshot> watchInbox(String groupId) async* {
    inboxListenCalls++;

    yield _snapshot();

    yield* _inboxController.stream;
  }

  @override
  Future<void> markRead({
    required String groupId,
    required String notificationId,
  }) async {
    markReadCalls++;

    lastReadId = notificationId;

    notifications = notifications.map((item) {
      if (item.id != notificationId || !item.isUnread) {
        return item;
      }

      return SessionNotification(
        id: item.id,
        groupId: item.groupId,
        sessionId: item.sessionId,
        recipientId: item.recipientId,
        actorId: item.actorId,
        type: item.type,
        title: item.title,
        body: item.body,
        sessionTitle: item.sessionTitle,
        sessionVersion: item.sessionVersion,
        occurredAt: item.occurredAt,
        createdAt: item.createdAt,
        readAt: DateTime.now().toUtc(),
      );
    }).toList();

    _inboxController.add(_snapshot());
  }

  void revokeMembership() {
    _accessController.add(SessionAccess.nonMember);
  }

  Future<void> close() async {
    await _accessController.close();
    await _inboxController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }
}

void main() {
  Future<void> loadScreen(
    WidgetTester tester,
    FakeNotificationService service, {
    WidgetBuilder? sessionsBuilder,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      await service.close();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          groupId: 'group_001',
          groupName: 'Computer Vision Group',
          service: service,
          sessionsBuilder: sessionsBuilder,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // Test 1
  testWidgets('Empty inbox is displayed correctly', (tester) async {
    final service = FakeNotificationService();

    await loadScreen(tester, service);

    expect(find.text('No notifications yet.'), findsOneWidget);

    expect(find.text('0 unread'), findsOneWidget);
  });

  // Test 2
  testWidgets('Notification and unread count are displayed', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
    );

    await loadScreen(tester, service);

    expect(find.text('New study session'), findsOneWidget);

    expect(find.text('1 unread'), findsOneWidget);

    expect(find.text('Unread'), findsOneWidget);

    expect(find.text('Mark as Read'), findsOneWidget);
  });

  // Test 3
  testWidgets('Mark as read updates the unread count', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
    );

    await loadScreen(tester, service);

    await tester.tap(find.text('Mark as Read'));

    await tester.pumpAndSettle();

    expect(service.markReadCalls, 1);

    expect(service.lastReadId, 'notification_001');

    expect(find.text('0 unread'), findsOneWidget);

    expect(find.text('Read'), findsOneWidget);

    expect(find.text('Mark as Read'), findsNothing);

    // UI updates must not recreate the listener.
    expect(service.inboxListenCalls, 1);
  });

  // Test 4
  testWidgets('Cached private notifications are hidden', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
      cached: true,
    );

    await loadScreen(tester, service);

    expect(find.text('New study session'), findsNothing);

    expect(
      find.text('Reconnect to verify your notifications.'),
      findsOneWidget,
    );
  });

  // Test 5
  testWidgets('Nonmembers cannot access the inbox', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
      initialAccess: SessionAccess.nonMember,
    );

    await loadScreen(tester, service);

    expect(find.text('New study session'), findsNothing);

    expect(
      find.text('You no longer have access to these notifications.'),
      findsOneWidget,
    );

    expect(service.inboxListenCalls, 0);
  });

  // Test 6
  testWidgets('Membership revocation clears private data', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
    );

    await loadScreen(tester, service);

    expect(find.text('New study session'), findsOneWidget);

    service.revokeMembership();

    await tester.pumpAndSettle();

    expect(find.text('New study session'), findsNothing);

    expect(find.text('Mark as Read'), findsNothing);

    expect(
      find.text('You no longer have access to these notifications.'),
      findsOneWidget,
    );
  });

  // Test 7
  testWidgets('Pending notification data is hidden', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification()],
      pending: true,
    );

    await loadScreen(tester, service);

    expect(find.text('New study session'), findsNothing);

    expect(find.text('Mark as Read'), findsNothing);
  });

  // Test 8
  testWidgets('View Study Sessions opens the provided screen', (tester) async {
    final service = FakeNotificationService(
      notifications: [sampleNotification(read: true)],
    );

    await loadScreen(
      tester,
      service,
      sessionsBuilder: (_) => const Scaffold(
        body: Center(child: Text('Study Sessions Destination')),
      ),
    );

    await tester.tap(find.text('View Study Sessions'));

    await tester.pumpAndSettle();

    expect(find.text('Study Sessions Destination'), findsOneWidget);

    expect(service.markReadCalls, 0);
  });
}
