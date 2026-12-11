import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/session_push_payload.dart';
import '../widgets/session_link_button.dart';
import 'linked_session_screen.dart';

class SessionLinkDemoScreen extends StatefulWidget {
  final FirebaseFirestore firestore;
  final FirebaseAuth auth;

  const SessionLinkDemoScreen({
    super.key,
    required this.firestore,
    required this.auth,
  });

  @override
  State<SessionLinkDemoScreen> createState() => _SessionLinkDemoScreenState();
}

class _SessionLinkDemoScreenState extends State<SessionLinkDemoScreen> {
  String _rawPayload = '';

  SessionPushPayload? _parse() {
    try {
      final decoded = jsonDecode(_rawPayload);

      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      return SessionPushPayload.fromData(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final available =
        kDebugMode &&
        widget.firestore.app.options.projectId == 'demo-focusnflow' &&
        widget.firestore.app.name == 'focusnflow-local' &&
        widget.auth.app.name == widget.firestore.app.name;

    final payload = _parse();

    return Scaffold(
      appBar: AppBar(title: const Text('Session Link Tester')),

      body: !available
          ? const Center(child: Text('Local debug environment required.'))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),

                children: [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),

                      child: Text(
                        'LOCAL EMULATOR ONLY\n'
                        'Simulate opening a notification '
                        'using a structured JSON payload.',
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    minLines: 8,
                    maxLines: 12,
                    autocorrect: false,
                    enableSuggestions: false,

                    decoration: const InputDecoration(
                      labelText: 'Notification JSON',

                      alignLabelWithHint: true,

                      border: OutlineInputBorder(),
                    ),

                    onChanged: (value) {
                      setState(() {
                        _rawPayload = value;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  if (payload == null)
                    const Text('Enter a valid notification payload.')
                  else ...[
                    const Text('Valid payload'),

                    const SizedBox(height: 8),

                    Text(payload.displayTitle),

                    const SizedBox(height: 16),

                    SessionLinkButton(
                      onOpen: (linkContext) {
                        return openVerifiedSession(
                          context: linkContext,

                          payload: payload,

                          firestore: widget.firestore,

                          auth: widget.auth,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
