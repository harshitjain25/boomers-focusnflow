import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'screens/session_link_demo_screen.dart';
import 'config/firebase_environment.dart';
import 'screens/course_groups_screen.dart';
import 'services/course_group_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final environment = await FirebaseEnvironment.initializeDemo();

    runApp(FocusNFlowDemoApp(environment: environment));
  } catch (error) {
    debugPrint('Demo initialization failed: $error');

    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Unable to initialize the local Firebase demo. '
                'Check the emulator configuration and terminal.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================
// Demo application
// ============================================

class FocusNFlowDemoApp extends StatelessWidget {
  final FirebaseEnvironment environment;

  const FocusNFlowDemoApp({super.key, required this.environment});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FocusNFlow Local Demo',

      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),

      home: DemoAuthGate(environment: environment),
    );
  }
}

// ============================================
// Authentication gate
// ============================================

class DemoAuthGate extends StatefulWidget {
  final FirebaseEnvironment environment;

  const DemoAuthGate({super.key, required this.environment});

  @override
  State<DemoAuthGate> createState() => _DemoAuthGateState();
}

class _DemoAuthGateState extends State<DemoAuthGate> {
  late final Stream<User?> _authStream;

  @override
  void initState() {
    super.initState();

    _authStream = widget.environment.auth.authStateChanges();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStream,

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Demo authentication unavailable.')),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snapshot.data;

        if (user == null) {
          return DemoLoginScreen(auth: widget.environment.auth);
        }

        return DemoHomeScreen(
          key: ValueKey(user.uid),
          user: user,
          environment: widget.environment,
        );
      },
    );
  }
}

// ============================================
// Local demo login
// ============================================

class DemoLoginScreen extends StatefulWidget {
  final FirebaseAuth auth;

  const DemoLoginScreen({super.key, required this.auth});

  @override
  State<DemoLoginScreen> createState() => _DemoLoginScreenState();
}

class _DemoLoginScreenState extends State<DemoLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _busy = false;

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _authenticate({required bool register}) async {
    if (_busy) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Only fictional accounts are permitted.
    if (!email.toLowerCase().endsWith('@example.test') || password.length < 6) {
      _message(
        'Use an @example.test email and a disposable '
        'password of at least six characters.',
      );
      return;
    }

    setState(() => _busy = true);

    try {
      if (register) {
        await widget.auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        await widget.auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
    } on FirebaseAuthException catch (error) {
      _message(error.message ?? 'Authentication failed.');
    } catch (_) {
      _message('Unable to connect to the Authentication emulator.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FocusNFlow Local Demo')),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),

          children: [
            const SizedBox(height: 30),

            const Icon(Icons.school_outlined, size: 80),

            const SizedBox(height: 20),

            Text(
              'Welcome to FocusNFlow',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),

            const SizedBox(height: 12),

            const Text(
              'Local Firebase emulator environment. '
              'Use fictional test accounts only.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 30),

            TextField(
              controller: _emailController,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,

              decoration: const InputDecoration(
                labelText: 'Test email',
                hintText: 'student.a@example.test',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _passwordController,
              enabled: !_busy,
              obscureText: true,

              decoration: const InputDecoration(
                labelText: 'Test password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),

            const SizedBox(height: 20),

            if (_busy)
              const Center(child: CircularProgressIndicator())
            else ...[
              FilledButton(
                onPressed: () {
                  _authenticate(register: false);
                },
                child: const Text('Sign In'),
              ),

              OutlinedButton(
                onPressed: () {
                  _authenticate(register: true);
                },
                child: const Text('Create Test Account'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }
}

// ============================================
// Demo home screen
// ============================================

class DemoHomeScreen extends StatefulWidget {
  final User user;
  final FirebaseEnvironment environment;

  const DemoHomeScreen({
    super.key,
    required this.user,
    required this.environment,
  });

  @override
  State<DemoHomeScreen> createState() => _DemoHomeScreenState();
}

class _DemoHomeScreenState extends State<DemoHomeScreen> {
  late final CourseGroupService _groupService;

  @override
  void initState() {
    super.initState();

    // Use only the injected local Firebase instances.
    _groupService = CourseGroupService(
      firestore: widget.environment.firestore,
      auth: widget.environment.auth,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FocusNFlow Demo'),

        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: 'Test notification deep link',
              icon: const Icon(Icons.link),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SessionLinkDemoScreen(
                      firestore: _groupService.firestore,
                      auth: _groupService.auth,
                    ),
                  ),
                );
              },
            ),
          IconButton(
            tooltip: 'Sign out',

            onPressed: () async {
              await widget.environment.auth.signOut();
            },

            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(12),

              color: Theme.of(context).colorScheme.secondaryContainer,

              child: Text(
                'LOCAL EMULATOR ONLY\n'
                '${widget.user.email ?? widget.user.uid}',
                textAlign: TextAlign.center,
              ),
            ),

            Expanded(child: CourseGroupsScreen(service: _groupService)),
          ],
        ),
      ),
    );
  }
}
