import 'dart:async';

import 'models/session_push_payload.dart';
import 'services/push_event_deduplicator.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';

// ==============================================
// Dedicated Android FCM demonstration entry point
// ==============================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Prevent this diagnostic screen from being
  // used as a production release entry point.
  if (!kDebugMode ||
      kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('FCM demo requires an Android debug build.'),
          ),
        ),
      ),
    );

    return;
  }

  try {
    final app = await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Verify that we are connected to the intended
    // real Firebase project, not the local emulator.
    if (app.options.projectId != 'boomers-focusnflow-82bff') {
      throw StateError('Unexpected Firebase project.');
    }

    runApp(const FocusNFlowFcmDemo());
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'Unable to initialize the FCM demo. '
              'Check your Firebase configuration.',
            ),
          ),
        ),
      ),
    );
  }
}

// ==============================================
// Demo application
// ==============================================

class FocusNFlowFcmDemo extends StatelessWidget {
  const FocusNFlowFcmDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FocusNFlow FCM Demo',

      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),

        useMaterial3: true,
      ),

      home: const FcmDemoScreen(),
    );
  }
}

// ==============================================
// Notification diagnostic screen
// ==============================================

class FcmDemoScreen extends StatefulWidget {
  const FcmDemoScreen({super.key});

  @override
  State<FcmDemoScreen> createState() => _FcmDemoScreenState();
}

class _FcmDemoScreenState extends State<FcmDemoScreen> {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  StreamSubscription<String>? _registrationSubscription;

  StreamSubscription<RemoteMessage>? _foregroundSubscription;

  StreamSubscription<RemoteMessage>? _openedSubscription;

  String? _installationId;

  String _permissionStatus = 'Not checked';

  String _status = 'Ready to initialize FCM';

  bool _busy = false;

  int _foregroundCount = 0;

  int _openedCount = 0;

  final List<String> _events = [];
  final PushEventDeduplicator _deduplicator = PushEventDeduplicator();

  int _duplicateCount = 0;

  int _invalidCount = 0;

