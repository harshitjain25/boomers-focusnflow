import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/study_session.dart';
import 'package:focus_n_flow/services/study_session_service.dart';
import 'package:focus_n_flow/screens/study_sessions_screen.dart';

class FakeStudySessionService implements StudySessionService {
  final List<StudySession> sessions;
  final SessionAccess access;
  final bool cached;
  final String resultCode;

  int submitCalls = 0;
  int checkCalls = 0;

  String? lastAction;
  String? lastSessionId;
  int? lastVersion;
  String? lastTitle;

  FakeStudySessionService({
    this.sessions = const [],
    this.access = SessionAccess.member,
    this.cached = false,
    this.resultCode = 'SESSION_ACCEPTED',
  });

  @override
  String? get currentUserId => 'student_001';

  @override
  bool get isAvailable => true;

  @override
  Stream<String?> watchAuthUserId() {
    return Stream.value(currentUserId);
  }

  @override
  Stream<SessionAccess> watchAccess(String groupId) {
    return Stream.value(access);
  }

  @override
  Stream<SessionSnapshot> watchSessions(String groupId) {
    return Stream.value(
      SessionSnapshot(
        sessions: sessions,
        isFromCache: cached,
        hasPendingWrites: false,
      ),
    );
  }

  @override
  String newRequestId(String groupId) {
    return 'request_001';
  }

