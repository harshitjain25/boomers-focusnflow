import 'dart:async';

import 'package:flutter/material.dart';

import '../models/session_notification.dart';
import '../services/notification_service.dart';
import '../services/study_session_service.dart';

class NotificationsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final NotificationService service;

  // Optional navigation to the existing sessions screen.
  final WidgetBuilder? sessionsBuilder;
  final Widget Function(SessionNotification)? sessionLinkBuilder;

  const NotificationsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.service,
    this.sessionsBuilder,
    this.sessionLinkBuilder,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationService _service;
  late final String? _uid;

  StreamSubscription<String?>? _authSubscription;

  StreamSubscription<SessionAccess>? _accessSubscription;

  StreamSubscription<NotificationSnapshot>? _inboxSubscription;

  SessionAccess? _access;

  NotificationSnapshot? _snapshot;

  String? _lockedReason;

  bool _loadFailed = false;

  int _listenerVersion = 0;

  final Set<String> _markingRead = {};

  @override
  void initState() {
    super.initState();

    _service = widget.service;
    _uid = _service.currentUserId;

    if (!_service.isAvailable) {
      _lockedReason =
          'Notifications are available only '
          'in the local emulator demo.';
      return;
    }

    if (_uid == null) {
      _lockedReason = 'Please sign in first.';
      return;
    }

    _authSubscription = _service.watchAuthUserId().listen(
      (uid) {
        if (uid != _uid) {
          _lock('Your sign-in session has changed.');
        }
      },
      onError: (Object error) {
        _lock('Unable to verify your sign-in session.');
      },
    );

    _accessSubscription = _service
        .watchAccess(widget.groupId)
        .listen(
          _onAccessChanged,
          onError: (Object error) {
            _lock('Unable to verify group membership.');
          },
        );
  }

  bool get _canAccess =>
      _lockedReason == null &&
      _uid != null &&
      _service.currentUserId == _uid &&
      _access == SessionAccess.member;

  bool get _canAct =>
      _canAccess &&
      _snapshot != null &&
      !_snapshot!.isFromCache &&
      !_snapshot!.hasPendingWrites;

  // ============================================
  // Verify membership
  // ============================================

  void _onAccessChanged(SessionAccess access) {
    if (!mounted || _lockedReason != null) return;

    if (access == SessionAccess.nonMember) {
      _lock('You no longer have access to these notifications.');
      return;
    }

    final previousAccess = _access;

    if (access != SessionAccess.member) {
      _stopInboxListener();

      setState(() {
        _access = access;
        _snapshot = null;
        _loadFailed = false;
      });

      return;
    }

    setState(() {
      _access = access;
    });

    if (previousAccess != SessionAccess.member) {
      _listenToInbox();
    }
  }

  // ============================================
  // Manage the inbox listener
  // ============================================

  void _stopInboxListener() {
    _listenerVersion++;

    unawaited(_inboxSubscription?.cancel());

    _inboxSubscription = null;
  }

  void _listenToInbox() {
    if (!mounted || !_canAccess) return;

    _stopInboxListener();

    final version = _listenerVersion;

    setState(() {
      _snapshot = null;
      _loadFailed = false;
    });

    try {
      _inboxSubscription = _service
          .watchInbox(widget.groupId)
          .listen(
            (snapshot) {
              if (!mounted || !_canAccess || version != _listenerVersion) {
                return;
              }

              setState(() {
                _snapshot = snapshot;
                _loadFailed = false;
              });
            },
            onError: (Object error) {
              if (!mounted || version != _listenerVersion || !_canAccess) {
                return;
              }

              setState(() {
                _snapshot = null;
                _loadFailed = true;
              });
            },
          );
    } catch (_) {
      if (!mounted || version != _listenerVersion) {
        return;
      }

      setState(() {
        _snapshot = null;
        _loadFailed = true;
      });
    }
  }

  void _lock(String reason) {
    if (!mounted || _lockedReason != null) return;

    _stopInboxListener();

    setState(() {
      _lockedReason = reason;
      _snapshot = null;
      _markingRead.clear();
    });
  }

  void _showMessage(String message) {
    if (!mounted || !_canAccess) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ============================================
  // Mark notifications as read
  // ============================================

  Future<void> _markRead(SessionNotification notification) async {
    if (!_canAct ||
        !notification.isUnread ||
        _markingRead.contains(notification.id)) {
      return;
    }

    setState(() {
      _markingRead.add(notification.id);
    });

    try {
      await _service.markRead(
        groupId: widget.groupId,
        notificationId: notification.id,
      );

      // The Firestore listener will update the
      // notification and unread count automatically.
    } on NotificationActionException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Unable to update the notification.');
    } finally {
      if (mounted) {
        setState(() {
          _markingRead.remove(notification.id);
        });
      }
    }
  }

  // ============================================
  // Open the group's study sessions
  // ============================================

  void _openSessions() {
    final builder = widget.sessionsBuilder;

    if (!_canAct || builder == null) return;

    Navigator.of(context).push<void>(MaterialPageRoute<void>(builder: builder));
  }

  String _formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();

    final localizations = MaterialLocalizations.of(context);

    final date = localizations.formatMediumDate(local);

    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local));

    return '$date, $time';
  }

  IconData _notificationIcon(SessionNotificationType type) {
    switch (type) {
      case SessionNotificationType.proposed:
        return Icons.event_outlined;

      case SessionNotificationType.accepted:
        return Icons.event_available;

      case SessionNotificationType.revised:
        return Icons.edit_calendar_outlined;
    }
  }

  Widget _notice(String message) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }

  // ============================================
  // Notification card
  // ============================================

  Widget _notificationCard(SessionNotification notification) {
    final colors = Theme.of(context).colorScheme;

    final unread = notification.isUnread;

    final busy = _markingRead.contains(notification.id);

    return Card(
      key: ValueKey(notification.id),

      color: unread ? colors.secondaryContainer : null,

      margin: const EdgeInsets.only(bottom: 12),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                CircleAvatar(child: Icon(_notificationIcon(notification.type))),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        notification.title,

                        style: TextStyle(
                          fontWeight: unread
                              ? FontWeight.bold
                              : FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        _formatTime(notification.occurredAt),

                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Text labels make unread status
                // accessible without relying on color.
                Chip(label: Text(unread ? 'Unread' : 'Read')),
              ],
            ),

            const SizedBox(height: 12),

            Text(notification.body),

            const SizedBox(height: 8),

            Text(
              'Session version '
              '${notification.sessionVersion}',

              style: Theme.of(context).textTheme.bodySmall,
            ),

            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              runSpacing: 4,

              children: [
                if (widget.sessionsBuilder != null)
                  TextButton.icon(
                    onPressed: _canAct ? _openSessions : null,

                    icon: const Icon(Icons.calendar_today_outlined),

                    label: const Text('View Study Sessions'),
                  ),

                if (unread)
                  OutlinedButton.icon(
                    onPressed: _canAct && !busy
                        ? () => _markRead(notification)
                        : null,

                    icon: Icon(busy ? Icons.schedule : Icons.done),

                    label: Text(busy ? 'Updating...' : 'Mark as Read'),
                  ),
                if (widget.sessionLinkBuilder != null)
                  widget.sessionLinkBuilder!(notification),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Notification list
  // ============================================

  Widget _buildInbox() {
    if (!_canAccess) {
      return _notice('Connect to verify your group membership.');
    }

    if (_loadFailed) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            children: [
              const Text('Unable to load notifications.'),

              OutlinedButton.icon(
                onPressed: _listenToInbox,

                icon: const Icon(Icons.refresh),

                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _snapshot;

    if (data == null) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Do not display unverified private data.
    if (data.isFromCache || data.hasPendingWrites) {
      return _notice('Reconnect to verify your notifications.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        Text(
          '${data.unreadCount} unread',

          style: Theme.of(context).textTheme.titleMedium,
        ),

        const SizedBox(height: 4),

        const Text('Showing up to 100 recent notifications.'),

        const SizedBox(height: 16),

        if (data.notifications.isEmpty)
          _notice('No notifications yet.')
        else
          for (final notification in data.notifications)
            _notificationCard(notification),
      ],
    );
  }

  // ============================================
  // Main screen
  // ============================================

  @override
  Widget build(BuildContext context) {
    final locked = _lockedReason != null || _service.currentUserId != _uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),

      body: SafeArea(
        child: locked
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),

                  child: Column(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      const Icon(Icons.lock_outline, size: 48),

                      const SizedBox(height: 12),

                      Text(
                        _lockedReason ?? 'Your sign-in session has changed.',

                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 16),

                      OutlinedButton(
                        onPressed: () => Navigator.maybePop(context),

                        child: const Text('Return to group'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),

                children: [
                  Text(
                    widget.groupName,

                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text('Local notification inbox'),

                  const SizedBox(height: 16),

                  _buildInbox(),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _stopInboxListener();

    unawaited(_authSubscription?.cancel());

    unawaited(_accessSubscription?.cancel());

    super.dispose();
  }
}
