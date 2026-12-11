import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'session_link_guard.dart';

class FirebaseSessionLinkGuard {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  const FirebaseSessionLinkGuard({required this.firestore, required this.auth});

  SessionLinkGuard create() {
    return SessionLinkGuard(
      currentUserId: () => auth.currentUser?.uid,

      verifyMembership: (groupId, userId) async {
        _verifyEnvironment();

        if (auth.currentUser?.uid != userId) {
          return false;
        }

        final snapshot = await firestore
            .collection('groups')
            .doc(groupId)
            .collection('members')
            .doc(userId)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 5));

        if (!snapshot.exists ||
            snapshot.metadata.isFromCache ||
            snapshot.metadata.hasPendingWrites) {
          return false;
        }

        final role = snapshot.data()?['role'];

        return role == 'owner' || role == 'member';
      },

      verifySession: (payload) async {
        _verifyEnvironment();

        final snapshot = await firestore
            .collection('groups')
            .doc(payload.groupId)
            .collection('sessions')
            .doc(payload.sessionId)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 5));

        if (!snapshot.exists ||
            snapshot.metadata.isFromCache ||
            snapshot.metadata.hasPendingWrites) {
          return false;
        }

        final data = snapshot.data();

        final version = data?['version'];

        return data?['groupId'] == payload.groupId &&
            version is int &&
            version >= payload.sessionVersion;
      },
    );
  }

  void _verifyEnvironment() {
    // Session scheduling currently operates
    // exclusively in the local Firebase demo.
    if (firestore.app.options.projectId != 'demo-focusnflow' ||
        firestore.app.name != 'focusnflow-local' ||
        auth.app.name != firestore.app.name) {
      throw StateError(
        'Session deep linking is available '
        'only in the local emulator demo.',
      );
    }
  }
}
