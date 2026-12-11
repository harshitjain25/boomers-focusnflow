import 'package:flutter/material.dart';

class SessionLinkButton extends StatefulWidget {
  final Future<void> Function(BuildContext context) onOpen;

  const SessionLinkButton({super.key, required this.onOpen});

  @override
  State<SessionLinkButton> createState() => _SessionLinkButtonState();
}

class _SessionLinkButtonState extends State<SessionLinkButton> {
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await widget.onOpen(context);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open study session.')),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _busy ? null : _open,

      icon: Icon(_busy ? Icons.hourglass_empty : Icons.open_in_new),

      label: Text(_busy ? 'Verifying access...' : 'Open Study Session'),
    );
  }
}
