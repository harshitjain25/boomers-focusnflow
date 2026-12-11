import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class ChatImageView extends StatefulWidget {
  final Future<Uint8List> Function() loadImage;

  const ChatImageView({super.key, required this.loadImage});

  @override
  State<ChatImageView> createState() => _ChatImageViewState();
}

class _ChatImageViewState extends State<ChatImageView> {
  ImageProvider? _image;

  bool _loading = false;
  bool _failed = false;

  Future<void> _load() async {
    if (_loading || _image != null) return;

    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      final bytes = await widget.loadImage();

      // The widget may have been removed because
      // membership was revoked or the message deleted.
      if (!mounted) return;

      if (bytes.isEmpty) {
        throw StateError('Empty image');
      }

      final provider = ResizeImage(
        MemoryImage(bytes),
        width: 720,
        allowUpscaling: false,
      );

      setState(() {
        _image = provider;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _failed = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  void _hide() {
    final provider = _image;

    setState(() {
      _image = null;
      _failed = false;
    });

    if (provider != null) {
      unawaited(provider.evict());
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _image;

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(16),

        child: Column(
          children: [
            LinearProgressIndicator(),

            SizedBox(height: 8),

            Text('Loading image...'),
          ],
        ),
      );
    }

    if (provider != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),

            child: Image(
              image: provider,

              width: double.infinity,

              fit: BoxFit.contain,

              semanticLabel: 'Shared study group image',

              errorBuilder: (context, error, stackTrace) {
                return const Padding(
                  padding: EdgeInsets.all(12),

                  child: Text('Unable to display this image.'),
                );
              },
            ),
          ),

          TextButton.icon(
            onPressed: _hide,

            icon: const Icon(Icons.visibility_off_outlined),

            label: const Text('Hide Image'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        if (_failed)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),

            child: Text(
              'Unable to load image. '
              'Check your connection and access.',
            ),
          ),

        OutlinedButton.icon(
          onPressed: _load,

          icon: const Icon(Icons.image_outlined),

          label: Text(_failed ? 'Retry Image' : 'View Image'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    final provider = _image;

    if (provider != null) {
      unawaited(provider.evict());
    }

    super.dispose();
  }
}
