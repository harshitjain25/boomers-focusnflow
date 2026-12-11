import '../models/session_push_payload.dart';

enum SessionLinkStatus {
  allowed,
  invalidPayload,
  signedOut,
  membershipDenied,
  sessionUnavailable,
  accountChanged,
  verificationFailed,
}

class SessionLinkGuard {
  final String? Function() currentUserId;

  final Future<bool> Function(String groupId, String userId) verifyMembership;

  final Future<bool> Function(SessionPushPayload payload) verifySession;

  const SessionLinkGuard({
    required this.currentUserId,
    required this.verifyMembership,
    required this.verifySession,
  });

  Future<SessionLinkStatus> authorize(SessionPushPayload payload) async {
    if (!payload.isValid) {
      return SessionLinkStatus.invalidPayload;
    }

    final uid = currentUserId();

    if (uid == null || uid.isEmpty) {
      return SessionLinkStatus.signedOut;
    }

    try {
      // First verify current group membership.
      final member = await verifyMembership(payload.groupId, uid);

      if (currentUserId() != uid) {
        return SessionLinkStatus.accountChanged;
      }

      if (!member) {
        return SessionLinkStatus.membershipDenied;
      }

      // Check that the target session exists.
      final sessionExists = await verifySession(payload);

      if (currentUserId() != uid) {
        return SessionLinkStatus.accountChanged;
      }

      if (!sessionExists) {
        return SessionLinkStatus.sessionUnavailable;
      }

      // Recheck membership after the session lookup.
      final stillMember = await verifyMembership(payload.groupId, uid);

      if (currentUserId() != uid) {
        return SessionLinkStatus.accountChanged;
      }

      if (!stillMember) {
        return SessionLinkStatus.membershipDenied;
      }

      return SessionLinkStatus.allowed;
    } catch (_) {
      if (currentUserId() != uid) {
        return SessionLinkStatus.accountChanged;
      }

      // Fail closed if Firestore cannot
      // confirm current access.
      return SessionLinkStatus.verificationFailed;
    }
  }
}