  @override
  Future<SessionRequestResult> submitRequest({
    required String groupId,
    required String requestId,
    required String action,
    required String sessionId,
    required int expectedVersion,
    String title = '',
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    submitCalls++;

    lastAction = action;
    lastSessionId = sessionId;
    lastVersion = expectedVersion;
    lastTitle = title;

    final status = resultCode == 'PENDING'
        ? SessionRequestStatus.pending
        : resultCode == 'TIME_CONFLICT'
        ? SessionRequestStatus.rejected
        : SessionRequestStatus.applied;

    return SessionRequestResult(
      requestId: requestId,
      status: status,
      resultCode: resultCode,
    );
  }

  @override
  Future<SessionRequestResult> checkRequest({
    required String groupId,
    required String requestId,
  }) async {
    checkCalls++;

    return SessionRequestResult(
      requestId: requestId,
      status: SessionRequestStatus.applied,
      resultCode: 'SESSION_ACCEPTED',
    );
  }
}

void main() {
  StudySession sampleSession({
    String proposerId = 'owner_001',
    List<String> acceptedIds = const [],
  }) {
    final start = DateTime.now().toUtc().add(const Duration(days: 1));

    return StudySession(
      id: 'session_001',
      groupId: 'group_001',
      proposerId: proposerId,
      title: 'Computer Vision Review',
      startAt: start,
      endAt: start.add(const Duration(hours: 1)),
      version: 1,
      acceptedIds: acceptedIds,
    );
  }

  Future<void> loadScreen(
    WidgetTester tester,
    FakeStudySessionService service,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: StudySessionsScreen(
          groupId: 'group_001',
          groupName: 'Computer Vision Group',
          service: service,
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  // Test 1: Correct UTC timestamp parsing.
  test('Firestore timestamps are parsed into UTC', () {
    final start = DateTime.utc(2027, 1, 1, 14);

    final session = StudySessionService.parseSession(
      'session_001',
      'group_001',
      {
        'groupId': 'group_001',
        'proposerId': 'owner_001',
        'title': 'Study Session',
        'startAt': Timestamp.fromDate(start),
        'endAt': Timestamp.fromDate(start.add(const Duration(hours: 1))),
        'version': 1,
        'acceptedIds': ['student_001'],
      },
    );

    expect(session, isNotNull);
    expect(session!.startAt, start);
    expect(session.startAt.isUtc, isTrue);
  });

  // Test 2: Invalid document handling.
  test('Malformed session documents are rejected', () {
    final session = StudySessionService.parseSession(
      'session_001',
      'group_001',
      {
        'groupId': 'group_001',
        'title': 'Invalid session',
        'startAt': 'Invalid timestamp',
      },
    );

    expect(session, isNull);
  });

  // Test 3: Session discovery.
  testWidgets('Upcoming study sessions are displayed', (tester) async {
    final service = FakeStudySessionService(sessions: [sampleSession()]);

    await loadScreen(tester, service);

    expect(find.text('Computer Vision Review'), findsOneWidget);

    expect(find.text('Accept Session'), findsOneWidget);

    expect(find.text('Version 1'), findsOneWidget);
  });

  // Test 4: Successful acceptance.
  testWidgets('Session acceptance shows backend success', (tester) async {
    final service = FakeStudySessionService(sessions: [sampleSession()]);

    await loadScreen(tester, service);

    await tester.tap(find.text('Accept Session'));
    await tester.pumpAndSettle();

    expect(service.submitCalls, 1);
    expect(service.lastAction, 'accept');
    expect(service.lastSessionId, 'session_001');
    expect(service.lastVersion, 1);

    expect(
      find.text('Session accepted. Your time is reserved.'),
      findsOneWidget,
    );
  });

  // Test 5: Cross-group conflict error.
  testWidgets('Scheduling conflict displays rejection', (tester) async {
    final service = FakeStudySessionService(
      sessions: [sampleSession()],
      resultCode: 'TIME_CONFLICT',
    );

    await loadScreen(tester, service);

    await tester.tap(find.text('Accept Session'));
    await tester.pumpAndSettle();

    expect(find.text('Request rejected'), findsOneWidget);

    expect(find.textContaining('conflicts with another'), findsOneWidget);
  });

  // Test 6: Pending request status.
  testWidgets('Pending request can be checked without resubmission', (
    tester,
  ) async {
    final service = FakeStudySessionService(
      sessions: [sampleSession()],
      resultCode: 'PENDING',
    );

    await loadScreen(tester, service);

    await tester.tap(find.text('Accept Session'));
    await tester.pumpAndSettle();

    expect(find.text('Request pending'), findsOneWidget);

    await tester.tap(find.text('Check Request Status'));

    await tester.pumpAndSettle();

    expect(service.submitCalls, 1);
    expect(service.checkCalls, 1);

    expect(find.text('Request applied'), findsOneWidget);
  });

  // Test 7: Membership access control.
  testWidgets('Nonmember cannot access session information', (tester) async {
    final service = FakeStudySessionService(
      sessions: [sampleSession()],
      access: SessionAccess.nonMember,
    );

    await loadScreen(tester, service);

    expect(find.text('Computer Vision Review'), findsNothing);

    expect(find.text('Accept Session'), findsNothing);

    expect(
      find.text('You no longer have access to these sessions.'),
      findsOneWidget,
    );
  });

  // Test 8: Cached information is hidden.
  testWidgets('Cached session information is hidden', (tester) async {
    final service = FakeStudySessionService(
      sessions: [sampleSession()],
      cached: true,
    );

    await loadScreen(tester, service);

    expect(find.text('Computer Vision Review'), findsNothing);

    expect(
      find.text('Reconnect to verify the latest study sessions.'),
      findsOneWidget,
    );
  });

  // Test 9: Session revision.
  testWidgets('Proposer can open session revision editor', (tester) async {
    final service = FakeStudySessionService(
      sessions: [sampleSession(proposerId: 'student_001')],
    );

    await loadScreen(tester, service);

    await tester.tap(find.text('Revise Session'));
    await tester.pumpAndSettle();

    expect(find.text('Update study session'), findsOneWidget);

    final field = tester.widget<TextFormField>(find.byType(TextFormField));

    expect(field.controller?.text, 'Computer Vision Review');
  });

  // Test 10: Proposal form validation.
  testWidgets('Session proposal validates title and submits draft', (
    tester,
  ) async {
    final service = FakeStudySessionService(resultCode: 'SESSION_CREATED');

    await loadScreen(tester, service);

    await tester.tap(find.text('Propose Session'));
    await tester.pumpAndSettle();

    final submitButton = find.ancestor(
      of: find.text('Propose Session'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );

    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid session title.'), findsOneWidget);

    expect(service.submitCalls, 0);

    await tester.enterText(
      find.byType(TextFormField),
      'Final Exam Study Session',
    );

    FocusManager.instance.primaryFocus?.unfocus();

    await tester.pumpAndSettle();

    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(service.submitCalls, 1);
    expect(service.lastAction, 'propose');
    expect(service.lastVersion, 0);
    expect(service.lastSessionId, 'request_001');
    expect(service.lastTitle, 'Final Exam Study Session');

    expect(find.text('Study session proposed successfully.'), findsOneWidget);
  });
}
