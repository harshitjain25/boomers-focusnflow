import 'dart:async';

import 'package:flutter/material.dart';

import '../models/chat_message.dart';
import '../services/group_chat_service.dart';

class _OutgoingMessage {
  final ChatMessage message;
  final String status;

  const _OutgoingMessage(this.message, this.status);
}

class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final GroupChatService? service;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    this.groupName = 'Group Chat',
    this.service,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  late final GroupChatService _service;
  late final String? _uid;

  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  StreamSubscription<String?>? _authSubscription;
  StreamSubscription<ChatAccess>? _accessSubscription;
  StreamSubscription<ChatSnapshot>? _messagesSubscription;

  ChatAccess? _access;
  ChatSnapshot? _snapshot;

  bool _previouslyVerified = false;
  bool _locked = false;
  String _lockReason = '';

  int _limit = GroupChatService.pageSize;
  int _listenerVersion = 0;

  final Map<String, _OutgoingMessage> _outgoing = {};
  final Set<String> _deleting = {};

  @override
  void initState() {
    super.initState();

    _service = widget.service ?? GroupChatService();
    _uid = _service.currentUserId;

    if (_uid == null) {
      _locked = true;
      _lockReason = 'Please sign in to access group chat.';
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

  bool get _canSend =>
      !_locked &&
      _previouslyVerified &&
      _uid != null &&
      _service.currentUserId == _uid;

  bool get _showHistory =>
      !_locked &&
      _access == ChatAccess.member &&
      _snapshot != null &&
      !_snapshot!.isFromCache;

  void _onAccessChanged(ChatAccess access) {
    if (!mounted || _locked) return;

    if (access == ChatAccess.nonMember) {
      _lock('You no longer have access to this group chat.');
      return;
    }

    final previousAccess = _access;

    setState(() {
      _access = access;

      if (access == ChatAccess.member) {
        _previouslyVerified = true;
      }
    });

    // Start a fresh listener when membership is
    // confirmed initially or after reconnecting.
    if (access == ChatAccess.member && previousAccess != ChatAccess.member) {
      _listenToMessages();
    }
  }

  void _listenToMessages() {
    final version = ++_listenerVersion;

    unawaited(_messagesSubscription?.cancel());

    setState(() => _snapshot = null);

    _messagesSubscription = _service
        .watchMessages(widget.groupId, limit: _limit)
        .listen(
          (snapshot) {
            if (!mounted || _locked || version != _listenerVersion) {
              return;
            }

            if (_service.currentUserId != _uid) {
              _lock('Your sign-in session has changed.');
              return;
            }

            setState(() {
              _snapshot = snapshot;

              // Remove local outgoing copies only after
              // a server-backed confirmation is observed.
              if (!snapshot.isFromCache) {
                for (final message in snapshot.messages) {
                  if (!message.hasPendingWrites) {
                    _outgoing.remove(message.id);
                  }
                }
              }
            });
          },
          onError: (Object error) {
            if (version == _listenerVersion) {
              _lock(
                'Chat access is unavailable. '
                'Return to the group and reopen chat.',
              );
            }
          },
        );
  }

  void _lock(String reason) {
    if (!mounted || _locked) return;

    _listenerVersion++;
    unawaited(_messagesSubscription?.cancel());
    _messagesSubscription = null;

    setState(() {
      _locked = true;
      _lockReason = reason;
      _previouslyVerified = false;
      _snapshot = null;
      _outgoing.clear();
      _deleting.clear();
      _controller.clear();
    });
  }

  void _showMessage(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    if (!_canSend) return;

    final text = _controller.text.trim();

    if (!ChatMessage.isValidText(text)) return;

    if (_outgoing.length >= 50) {
      _showMessage(
        'Too many unconfirmed messages. '
        'Reconnect or dismiss failed messages.',
      );
      return;
    }

    final messageId = _service.newMessageId(widget.groupId);

    final message = ChatMessage(
      id: messageId,
      senderId: _uid!,
      text: text,
      createdAt: null,
      clientCreatedAt: DateTime.now().toUtc(),
      hasPendingWrites: true,
    );

    setState(() {
      _outgoing[messageId] = _OutgoingMessage(message, 'Pending');
      _controller.clear();
    });

    _scrollToLatest();

    // This write may remain pending while offline.
    // The composer is not disabled while it completes.
    try {
      await _service.sendMessage(
        groupId: widget.groupId,
        messageId: messageId,
        text: text,
      );

      if (!mounted || _locked) return;

      if (_outgoing.containsKey(messageId)) {
        setState(() {
          _outgoing[messageId] = _OutgoingMessage(message, 'Sent');
        });
      }
    } catch (_) {
      if (!mounted || _locked) return;

      if (_outgoing.containsKey(messageId)) {
        setState(() {
          _outgoing[messageId] = _OutgoingMessage(message, 'Failed');
        });
      }

      _showMessage(
        'Message not delivered. '
        'Check your connection and membership.',
      );
    }
  }

  Future<void> _deleteMessage(ChatMessage message) async {
    if (!_showHistory ||
        _uid == null ||
        !message.canDelete(_uid) ||
        _deleting.contains(message.id)) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete message?'),
          content: const Text(
            'The message will be replaced with a deleted '
            'message placeholder for everyone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted ||
        _locked ||
        !_showHistory ||
        _service.currentUserId != _uid ||
        confirmed != true) {
      return;
    }

    setState(() => _deleting.add(message.id));

    try {
      await _service.deleteMessage(
        groupId: widget.groupId,
        messageId: message.id,
      );
    } catch (_) {
      if (!_locked) {
        _showMessage('Unable to delete the message.');
      }
    } finally {
      if (mounted) {
        setState(() => _deleting.remove(message.id));
      }
    }
  }

  void _loadOlderMessages() {
    if (!_showHistory || _limit >= 200) return;

    _limit += GroupChatService.pageSize;
    _listenToMessages();
  }

  String _senderLabel(String senderId) {
    if (senderId == _uid) return 'You';

    final shortId = senderId.length > 8 ? senderId.substring(0, 8) : senderId;

    return 'Member $shortId';
  }

  String _formatTime(DateTime time) {
    return MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(time.toLocal()));
  }

  Widget _buildNotice(String message) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      color: colors.secondaryContainer,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.onSecondaryContainer),
      ),
    );
  }

  Widget _buildBubble(
    ChatMessage message, {
    String? deliveryStatus,
    bool localOnly = false,
  }) {
    final mine = message.senderId == _uid;
    final colors = Theme.of(context).colorScheme;

    final status =
        deliveryStatus ?? (message.hasPendingWrites ? 'Pending' : 'Sent');

    final background = mine
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;

    final foreground = mine ? colors.onPrimaryContainer : colors.onSurface;

    return Align(
      key: ValueKey('message-${message.id}'),
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Card(
          color: background,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _senderLabel(message.senderId),
                  style: TextStyle(
                    color: foreground,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  message.displayText,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 15,
                    fontStyle: message.isDeleted
                        ? FontStyle.italic
                        : FontStyle.normal,
                  ),
                ),

                const SizedBox(height: 6),

                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      _formatTime(message.displayTime),
                      style: TextStyle(color: foreground, fontSize: 11),
                    ),

                    if (mine)
                      Text(
                        status,
                        style: TextStyle(
                          fontSize: 11,
                          color: status == 'Failed' ? colors.error : foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                    if (mine)
                      Icon(
                        status == 'Pending'
                            ? Icons.schedule
                            : status == 'Failed'
                            ? Icons.error_outline
                            : Icons.check,
                        size: 14,
                        color: status == 'Failed' ? colors.error : foreground,
                      ),
                  ],
                ),

                if (localOnly && status == 'Failed')
                  TextButton(
                    onPressed: () {
                      setState(() => _outgoing.remove(message.id));
                    },
                    child: const Text('Dismiss failed message'),
                  ),

                if (!localOnly &&
                    mine &&
                    _showHistory &&
                    !message.isDeleted &&
                    !message.hasPendingWrites)
                  TextButton(
                    onPressed: _deleting.contains(message.id)
                        ? null
                        : () => _deleteMessage(message),
                    child: Text(
                      _deleting.contains(message.id)
                          ? 'Deleting...'
                          : 'Delete message',
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessages() {
    final Map<String, ChatMessage> visible = {};

    // Hide previously downloaded conversation history
    // whenever membership or the query is unverified.
    if (_showHistory) {
      for (final message in _snapshot!.messages) {
        visible[message.id] = message;
      }
    }

    // The current user's locally composed messages may
    // remain visible while waiting for reconnection.
    if (_previouslyVerified) {
      for (final entry in _outgoing.entries) {
        visible[entry.key] = entry.value.message;
      }
    }

    final messages = visible.values.toList()
      ..sort(ChatMessage.compareChronologically);

    final latestFirst = messages.reversed.toList();

    final canLoadOlder =
        _showHistory && _limit < 200 && _snapshot!.messages.length >= _limit;

    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _showHistory
                ? 'No messages yet. Start the conversation!'
                : 'Waiting for verified chat data.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: latestFirst.length + (canLoadOlder ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == latestFirst.length) {
          return Center(
            child: TextButton.icon(
              onPressed: _loadOlderMessages,
              icon: const Icon(Icons.history),
              label: const Text('Load older messages'),
            ),
          );
        }

        final message = latestFirst[index];
        final local = _outgoing[message.id];

        return _buildBubble(
          message,
          deliveryStatus: local?.status,
          localOnly: local != null,
        );
      },
    );
  }

  Widget _buildComposer() {
    final enabled = _canSend;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: enabled,
              maxLength: ChatMessage.maximumLength,
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: enabled
                    ? 'Type a message...'
                    : 'Membership verification required',
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),

          const SizedBox(width: 8),

          IconButton.filled(
            tooltip: 'Send message',
            onPressed: enabled && ChatMessage.isValidText(_controller.text)
                ? _sendMessage
                : null,
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.groupName, overflow: TextOverflow.ellipsis),
            const Text('Group Chat', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),

      body: SafeArea(
        child: _locked
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_outline, size: 48),

                      const SizedBox(height: 16),

                      Text(_lockReason, textAlign: TextAlign.center),

                      const SizedBox(height: 16),

                      OutlinedButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: const Text('Return to group'),
                      ),
                    ],
                  ),
                ),
              )
            : Column(
                children: [
                  if (_access == null)
                    _buildNotice('Verifying membership...')
                  else if (_access == ChatAccess.unverified)
                    _buildNotice(
                      _previouslyVerified
                          ? 'Membership unverified. '
                                'History is hidden. '
                                'Outgoing messages may remain pending.'
                          : 'Connect to verify your membership.',
                    )
                  else if (!_showHistory)
                    _buildNotice('Waiting for server-confirmed chat history.'),

                  if (_showHistory && _limit >= 200)
                    _buildNotice('Showing up to 200 recent messages.'),

                  Expanded(child: _buildMessages()),

                  const Divider(height: 1),

                  _buildComposer(),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _listenerVersion++;

    unawaited(_authSubscription?.cancel());
    unawaited(_accessSubscription?.cancel());
    unawaited(_messagesSubscription?.cancel());

    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }
}
