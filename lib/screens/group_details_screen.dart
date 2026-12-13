import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/session_push_payload.dart';
import '../widgets/session_link_button.dart';
import 'linked_session_screen.dart';
import '../services/chat_attachment_service.dart';
import '../services/notification_service.dart';
import 'notifications_screen.dart';
import '../models/study_group.dart';
import '../services/course_group_service.dart';
import '../services/group_chat_service.dart';
import '../services/study_session_service.dart';

import 'group_chat_screen.dart';
import 'focus_timer_screen.dart';
import 'study_sessions_screen.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String groupId;
  final CourseGroupService service;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    required this.service,
  });

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  late final String? _uid;

  late final Stream<User?> _authStream;
  late final Stream<StudyGroup?> _groupStream;

  late final DocumentReference<Map<String, dynamic>> _groupRef;

  late Stream<DocumentSnapshot<Map<String, dynamic>>> _membershipStream;

  late Stream<DocumentSnapshot<Map<String, dynamic>>> _detailsStream;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _membersStream;

  late final StudySessionService _sessionService;

  bool _busy = false;
  int _membershipGeneration = 0;

  @override
  void initState() {
    super.initState();

    // Use the injected Firebase environment.
    // Supports both live Firebase and local emulators.
    _uid = widget.service.auth.currentUser?.uid;

    _authStream = widget.service.auth.authStateChanges();

    _groupRef = widget.service.firestore
        .collection('groups')
        .doc(widget.groupId);

    _groupStream = widget.service.watchGroup(widget.groupId);

    // Initialize scheduling with the same Firebase instances.
    _sessionService = StudySessionService(
      firestore: widget.service.firestore,
      auth: widget.service.auth,
    );

    _bindMembershipStreams();
  }

  // The private listeners must be fresh after joining or rejoining. A
  // previously cancelled Firestore stream may not replay its latest event.
  void _bindMembershipStreams() {
    if (_uid != null) {
      _membershipStream = _groupRef
          .collection('members')
          .doc(_uid)
          .snapshots(includeMetadataChanges: true);
    }

    _detailsStream = _groupRef
        .collection('private')
        .doc('details')
        .snapshots(includeMetadataChanges: true);

    _membersStream = _groupRef
        .collection('members')
        .limit(StudyGroup.maximumCapacity)
        .snapshots(includeMetadataChanges: true);
  }

  void _refreshMembership() {
    if (!mounted ||
        _uid == null ||
        widget.service.auth.currentUser?.uid != _uid) {
      return;
    }
    setState(() {
      _bindMembershipStreams();
      _membershipGeneration++;
    });
  }

  Widget _membershipRetry(String message, {bool loading = false}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (loading) _loading() else _notice(message),
      TextButton(
        onPressed: _busy ? null : _refreshMembership,
        child: const Text('Retry group access'),
      ),
    ],
  );

  // ============================================
  // Messages and confirmation dialogs
  // ============================================

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: Text(title),
              content: Text(message),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  // ============================================
  // Membership operations
  // ============================================

  Future<void> _runAction(
    Future<MembershipResult> Function() action,
    String successMessage, {
    bool refreshMembership = false,
  }) async {
    if (!mounted || _busy) return;

    // Verify authentication using the injected instance.
    if (_uid == null || widget.service.auth.currentUser?.uid != _uid) {
      _message('Please sign in again.');
      return;
    }

    setState(() => _busy = true);

    try {
      final result = await action();

      if (!mounted || widget.service.auth.currentUser?.uid != _uid) {
        return;
      }

      if (refreshMembership) _refreshMembership();

      switch (result) {
        case MembershipResult.changed:
          _message(successMessage);
          break;

        case MembershipResult.alreadyMember:
          _message('You already belong to this group.');
          break;

        case MembershipResult.notMember:
          _message('This membership no longer exists.');
          break;
      }
    } on GroupActionException catch (error) {
      _message(error.message);
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        _message('Permission denied. Your access may have changed.');
      } else {
        _message(
          'Unable to complete the request. '
          'Check your connection and try again.',
        );
      }
    } catch (_) {
      _message('Unable to complete the request.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _joinGroup() async {
    await _runAction(
      () => widget.service.joinGroup(widget.groupId),
      'You joined the study group.',
      refreshMembership: true,
    );
  }

  Future<void> _leaveGroup() async {
    final confirmed = await _confirm(
      'Leave study group?',
      'You will lose access to private group information.',
    );

    if (!mounted || !confirmed) return;

    await _runAction(
      () => widget.service.leaveGroup(widget.groupId),
      'You left the study group.',
      refreshMembership: true,
    );
  }

  Future<void> _removeMember(String targetUid) async {
    final confirmed = await _confirm(
      'Remove member?',
      'This student will lose access to private group data.',
    );

    if (!mounted || !confirmed) return;

    await _runAction(
      () => widget.service.removeMember(
        groupId: widget.groupId,
        targetUid: targetUid,
      ),
      'Member removed successfully.',
    );
  }

  // ============================================
  // Group activity navigation
  // ============================================

  void _openGroupChat(StudyGroup group) {
    if (_busy || _uid == null || widget.service.auth.currentUser?.uid != _uid) {
      return;
    }

    final firestore = widget.service.firestore;

    final auth = widget.service.auth;

    final app = firestore.app;

    ChatAttachmentService? attachmentService;

    // Only initialize the attachment dependency
    // for the isolated local Firebase demo.
    if (app.options.projectId == 'demo-focusnflow' &&
        app.name == 'focusnflow-local' &&
        auth.app.name == app.name) {
      final storage = FirebaseStorage.instanceFor(
        app: app,
        bucket: 'gs://demo-focusnflow.appspot.com',
      );

      attachmentService = ChatAttachmentService(
        firestore: firestore,
        auth: auth,
        storage: storage,
      );
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GroupChatScreen(
          groupId: widget.groupId,

          groupName: group.name,

          service: GroupChatService(firestore: firestore, auth: auth),

          attachmentService: attachmentService,
        ),
      ),
    );
  }

  void _openStudySessions(StudyGroup group) {
    if (_busy ||
        !_sessionService.isAvailable ||
        _uid == null ||
        widget.service.auth.currentUser?.uid != _uid) {
      return;
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StudySessionsScreen(
          groupId: widget.groupId,
          groupName: group.name,
          service: _sessionService,
        ),
      ),
    );
  }

  void _openNotifications(StudyGroup group) {
    if (_busy ||
        !_sessionService.isAvailable ||
        _uid == null ||
        widget.service.auth.currentUser?.uid != _uid) {
      return;
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          groupId: widget.groupId,
          groupName: group.name,

          service: NotificationService(
            firestore: widget.service.firestore,
            auth: widget.service.auth,
          ),

          sessionLinkBuilder: (notification) {
            final payload = SessionPushPayload.fromData({
              'type': 'SESSION_${notification.type.name.toUpperCase()}',

              'eventId': notification.id,

              'groupId': notification.groupId,

              'sessionId': notification.sessionId,

              'sessionVersion': notification.sessionVersion.toString(),
            });

            if (payload == null) {
              return const Text('Session link is unavailable.');
            }

            return SessionLinkButton(
              key: ValueKey('session-link-${notification.id}'),

              onOpen: (linkContext) {
                return openVerifiedSession(
                  context: linkContext,

                  payload: payload,

                  firestore: widget.service.firestore,

                  auth: widget.service.auth,
                );
              },
            );
          },

          sessionsBuilder: (_) => StudySessionsScreen(
            groupId: widget.groupId,
            groupName: group.name,
            service: _sessionService,
          ),
        ),
      ),
    );
  }

  // ============================================
  // Common UI helpers
  // ============================================

  Widget _notice(String message) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }

  Widget _loading() {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  String _memberLabel(String uid) {
    if (uid == _uid) return 'You';

    final shortId = uid.length > 8 ? uid.substring(0, 8) : uid;

    return 'Member $shortId';
  }

  // ============================================
  // Group summary and capacity
  // ============================================

  Widget _buildHeader(StudyGroup group) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.groups_outlined, size: 42),

            const SizedBox(height: 12),

            Text(
              group.name,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text(
              '${group.memberCount} / '
              '${group.capacity} members',
            ),

            const SizedBox(height: 12),

            LinearProgressIndicator(
              value: group.memberCount / group.capacity,
              minHeight: 7,
              semanticsLabel: 'Group membership capacity',
            ),

            const SizedBox(height: 10),

            Text(
              group.isFull
                  ? 'Group is full'
                  : '${group.availableSpots} spots remaining',
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Group member list
  // ============================================

  Widget _buildMembers(bool isOwner) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _membersStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _membershipRetry('Member list access is unavailable.');
        }

        if (!snapshot.hasData) {
          return _membershipRetry('Checking group access…', loading: true);
        }

        final data = snapshot.data!;

        // Do not display unverified private information.
        if (data.metadata.isFromCache || data.metadata.hasPendingWrites) {
          return _notice('Reconnect to verify the current member list.');
        }

        final members = data.docs.toList();

        // Display the owner first.
        members.sort((a, b) {
          final aOwner = a.data()['role'] == 'owner';
          final bOwner = b.data()['role'] == 'owner';

          if (aOwner != bOwner) {
            return aOwner ? -1 : 1;
          }

          return a.id.compareTo(b.id);
        });

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              'Members (${members.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            ...members.map((member) {
              final role = member.data()['role'];

              final memberIsOwner = role == 'owner';

              return Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),

                  title: Text(_memberLabel(member.id)),

                  subtitle: Text(memberIsOwner ? 'Owner' : 'Member'),

                  // Only owners can remove ordinary members.
                  trailing: isOwner && role == 'member' && member.id != _uid
                      ? IconButton(
                          tooltip: 'Remove member',

                          onPressed: _busy
                              ? null
                              : () => _removeMember(member.id),

                          icon: const Icon(Icons.person_remove_outlined),
                        )
                      : null,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  // ============================================
  // Group activities
  // ============================================

  Widget _buildGroupActivities(StudyGroup group, bool isOwner) {
    final schedulingAvailable = _sessionService.isAvailable;

    return Card(
      child: Column(
        children: [
          // Group Chat works in both Firebase environments.
          ListTile(
            leading: const Icon(Icons.chat_outlined),

            title: const Text('Group Chat'),

            subtitle: const Text('Send messages and collaborate with members'),

            enabled: !_busy,

            trailing: const Icon(Icons.chevron_right),

            onTap: _busy ? null : () => _openGroupChat(group),
          ),

          const Divider(height: 1),

          // Scheduling is currently available only locally.
          ListTile(
            leading: const Icon(Icons.event_outlined),

            title: const Text('Study Sessions'),

            subtitle: Text(
              schedulingAvailable
                  ? 'Propose and accept study sessions'
                  : 'Available in the local emulator demo',
            ),

            enabled: schedulingAvailable && !_busy,

            trailing: Icon(
              schedulingAvailable ? Icons.chevron_right : Icons.lock_outline,
            ),

            onTap: !schedulingAvailable || _busy
                ? null
                : () => _openStudySessions(group),
          ),

          const Divider(height: 1),
          const Divider(height: 1),

          ListTile(
            leading: const Icon(Icons.notifications_outlined),

            title: const Text('Notifications'),

            subtitle: Text(
              schedulingAvailable
                  ? 'View study session updates'
                  : 'Available in the local emulator demo',
            ),

            enabled: schedulingAvailable && !_busy,

            trailing: Icon(
              schedulingAvailable ? Icons.chevron_right : Icons.lock_outline,
            ),

            onTap: !schedulingAvailable || _busy
                ? null
                : () => _openNotifications(group),
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Shared Focus Timer'),
            subtitle: const Text('Focus together with a synchronized timer'),
            enabled: !_busy,
            trailing: const Icon(Icons.chevron_right),
            onTap: _busy
                ? null
                : () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FocusTimerScreen(
                        firestore: widget.service.firestore,
                        groupId: widget.groupId,
                        groupName: group.name,
                        isOwner: isOwner,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // Private group details
  // ============================================

  Widget _buildPrivateDetails(bool isOwner, StudyGroup group) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _detailsStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _membershipRetry('Private group access is unavailable.');
        }

        if (!snapshot.hasData) {
          return _membershipRetry('Checking group access…', loading: true);
        }

        final data = snapshot.data!;

        // Hide private information when server
        // confirmation is unavailable.
        if (data.metadata.isFromCache || data.metadata.hasPendingWrites) {
          return _notice('Reconnect to verify private group information.');
        }

        if (!data.exists) {
          return _notice('Group details are unavailable.');
        }

        final rawDescription = data.data()?['description'];

        final description = rawDescription is String ? rawDescription : '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      isOwner ? 'Your role: Owner' : 'Your role: Member',

                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'About this group',

                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      description.isEmpty
                          ? 'No description provided.'
                          : description,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Group activities',
              style: Theme.of(context).textTheme.titleLarge,
            ),

            const SizedBox(height: 8),

            // Group Chat, Study Sessions and Focus Timer.
            _buildGroupActivities(group, isOwner),

            const SizedBox(height: 20),

            _buildMembers(isOwner),

            const SizedBox(height: 20),

            if (!isOwner)
              OutlinedButton.icon(
                onPressed: _busy ? null : _leaveGroup,

                icon: const Icon(Icons.exit_to_app),

                label: const Text('Leave Group'),
              )
            else
              _notice(
                'As the owner, you can remove ordinary members. '
                'Ownership transfer is not available yet.',
              ),
          ],
        );
      },
    );
  }

  // ============================================
  // Verify group membership
  // ============================================

  Widget _buildMembership(StudyGroup group) {
    if (_uid == null) {
      return _notice('Please sign in first.');
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      key: ValueKey(_membershipGeneration),
      stream: _membershipStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _membershipRetry('Unable to verify your membership.');
        }

        if (!snapshot.hasData) {
          return _membershipRetry('Checking group access…', loading: true);
        }

        final membership = snapshot.data!;

        // Never grant private access using only cached data.
        if (membership.metadata.isFromCache ||
            membership.metadata.hasPendingWrites) {
          return _notice('Connect to the server to verify your membership.');
        }

        // Nonmembers can see the public summary
        // and join the group when space is available.
        if (!membership.exists) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              _notice(
                'Join this group to access private details '
                'and group activities.',
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: _busy || group.isFull ? null : _joinGroup,

                icon: const Icon(Icons.group_add_outlined),

                label: Text(
                  _busy
                      ? 'Please wait...'
                      : group.isFull
                      ? 'Group Full'
                      : 'Join Group',
                ),
              ),
            ],
          );
        }

        final role = membership.data()?['role'];

        if (role != 'owner' && role != 'member') {
          return _notice('Invalid membership information.');
        }

        return _buildPrivateDetails(role == 'owner', group);
      },
    );
  }

  // ============================================
  // Main screen
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group Details')),

      body: SafeArea(
        child: StreamBuilder<User?>(
          stream: _authStream,

          builder: (context, authSnapshot) {
            if (authSnapshot.connectionState == ConnectionState.waiting) {
              return _loading();
            }

            // Prevent access after authentication changes.
            if (authSnapshot.hasError ||
                _uid == null ||
                authSnapshot.data?.uid != _uid ||
                widget.service.auth.currentUser?.uid != _uid) {
              return Center(child: _notice('Please sign in again.'));
            }

            return StreamBuilder<StudyGroup?>(
              stream: _groupStream,

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: _notice('Unable to load this group.'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _loading();
                }

                final group = snapshot.data;

                if (group == null) {
                  return Center(child: _notice('This group is unavailable.'));
                }

                return ListView(
                  padding: const EdgeInsets.all(16),

                  children: [
                    if (_busy) const LinearProgressIndicator(),

                    _buildHeader(group),

                    const SizedBox(height: 12),

                    _buildMembership(group),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
