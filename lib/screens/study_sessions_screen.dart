import 'dart:async';

import 'package:flutter/material.dart';

import '../models/study_session.dart';
import '../services/study_session_service.dart';
import 'session_editor_screen.dart';

class StudySessionsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final StudySessionService service;

  const StudySessionsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.service,
  });

  @override
  State<StudySessionsScreen> createState() => _StudySessionsScreenState();
}

class _StudySessionsScreenState extends State<StudySessionsScreen> {
  late final StudySessionService _service;
  late final String? _uid;

  // Manage all subscriptions directly.
  StreamSubscription<String?>? _authSubscription;

  StreamSubscription<SessionAccess>? _accessSubscription;

  StreamSubscription<SessionSnapshot>? _sessionsSubscription;

  SessionAccess? _access;
  SessionSnapshot? _sessionSnapshot;

  SessionRequestResult? _lastResult;

  String? _pendingRequestId;
  String? _lockedReason;

  bool _busy = false;
  bool _sessionLoadFailed = false;

  // Prevent callbacks from outdated listeners.
  int _listenerVersion = 0;

  @override
  void initState() {
    super.initState();

    _service = widget.service;
    _uid = _service.currentUserId;

    if (!_service.isAvailable) {
      _lockedReason =
          'Session scheduling is available only '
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

  bool get _canAct =>
      _lockedReason == null &&
      _access == SessionAccess.member &&
      _uid != null &&
      _service.currentUserId == _uid &&
      !_busy;

  bool get _canSubmit => _canAct && _pendingRequestId == null;

  // ============================================
  // Membership verification
  // ============================================

  void _onAccessChanged(SessionAccess access) {
    if (!mounted || _lockedReason != null) return;

    if (access == SessionAccess.nonMember) {
      _lock('You no longer have access to these sessions.');
      return;
    }

    final previousAccess = _access;

    if (access != SessionAccess.member) {
      _stopSessionListener();

      setState(() {
        _access = access;

        // Clear private data when membership
        // cannot be verified.
        _sessionSnapshot = null;
        _sessionLoadFailed = false;
      });

      return;
    }

    setState(() {
      _access = access;
    });

    if (previousAccess != SessionAccess.member) {
      _listenToSessions();
    }
  }

  // ============================================
  // FIX: Manage the session stream directly
  // ============================================

  void _stopSessionListener() {
    _listenerVersion++;

    unawaited(_sessionsSubscription?.cancel());

    _sessionsSubscription = null;
  }

  void _listenToSessions() {
    if (!mounted ||
        _lockedReason != null ||
        _access != SessionAccess.member ||
        _service.currentUserId != _uid) {
      return;
    }

    // Cancel the old subscription before
    // creating a new one.
    _stopSessionListener();

    final version = _listenerVersion;

    setState(() {
      _sessionSnapshot = null;
      _sessionLoadFailed = false;
    });

    try {
      _sessionsSubscription = _service
          .watchSessions(widget.groupId)
          .listen(
            (snapshot) {
              if (!mounted ||
                  _lockedReason != null ||
                  version != _listenerVersion ||
                  _access != SessionAccess.member) {
                return;
              }

              if (_service.currentUserId != _uid) {
                _lock('Your sign-in session has changed.');
                return;
              }

              setState(() {
                _sessionSnapshot = snapshot;
                _sessionLoadFailed = false;
              });
            },

            onError: (Object error) {
              if (!mounted ||
                  _lockedReason != null ||
                  version != _listenerVersion) {
                return;
              }

              setState(() {
                _sessionSnapshot = null;
                _sessionLoadFailed = true;
              });
            },
          );
    } catch (_) {
      if (!mounted || version != _listenerVersion) {
        return;
      }

      setState(() {
        _sessionSnapshot = null;
        _sessionLoadFailed = true;
      });
    }
  }

  // ============================================
  // Lock private information
  // ============================================

  void _lock(String message) {
    if (!mounted || _lockedReason != null) return;

    _stopSessionListener();

    setState(() {
      _lockedReason = message;
      _sessionSnapshot = null;
      _sessionLoadFailed = false;
      _lastResult = null;
      _pendingRequestId = null;
    });
  }

  void _showMessage(String message) {
    if (!mounted || _lockedReason != null) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // ============================================
  // Open proposal or revision editor
  // ============================================

  Future<void> _openEditor({StudySession? session}) async {
    if (!_canSubmit) return;

    setState(() => _busy = true);

    final draft = await Navigator.of(context).push<SessionDraft>(
      MaterialPageRoute<SessionDraft>(
        builder: (_) => SessionEditorScreen(existingSession: session),
      ),
    );

    if (!mounted) return;

    setState(() => _busy = false);

    if (draft == null || !_canSubmit) return;

    await _submit(
      action: session == null ? 'propose' : 'revise',
      session: session,
      draft: draft,
    );
  }

  // ============================================
  // Accept session
  // ============================================

  Future<void> _accept(StudySession session) async {
    if (!_canSubmit) return;

    await _submit(action: 'accept', session: session);
  }

  // ============================================
  // Submit scheduling request
  // ============================================

  Future<void> _submit({
    required String action,
    StudySession? session,
    SessionDraft? draft,
  }) async {
    if (!_canSubmit) return;

    final requestId = _service.newRequestId(widget.groupId);

    setState(() {
      _busy = true;
      _pendingRequestId = requestId;

      _lastResult = StudySessionService.pendingResult(requestId);
    });

    try {
      final result = await _service.submitRequest(
        groupId: widget.groupId,
        requestId: requestId,
        action: action,

        sessionId: session?.id ?? requestId,
        expectedVersion: session?.version ?? 0,

        title: draft?.title ?? '',
        startAt: draft?.startAt,
        endAt: draft?.endAt,
      );

      if (!mounted || _lockedReason != null || _service.currentUserId != _uid) {
        return;
      }

      setState(() {
        _lastResult = result;

        if (!result.isPending) {
          _pendingRequestId = null;
        }
      });
    } on SessionActionException catch (error) {
      if (!mounted || _lockedReason != null || _service.currentUserId != _uid) {
        return;
      }

      setState(() {
        _pendingRequestId = null;
        _lastResult = null;
      });

      _showMessage(error.message);
    } catch (_) {
      if (!mounted || _lockedReason != null) return;

      // Preserve the request ID when the outcome
      // has not been confirmed.
      _showMessage(
        'Unable to confirm the request. '
        'Check its status before submitting again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ============================================
  // Check pending request
  // ============================================

  Future<void> _checkPendingRequest() async {
    final requestId = _pendingRequestId;

    if (!_canAct || requestId == null) return;

    setState(() => _busy = true);

    try {
      final result = await _service.checkRequest(
        groupId: widget.groupId,
        requestId: requestId,
      );

      if (!mounted || _lockedReason != null || _service.currentUserId != _uid) {
        return;
      }

      setState(() {
        _lastResult = result;

        if (!result.isPending) {
          _pendingRequestId = null;
        }
      });
    } catch (_) {
      _showMessage('Unable to check request status.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  // ============================================
  // Date and time formatting
  // ============================================

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();

    final localizations = MaterialLocalizations.of(context);

    final date = localizations.formatMediumDate(local);

    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local));

    return '$date, $time';
  }

  Widget _notice(String message) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: Text(message)),
    );
  }

  // ============================================
  // Backend request result card
  // ============================================

  Widget _buildResult(SessionRequestResult result) {
    final colors = Theme.of(context).colorScheme;

    final rejected = result.status == SessionRequestStatus.rejected;

    final pending = result.isPending;

    return Card(
      color: rejected ? colors.errorContainer : colors.secondaryContainer,

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                Icon(
                  pending
                      ? Icons.schedule
                      : rejected
                      ? Icons.error_outline
                      : Icons.check_circle_outline,
                ),

                const SizedBox(width: 8),

                Expanded(
                  child: Text(
                    pending
                        ? 'Request pending'
                        : rejected
                        ? 'Request rejected'
                        : 'Request applied',

                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(result.message),

            if (pending) ...[
              const SizedBox(height: 10),

              Text(
                'Request ID: ${result.requestId}',
                style: Theme.of(context).textTheme.bodySmall,
              ),

              const SizedBox(height: 8),

              OutlinedButton.icon(
                onPressed: _canAct ? _checkPendingRequest : null,

                icon: const Icon(Icons.refresh),

                label: const Text('Check Request Status'),
              ),
            ] else
              TextButton(
                onPressed: () {
                  setState(() => _lastResult = null);
                },

                child: const Text('Dismiss'),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Individual study session card
  // ============================================

  Widget _buildSessionCard(StudySession session) {
    final accepted = session.hasAccepted(_uid ?? '');

    final proposer = session.canRevise(_uid ?? '');

    final started = !session.startAt.isAfter(DateTime.now());

    final confirmed = session.status == StudySessionStatus.confirmed;

    return Card(
      key: ValueKey(session.id),

      margin: const EdgeInsets.only(bottom: 12),

      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const CircleAvatar(child: Icon(Icons.event_outlined)),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        session.title,

                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      Text(
                        proposer
                            ? 'Proposed by you'
                            : 'Proposed by a group member',
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text('Starts: ${_formatDateTime(session.startAt)}'),

            const SizedBox(height: 6),

            Text('Ends: ${_formatDateTime(session.endAt)}'),

            const SizedBox(height: 6),

            Text('Duration: ${session.duration.inMinutes} minutes'),

            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,

              children: [
                Chip(label: Text(confirmed ? 'Confirmed' : 'Proposed')),

                Chip(label: Text('${session.acceptedIds.length} accepted')),

                Chip(label: Text('Version ${session.version}')),
              ],
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,

              child: FilledButton.icon(
                onPressed: _canSubmit && !accepted && !started
                    ? () => _accept(session)
                    : null,

                icon: Icon(
                  accepted ? Icons.check_circle_outline : Icons.event_available,
                ),

                label: Text(
                  accepted
                      ? 'Already Accepted'
                      : started
                      ? 'Session Started'
                      : 'Accept Session',
                ),
              ),
            ),

            // Only the original proposer can revise.
            if (proposer)
              SizedBox(
                width: double.infinity,

                child: OutlinedButton.icon(
                  onPressed: _canSubmit && !started
                      ? () => _openEditor(session: session)
                      : null,

                  icon: const Icon(Icons.edit_outlined),

                  label: const Text('Revise Session'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // FIX: Render stored snapshot instead of
  // creating another StreamBuilder.
  // ============================================

  Widget _buildSessions() {
    if (_access != SessionAccess.member || _service.currentUserId != _uid) {
      return _notice('Connect to verify your group membership.');
    }

    if (_sessionLoadFailed) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),

          child: Column(
            children: [
              const Text(
                'Unable to load study sessions. '
                'Check your membership and emulator connection.',
              ),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _canAct ? _listenToSessions : null,

                icon: const Icon(Icons.refresh),

                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _sessionSnapshot;

    if (data == null) {
      return const Padding(
        padding: EdgeInsets.all(24),

        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Hide unverified private session information.
    if (data.isFromCache || data.hasPendingWrites) {
      return _notice('Reconnect to verify the latest study sessions.');
    }

    if (data.sessions.isEmpty) {
      return _notice(
        'No upcoming study sessions. '
        'Create a proposal to get started.',
      );
    }

    return Column(
      children: [
        for (final session in data.sessions) _buildSessionCard(session),

        if (data.sessions.length >= 100)
          _notice('Showing the first 100 upcoming sessions.'),
      ],
    );
  }

  // ============================================
  // Locked screen
  // ============================================

  Widget _buildLockedScreen() {
    return Center(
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
              onPressed: () {
                Navigator.maybePop(context);
              },

              child: const Text('Return to group'),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Main screen
  // ============================================

  @override
  Widget build(BuildContext context) {
    final locked = _lockedReason != null || _service.currentUserId != _uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Study Sessions')),

      body: SafeArea(
        child: locked
            ? _buildLockedScreen()
            : ListView(
                padding: const EdgeInsets.all(16),

                children: [
                  Text(
                    widget.groupName,

                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text('Local scheduling demo'),

                  const SizedBox(height: 12),

                  if (_busy) const LinearProgressIndicator(),

                  if (_access != SessionAccess.member)
                    _notice('Connect to verify your group membership.')
                  else ...[
                    FilledButton.icon(
                      onPressed: _canSubmit ? () => _openEditor() : null,

                      icon: const Icon(Icons.add),

                      label: const Text('Propose Session'),
                    ),

                    if (_lastResult != null) _buildResult(_lastResult!),

                    const SizedBox(height: 12),

                    // Uses stored data, not a new stream.
                    _buildSessions(),
                  ],
                ],
              ),
      ),
    );
  }

  // ============================================
  // Clean up every stream subscription
  // ============================================

  @override
  void dispose() {
    _stopSessionListener();

    unawaited(_authSubscription?.cancel());

    unawaited(_accessSubscription?.cancel());

    super.dispose();
  }
}
