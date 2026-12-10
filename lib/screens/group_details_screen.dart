import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/study_group.dart';
import '../services/course_group_service.dart';
import 'group_chat_screen.dart';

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

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _membershipStream;

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _detailsStream;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _membersStream;

  bool _busy = false;

  @override
  void initState() {
    super.initState();

    _uid = FirebaseAuth.instance.currentUser?.uid;
    _authStream = FirebaseAuth.instance.authStateChanges();

    _groupRef = FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId);

    _groupStream = widget.service.watchGroup(widget.groupId);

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

  Future<void> _runAction(
    Future<MembershipResult> Function() action,
    String successMessage,
  ) async {
    if (!mounted || _busy) return;

    if (FirebaseAuth.instance.currentUser?.uid != _uid) {
      _message('Please sign in again.');
      return;
    }

    setState(() => _busy = true);

    try {
      final result = await action();

      if (!mounted) return;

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

  Widget _buildMembers(bool isOwner) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _membersStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice('Member list access is unavailable.');
        }

        if (!snapshot.hasData) {
          return _loading();
        }

        final data = snapshot.data!;

        if (data.metadata.isFromCache || data.metadata.hasPendingWrites) {
          return _notice('Reconnect to verify the current member list.');
        }

        final members = data.docs.toList();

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

  Widget _buildPrivateDetails(bool isOwner, StudyGroup group) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _detailsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice('Private group access is unavailable.');
        }

        if (!snapshot.hasData) {
          return _loading();
        }

        final data = snapshot.data!;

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

            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: const Text('Group Chat'),
                    subtitle: const Text(
                      'Send messages and collaborate with members',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy
                        ? null
                        : () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => GroupChatScreen(
                                  groupId: widget.groupId,
                                  groupName: group.name,
                                ),
                              ),
                            );
                          },
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.event_outlined),
                    title: Text('Study Sessions'),
                    subtitle: Text('Coming in a future milestone'),
                    enabled: false,
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.timer_outlined),
                    title: Text('Shared Focus Timer'),
                    subtitle: Text('Integration pending'),
                    enabled: false,
                  ),
                ],
              ),
            ),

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

  Widget _buildMembership(StudyGroup group) {
    if (_uid == null) {
      return _notice('Please sign in first.');
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _membershipStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _notice('Unable to verify your membership.');
        }

        if (!snapshot.hasData) {
          return _loading();
        }

        final membership = snapshot.data!;

        // Never grant private UI access from cached membership.
        if (membership.metadata.isFromCache ||
            membership.metadata.hasPendingWrites) {
          return _notice('Connect to the internet to verify your membership.');
        }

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

            if (authSnapshot.hasError ||
                _uid == null ||
                authSnapshot.data?.uid != _uid) {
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
