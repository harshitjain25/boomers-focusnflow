import 'package:flutter_test/flutter_test.dart';

import 'package:focus_n_flow/models/session_push_payload.dart';

import 'package:focus_n_flow/services/push_event_deduplicator.dart';

import 'package:focus_n_flow/services/session_link_guard.dart';

void main() {
  Map<String, dynamic> validData() {
    return {
      'type': 'SESSION_PROPOSED',
      'eventId': 'event_001',
      'groupId': 'group_001',
      'sessionId': 'session_001',
      'sessionVersion': '1',
    };
  }

  SessionPushPayload payload({String eventId = 'event_001'}) {
    return SessionPushPayload.fromData({...validData(), 'eventId': eventId})!;
  }

  SessionLinkGuard guard({
    String? Function()? user,

    Future<bool> Function(String, String)? membership,

    Future<bool> Function(SessionPushPayload)? session,
  }) {
    return SessionLinkGuard(
      currentUserId: user ?? () => 'student_001',

      verifyMembership: membership ?? (groupId, uid) async => true,

      verifySession: session ?? (payload) async => true,
    );
  }

  // ==========================================
  // Payload validation — 8 tests
  // ==========================================

  group('Session push payload', () {
    test('Valid proposal payload is parsed', () {
      final result = SessionPushPayload.fromData(validData());

      expect(result, isNotNull);

      expect(result!.type, SessionPushType.proposed);

      expect(result.eventId, 'event_001');

      expect(result.groupId, 'group_001');

      expect(result.sessionId, 'session_001');

      expect(result.sessionVersion, 1);

      expect(result.isValid, isTrue);
    });

    test('Accepted and revised events are supported', () {
      final accepted = SessionPushPayload.fromData({
        ...validData(),
        'type': 'SESSION_ACCEPTED',
      });

      final revised = SessionPushPayload.fromData({
        ...validData(),
        'type': 'SESSION_REVISED',
        'sessionVersion': '2',
      });

      expect(accepted?.type, SessionPushType.accepted);

      expect(revised?.type, SessionPushType.revised);

      expect(revised?.sessionVersion, 2);
    });

    test('Missing required fields are rejected', () {
      for (final field in validData().keys) {
        final data = validData();

        data.remove(field);

        expect(
          SessionPushPayload.fromData(data),
          isNull,
          reason: 'Missing $field',
        );
      }
    });

    test('Unsupported event types are rejected', () {
      final result = SessionPushPayload.fromData({
        ...validData(),
        'type': 'UNKNOWN_EVENT',
      });

      expect(result, isNull);
    });

    test('Unsafe and oversized identifiers are rejected', () {
      for (final field in ['eventId', 'groupId', 'sessionId']) {
        for (final value in [
          '',
          '../private',
          'groups/another',
          'invalid id',
          List.filled(129, 'a').join(),
        ]) {
          expect(
            SessionPushPayload.fromData({...validData(), field: value}),
            isNull,
          );
        }
      }
    });

    test('Invalid session versions are rejected', () {
      for (final version in ['0', '-1', '1.5', 'abc', '01', '2147483648', '']) {
        expect(
          SessionPushPayload.fromData({
            ...validData(),
            'sessionVersion': version,
          }),
          isNull,
        );
      }
    });

    test('Unexpected field types are rejected', () {
      expect(
        SessionPushPayload.fromData({...validData(), 'groupId': 123}),
        isNull,
      );

      expect(
        SessionPushPayload.fromData({...validData(), 'sessionVersion': 1}),
        isNull,
      );
    });

    test('Payload supports serialization round trip', () {
      final original = payload();

      final parsed = SessionPushPayload.fromData(original.toData());

      expect(parsed?.toData(), original.toData());
    });
  });

  // ==========================================
  // Deduplication — 5 tests
  // ==========================================

  group('Push event deduplication', () {
    test('First notification is accepted', () {
      final deduplicator = PushEventDeduplicator();

      expect(deduplicator.accept(payload(), PushInteraction.received), isTrue);
    });

    test('Duplicate notification is ignored', () {
      final deduplicator = PushEventDeduplicator();

      final event = payload();

      expect(deduplicator.accept(event, PushInteraction.received), isTrue);

      expect(deduplicator.accept(event, PushInteraction.received), isFalse);
    });

    test('Receipt and opening are tracked separately', () {
      final deduplicator = PushEventDeduplicator();

      final event = payload();

      expect(deduplicator.accept(event, PushInteraction.received), isTrue);

      expect(deduplicator.accept(event, PushInteraction.opened), isTrue);

      expect(deduplicator.accept(event, PushInteraction.opened), isFalse);
    });

    test('Processed history remains bounded', () {
      final deduplicator = PushEventDeduplicator(maximumEvents: 2);

      for (final id in ['event_001', 'event_002', 'event_003']) {
        deduplicator.accept(payload(eventId: id), PushInteraction.received);
      }

      expect(deduplicator.processedCount, 2);

      expect(
        deduplicator.hasProcessed(
          payload(eventId: 'event_001'),
          PushInteraction.received,
        ),
        isFalse,
      );
    });

    test('Processed history can be cleared', () {
      final deduplicator = PushEventDeduplicator();

      deduplicator.accept(payload(), PushInteraction.opened);

      deduplicator.clear();

      expect(deduplicator.processedCount, 0);

      expect(deduplicator.accept(payload(), PushInteraction.opened), isTrue);
    });
  });

  // ==========================================
  // Secure authorization — 8 tests
  // ==========================================

  group('Session link authorization', () {
    test('Current member can access an existing session', () async {
      final result = await guard().authorize(payload());

      expect(result, SessionLinkStatus.allowed);
    });

    test('Signed-out user cannot access session', () async {
      final result = await guard(user: () => null).authorize(payload());

      expect(result, SessionLinkStatus.signedOut);
    });

    test('Nonmember cannot access session', () async {
      var sessionChecks = 0;

      final result = await guard(
        membership: (_, _) async => false,

        session: (_) async {
          sessionChecks++;

          return true;
        },
      ).authorize(payload());

      expect(result, SessionLinkStatus.membershipDenied);

      expect(sessionChecks, 0);
    });

    test('Missing session is rejected', () async {
      final result = await guard(session: (_) async => false)
          .authorize(payload());

      expect(result, SessionLinkStatus.sessionUnavailable);
    });

    test('Membership removal during verification is detected', () async {
      var membershipChecks = 0;

      final result = await guard(
        membership: (_, _) async {
          membershipChecks++;

          return membershipChecks == 1;
        },
      ).authorize(payload());

      expect(result, SessionLinkStatus.membershipDenied);

      expect(membershipChecks, 2);
    });

    test('Account change during verification is detected', () async {
      String? uid = 'student_001';

      final result = await guard(
        user: () => uid,

        membership: (_, _) async {
          uid = 'student_002';

          return true;
        },
      ).authorize(payload());

      expect(result, SessionLinkStatus.accountChanged);
    });

    test('Connection failure blocks navigation', () async {
      final result = await guard(
        membership: (_, _) async {
          throw Exception('Firestore unavailable');
        },
      ).authorize(payload());

      expect(result, SessionLinkStatus.verificationFailed);
    });

    test('Invalid payload is rejected before lookup', () async {
      const invalid = SessionPushPayload(
        type: SessionPushType.proposed,
        eventId: '',
        groupId: 'group_001',
        sessionId: 'session_001',
        sessionVersion: 1,
      );

      var membershipChecks = 0;

      final result = await guard(
        membership: (_, _) async {
          membershipChecks++;

          return true;
        },
      ).authorize(invalid);

      expect(result, SessionLinkStatus.invalidPayload);

      expect(membershipChecks, 0);
    });
  });
}
