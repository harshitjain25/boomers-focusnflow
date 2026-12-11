import 'dart:async';

import 'package:image_picker/image_picker.dart';

import '../models/chat_attachment.dart';
import '../services/chat_attachment_service.dart';
import '../widgets/chat_image_view.dart';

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
  final ChatAttachmentService? attachmentService;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    this.groupName = 'Group Chat',
    this.service,
    this.attachmentService,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  late final GroupChatService _service;
  late final String? _uid;

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  XFile? _selectedImage;

  bool _pickingImage = false;
  bool _uploadingImage = false;

  double? _imageProgress;

  // Invalidates operations after membership
  // or account changes.
  int _attachmentEpoch = 0;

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
      _uid != null &&
      _service.currentUserId == _uid &&
      _access == ChatAccess.member &&
      _snapshot != null &&
      !_snapshot!.isFromCache;
  bool get _canUseAttachments =>
      widget.attachmentService?.isAvailable == true &&
      _showHistory &&
      _canSend &&
      _service.currentUserId == _uid;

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
      } else {
        _attachmentEpoch++;

        _selectedImage = null;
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
      _attachmentEpoch++;

      _selectedImage = null;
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

  Future<void> _chooseImage() async {
    final service = widget.attachmentService;

    if (service == null ||
        !_canUseAttachments ||
        _pickingImage ||
        _uploadingImage) {
      return;
    }

    final epoch = _attachmentEpoch;

    setState(() {
      _pickingImage = true;
    });

    try {
      final file = await service.pickImage();

      if (!mounted ||
          !_canUseAttachments ||
          epoch != _attachmentEpoch ||
          file == null) {
        return;
      }

      final size = await file.length();

      if (!mounted || !_canUseAttachments || epoch != _attachmentEpoch) {
        return;
      }

      if (!ChatAttachment.isValidSize(size)) {
        _showMessage('Please select an image up to 5 MiB.');

        return;
      }

      setState(() {
        _selectedImage = file;
      });
    } on AttachmentActionException catch (error) {
      if (mounted && _canUseAttachments) {
        _showMessage(error.message);
      }
    } catch (_) {
      if (mounted && _canUseAttachments) {
        _showMessage('Unable to select an image.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _pickingImage = false;
        });
      }
    }
  }

  Future<void> _sendSelectedImage() async {
    final service = widget.attachmentService;
    final file = _selectedImage;

    if (service == null ||
        file == null ||
        !_canUseAttachments ||
        _uploadingImage) {
      return;
    }

    final epoch = _attachmentEpoch;

    final caption = _controller.text.trim();

    bool operationActive() {
      return mounted && _canUseAttachments && epoch == _attachmentEpoch;
    }

    setState(() {
      _uploadingImage = true;
      _imageProgress = null;

      // Do not automatically resend an attachment
      // whose publication outcome may be uncertain.
      _selectedImage = null;
    });

    try {
      await service.sendImage(
        groupId: widget.groupId,

        file: file,

        caption: caption,

        isActive: operationActive,

        onProgress: (progress) {
          if (!operationActive()) return;

          setState(() {
            _imageProgress = progress;
          });
        },
      );

      if (!operationActive()) return;

      setState(() {
        if (_controller.text.trim() == caption) {
          _controller.clear();
        }
      });

      _showMessage('Image shared successfully.');

      _scrollToLatest();
    } on AttachmentActionException catch (error) {
      if (operationActive()) {
        _showMessage(error.message);
      }
    } catch (_) {
      if (operationActive()) {
        _showMessage(
          'Unable to confirm the image message. '
          'Check the conversation before sending again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _uploadingImage = false;
          _imageProgress = null;
        });
      }
    }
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
                if (_canUseAttachments &&
                    message.hasImage &&
                    !message.hasPendingWrites &&
                    !localOnly) ...[
                  ChatImageView(
                    key: ValueKey('image-${message.id}'),

                    loadImage: () {
                      return widget.attachmentService!.downloadImage(
                        groupId: widget.groupId,
                        messageId: message.id,
                      );
                    },
                  ),

                  const SizedBox(height: 8),
                ],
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

  Widget _buildAttachmentPanel() {
    if (!_canUseAttachments) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;

    if (_uploadingImage) {
      final progress = _imageProgress;

      final publishing = progress != null && progress >= 1;

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),

        child: Card(
          color: colors.secondaryContainer,

          child: Padding(
            padding: const EdgeInsets.all(12),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Row(
                  children: [
                    const Icon(Icons.cloud_upload),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        publishing
                            ? 'Publishing message...'
                            : 'Uploading image...',
                      ),
                    ),

                    if (progress != null) Text('${(progress * 100).round()}%'),
                  ],
                ),

                const SizedBox(height: 12),

                LinearProgressIndicator(
                  value: publishing ? null : progress,

                  semanticsLabel: 'Image upload progress',
                ),
              ],
            ),
          ),
        ),
      );
    }

    final file = _selectedImage;

    if (file == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),

      child: Card(
        color: colors.secondaryContainer,

        child: Padding(
          padding: const EdgeInsets.all(12),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  const Icon(Icons.image_outlined, size: 32),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          file.name,

                          maxLines: 2,

                          overflow: TextOverflow.ellipsis,
                        ),

                        const Text('JPEG or PNG · Up to 5 MiB'),
                      ],
                    ),
                  ),

                  IconButton(
                    tooltip: 'Remove selected image',

                    onPressed: () {
                      setState(() {
                        _selectedImage = null;
                      });
                    },

                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              const Text(
                'Use the message field to add '
                'an optional caption.',
              ),

              const SizedBox(height: 8),

              FilledButton.icon(
                onPressed: _sendSelectedImage,

                icon: const Icon(Icons.send),

                label: const Text('Send Image'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    final enabled = _canSend && !_uploadingImage;

    final attachmentSelected = _selectedImage != null;

    return Column(
      mainAxisSize: MainAxisSize.min,

      children: [
        _buildAttachmentPanel(),

        Padding(
          padding: const EdgeInsets.all(12),

          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,

            children: [
              // Only shown in the isolated demo.
              if (widget.attachmentService?.isAvailable == true)
                IconButton(
                  tooltip: 'Attach image',

                  onPressed:
                      _canUseAttachments && !_pickingImage && !_uploadingImage
                      ? _chooseImage
                      : null,

                  icon: const Icon(Icons.attach_file),
                ),

              Expanded(
                child: TextField(
                  controller: _controller,

                  enabled: enabled,

                  maxLength: ChatMessage.maximumLength,

                  minLines: 1,

                  maxLines: 4,

                  decoration: InputDecoration(
                    hintText: _uploadingImage
                        ? 'Uploading image...'
                        : attachmentSelected
                        ? 'Add an optional caption...'
                        : enabled
                        ? 'Type a message...'
                        : 'Membership verification required',

                    counterText: '',

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),

                  onChanged: (_) {
                    setState(() {});
                  },
                ),
              ),

              const SizedBox(width: 8),

              IconButton.filled(
                tooltip: 'Send message',

                onPressed:
                    enabled &&
                        !attachmentSelected &&
                        ChatMessage.isValidText(_controller.text)
                    ? _sendMessage
                    : null,

                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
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
    _attachmentEpoch++;

    unawaited(_authSubscription?.cancel());
    unawaited(_accessSubscription?.cancel());
    unawaited(_messagesSubscription?.cancel());

    _controller.dispose();
    _scrollController.dispose();

    super.dispose();
  }
}