  void _handlePush(
    RemoteMessage message,
    PushInteraction interaction,
    String source,
  ) {
    if (!mounted) return;

    final payload = SessionPushPayload.fromData(message.data);

    // Reject missing or malformed payloads.
    if (payload == null) {
      setState(() {
        _invalidCount++;
      });

      _recordEvent('Invalid notification payload ignored');

      return;
    }

    // Ignore repeated logical notification events.
    if (!_deduplicator.accept(payload, interaction)) {
      setState(() {
        _duplicateCount++;
      });

      _recordEvent('Duplicate notification ignored');

      return;
    }

    setState(() {
      if (interaction == PushInteraction.received) {
        _foregroundCount++;
      } else {
        _openedCount++;
      }
    });

    _recordEvent('$source: ${payload.displayTitle}');

    if (interaction == PushInteraction.received) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(payload.displayTitle)));
    }

    // This diagnostic screen does not access
    // emulator groups or navigate to private sessions.
  }

  // ============================================
  // Initialize FCM listeners
  // ============================================

  @override
  void initState() {
    super.initState();

    // Subscribe before explicitly registering
    // the installation with FCM.
    _registrationSubscription = _messaging.onRegistered.listen(
      (installationId) {
        if (!mounted) return;

        setState(() {
          _installationId = installationId;

          _status = 'Device registration successful';
        });
      },

      onError: (Object error) {
        if (!mounted) return;

        setState(() {
          _status = 'Device registration failed';
        });
      },
    );

    // Messages received while the app is open.
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) {
      _handlePush(message, PushInteraction.received, 'Foreground');
    });

    // Notification tapped while the app
    // was in the background.
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
      message,
    ) {
      _handlePush(
        message,
        PushInteraction.opened,
        'Background notification opened',
      );
    });

    unawaited(_checkInitialMessage());
    unawaited(_checkPermission());
  }

  // ============================================
  // Notification opened from terminated state
  // ============================================

  Future<void> _checkInitialMessage() async {
    try {
      final message = await _messaging.getInitialMessage();

      if (!mounted || message == null) return;

      _handlePush(
        message,
        PushInteraction.opened,
        'Terminated-state notification opened',
      );
    } catch (_) {
      _recordEvent('Unable to check initial notification');
    }
  }

  // ============================================
  // Check notification permission
  // ============================================

  Future<void> _checkPermission() async {
    try {
      final settings = await _messaging.getNotificationSettings();

      if (!mounted) return;

      setState(() {
        _permissionStatus = settings.authorizationStatus.name;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _permissionStatus = 'Unavailable';
      });
    }
  }

  // ============================================
  // Request permission and register device
  // ============================================

  Future<void> _initializeMessaging() async {
    if (_busy) return;

    setState(() {
      _busy = true;
      _status = 'Checking FCM support...';
    });

    try {
      final supported = await _messaging.isSupported();

      if (!mounted) return;

      if (!supported) {
        setState(() {
          _status =
              'Firebase Messaging is not '
              'supported on this device.';
        });

        return;
      }

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (!mounted) return;

      final authorization = settings.authorizationStatus;

      setState(() {
        _permissionStatus = authorization.name;
      });

      if (authorization != AuthorizationStatus.authorized &&
          authorization != AuthorizationStatus.provisional) {
        setState(() {
          _status =
              'Notification permission denied. '
              'Enable notifications in Android settings.';
        });

        return;
      }

      setState(() {
        _status = 'Registering device...';
      });

      // The installation ID is delivered
      // through the onRegistered listener.
      await _messaging.register().timeout(const Duration(seconds: 30));

      if (!mounted) return;

      if (_installationId == null) {
        setState(() {
          _status =
              'Registration requested. '
              'Awaiting installation ID.';
        });
      }
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _status =
            'Registration timed out. '
            'Check your internet connection.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _status =
            'FCM registration failed. '
            'Check Firebase and Google Play services.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  // ============================================
  // Record diagnostic events
  // ============================================

  void _recordEvent(String event) {
    if (!mounted) return;

    final time = TimeOfDay.now().format(context);

    setState(() {
      _events.insert(0, '$time — $event');

      // Keep a bounded diagnostic history.
      if (_events.length > 30) {
        _events.removeLast();
      }
    });
  }

  // ============================================
  // Copy installation ID for Firebase Console
  // ============================================

  Future<void> _copyInstallationId() async {
    final installationId = _installationId;

    if (installationId == null) return;

    await Clipboard.setData(ClipboardData(text: installationId));

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Installation ID copied')));
  }

  // ============================================
  // Status card
  // ============================================

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Firebase Messaging Status',

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            const Text('Project: boomers-focusnflow-82bff'),

            const SizedBox(height: 8),

            Text('Permission: $_permissionStatus'),

            const SizedBox(height: 8),

            Text(_status),

            const SizedBox(height: 16),

            if (_busy)
              const LinearProgressIndicator()
            else
              SizedBox(
                width: double.infinity,

                child: FilledButton.icon(
                  onPressed: _initializeMessaging,

                  icon: const Icon(Icons.notifications_active),

                  label: const Text('Enable Push Notifications'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Installation identifier card
  // ============================================

  Widget _buildRegistrationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Device Registration',

              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            if (_installationId == null)
              const Text('Device registration is not yet confirmed.')
            else ...[
              const Text('Firebase Installation ID'),

              const SizedBox(height: 8),

              SelectableText(_installationId!),

              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: _copyInstallationId,

                icon: const Icon(Icons.copy),

                label: const Text('Copy Installation ID'),
              ),

              const SizedBox(height: 8),

              const Text(
                'Use this identifier only for '
                'your private Firebase Console test.',
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================
  // Notification event counters
  // ============================================

  Widget _buildCounters() {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                children: [
                  const Icon(Icons.notifications_outlined),

                  const SizedBox(height: 8),

                  Text(
                    '$_foregroundCount',

                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Text('Foreground', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),

        Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),

              child: Column(
                children: [
                  const Icon(Icons.touch_app),

                  const SizedBox(height: 8),

                  Text(
                    '$_openedCount',

                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const Text('Opened', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================
  // Main screen
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FocusNFlow FCM Demo')),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),

          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(12),

                child: Text(
                  'REAL FIREBASE — DEBUG TEST ONLY\n'
                  'No group or user data is accessed.',
                ),
              ),
            ),

            const SizedBox(height: 12),

            _buildStatusCard(),

            _buildRegistrationCard(),

            _buildCounters(),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Notification Validation',

                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text('Duplicates ignored: $_duplicateCount'),

                    Text('Invalid payloads: $_invalidCount'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text(
              'Notification Events',

              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            if (_events.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),

                  child: Text('No notifications received yet.'),
                ),
              ),

            for (final event in _events)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.notifications),

                  title: Text(event),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================
  // Clean up listeners
  // ============================================

  @override
  void dispose() {
    unawaited(_registrationSubscription?.cancel());

    unawaited(_foregroundSubscription?.cancel());

    unawaited(_openedSubscription?.cancel());

    super.dispose();
  }
}
