import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/session_push_payload.dart';
import '../services/firebase_session_link_guard.dart';
import '../services/session_link_guard.dart';

// Verify authorization before opening the screen.
Future<void> openVerifiedSession({
  required BuildContext context,
  required SessionPushPayload payload,
  required FirebaseFirestore firestore,
  required FirebaseAuth auth,
}) async {
  final uid = auth.currentUser?.uid;

  final guard = FirebaseSessionLinkGuard(
    firestore: firestore,
    auth: auth,
  ).create();

  final result = await guard.authorize(payload);

  if (!context.mounted) return;

  if (result != SessionLinkStatus.allowed ||
      uid == null ||
      auth.currentUser?.uid != uid) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to verify access to this study session.'),
      ),
    );

    return;
  }

  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => LinkedSessionScreen(
        payload: payload,
        firestore: firestore,
        auth: auth,
        expectedUserId: uid,
      ),
    ),
  );
}

class LinkedSessionScreen extends StatefulWidget {
  final SessionPushPayload payload;
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;
  final String expectedUserId;

  const LinkedSessionScreen({
    super.key,
    required this.payload,
    required this.firestore,
    required this.auth,
    required this.expectedUserId,
  });

  @override
  State<LinkedSessionScreen> createState() => _LinkedSessionScreenState();
}

class _LinkedSessionScreenState extends State<LinkedSessionScreen> {
  late final bool _available;

  late final Stream<User?> _authStream;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _membershipStream;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _sessionStream;

  @override
  void initState() {
    super.initState();

    // Never connect emulator sessions to production.
    _available =
        widget.payload.isValid &&
        widget.firestore.app.options.projectId == 'demo-focusnflow' &&
        widget.firestore.app.name == 'focusnflow-local' &&
        widget.auth.app.name == widget.firestore.app.name;

    if (!_available) return;

    _authStream = widget.auth.authStateChanges();

    final group = widget.firestore
        .collection('groups')
        .doc(widget.payload.groupId);

    _membershipStream = group
        .collection('members')
        .doc(widget.expectedUserId)
        .snapshots(includeMetadataChanges: true);

    _sessionStream = group
        .collection('sessions')
        .doc(widget.payload.sessionId)
        .snapshots(includeMetadataChanges: true);
  }

  bool _verified(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    return snapshot.exists &&
        !snapshot.metadata.isFromCache &&
        !snapshot.metadata.hasPendingWrites;
  }

  Widget _notice(String message, {IconData icon = Icons.lock_outline}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(icon, size: 48),

            const SizedBox(height: 16),

            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate().toLocal();

    final localizations = MaterialLocalizations.of(context);

    final day = localizations.formatMediumDate(date);

    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date));

    return '$day at $time';
  }

  Widget _buildSessionDetails(Map<String, dynamic> data) {
    final title = data['title'];
    final version = data['version'];
    final start = data['startAt'];
    final end = data['endAt'];
    final accepted = data['acceptedIds'];

    if (title is! String ||
        version is! int ||
        version < widget.payload.sessionVersion ||
        data['groupId'] != widget.payload.groupId ||
        start is! Timestamp ||
        end is! Timestamp) {
      return _notice(
        'The requested session is unavailable.',
        icon: Icons.event_busy,
      );
    }

    final acceptedCount = accepted is List ? accepted.length : 0;

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Row(
                  children: [
                    Icon(Icons.verified_user),

                    SizedBox(width: 8),

                    Expanded(child: Text('Membership verified')),
                  ],
                ),

                const SizedBox(height: 20),

                Text(title, style: Theme.of(context).textTheme.headlineSmall),

                const SizedBox(height: 12),

                Text(acceptedCount > 0 ? 'Confirmed' : 'Proposed'),

                const Divider(height: 32),

                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(Icons.event_available),

                  title: const Text('Starts'),

                  subtitle: Text(_formatDate(start)),
                ),

                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(Icons.event_busy),

                  title: const Text('Ends'),

                  subtitle: Text(_formatDate(end)),
                ),

                ListTile(
                  contentPadding: EdgeInsets.zero,

                  leading: const Icon(Icons.people_outline),

                  title: const Text('Accepted participants'),

                  subtitle: Text('$acceptedCount'),
                ),

                const Divider(height: 32),

                Text('Session version: $version'),

                if (version > widget.payload.sessionVersion)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),

                    child: Text(
                      'This session has been updated '
                      'since the notification was sent.',
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: () => Navigator.pop(context),

          icon: const Icon(Icons.arrow_back),

          label: const Text('Return to notifications'),
        ),
      ],
    );
  }

  Widget _watchSession() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _sessionStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice('Session access is unavailable.');
        }

        if (snapshot.connectionState == ConnectionState.waiting ||
            !snapshot.hasData) {
          return _notice('Verifying session...', icon: Icons.sync);
        }

        final document = snapshot.data!;

        if (!_verified(document)) {
          return _notice('Session access cannot be verified.');
        }

        return _buildSessionDetails(document.data()!);
      },
    );
  }

  Widget _watchMembership() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _membershipStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice('Group membership cannot be verified.');
        }

        if (snapshot.connectionState == ConnectionState.waiting ||
            !snapshot.hasData) {
          return _notice('Verifying group membership...', icon: Icons.sync);
        }

        final membership = snapshot.data!;

        final role = membership.data()?['role'];

        if (!_verified(membership) || (role != 'owner' && role != 'member')) {
          return _notice(
            'You no longer have verified access '
            'to this study session.',
          );
        }

        return _watchSession();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Study Session')),

      body: SafeArea(
        child: !_available
            ? _notice(
                'Session linking is available '
                'only in the local demo.',
              )
            : StreamBuilder<User?>(
                stream: _authStream,

                builder: (context, snapshot) {
                  if (snapshot.hasError ||
                      snapshot.connectionState == ConnectionState.waiting ||
                      snapshot.data?.uid != widget.expectedUserId ||
                      widget.auth.currentUser?.uid != widget.expectedUserId) {
                    return _notice('Your account must be verified.');
                  }

                  return _watchMembership();
                },
              ),
      ),
    );
  }
}
