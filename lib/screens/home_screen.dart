import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import 'profile_screen.dart';
import 'study_planner_screen.dart';
import 'room_discovery_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.user});

  final User user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _signingOut = false;

  late Future<UserProfile?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = ProfileService().getProfile();
  }

  void _refreshProfile() {
    setState(() {
      _profileFuture = ProfileService().getProfile();
    });
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );

    if (mounted) {
      _refreshProfile();
    }
  }

  Future<void> _logout() async {
    setState(() => _signingOut = true);

    try {
      await AuthService().logout();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to sign out. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Widget _featureCard({
    required IconData icon,
    required String title,
    required String description,
    required int index,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 12,
        ),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          foregroundColor: colors.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }

  Widget _dashboard() {
    final colors = Theme.of(context).colorScheme;

    return RefreshIndicator(
      onRefresh: () async {
        _refreshProfile();
        await _profileFuture;
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FutureBuilder<UserProfile?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              final profile = snapshot.data;

              final name =
                  profile?.displayName ?? widget.user.displayName ?? 'Student';

              final weeklyMinutes =
                  profile?.availability.fold<int>(
                    0,
                    (total, window) =>
                        total + window.endMinute - window.startMinute,
                  ) ??
                  0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hi, $name!',
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 8),

                  const Text('Let’s make your study time count.'),

                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.calendar_month,
                          color: colors.onPrimary,
                          size: 32,
                        ),

                        const SizedBox(height: 16),

                        Text(
                          'Your study week',
                          style: TextStyle(
                            color: colors.onPrimary,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (snapshot.connectionState == ConnectionState.waiting)
                          CircularProgressIndicator(color: colors.onPrimary)
                        else if (snapshot.hasError)
                          Text(
                            'Unable to load your study availability.',
                            style: TextStyle(color: colors.onPrimary),
                          )
                        else ...[
                          Text(
                            '${(weeklyMinutes / 60).toStringAsFixed(1)} '
                            'hours available per week',
                            style: TextStyle(
                              color: colors.onPrimary,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text(
                            '${profile?.courseIds.length ?? 0} enrolled courses',
                            style: TextStyle(color: colors.onPrimary),
                          ),
                        ],

                        const SizedBox(height: 20),

                        FilledButton.tonalIcon(
                          onPressed: _openProfile,
                          icon: const Icon(Icons.edit_calendar),
                          label: const Text('Update availability'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 28),

          Text('Quick access', style: Theme.of(context).textTheme.titleLarge),

          const SizedBox(height: 12),

          _featureCard(
            icon: Icons.checklist,
            title: 'Study Planner',
            description: 'Organize tasks and study schedules',
            index: 1,
          ),

          _featureCard(
            icon: Icons.meeting_room_outlined,
            title: 'Find a Study Room',
            description: 'Explore available campus study spaces',
            index: 2,
          ),

          _featureCard(
            icon: Icons.groups_outlined,
            title: 'Study Groups',
            description: 'Connect with classmates and study together',
            index: 3,
          ),
        ],
      ),
    );
  }

  Widget _pendingFeature(String title, IconData icon) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('This feature is currently under development.'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _dashboard(),
      StudyPlannerScreen(
        key: ValueKey(widget.user.uid),
        userId: widget.user.uid,
      ),
      const RoomDiscoveryScreen(),
      _pendingFeature('Study Groups', Icons.groups_outlined),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'FocusNFlow',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'My profile',
            icon: const Icon(Icons.person_outline),
            onPressed: _openProfile,
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _signingOut ? null : _logout,
          ),
        ],
      ),

      body: pages[_selectedIndex],

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: 'Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Groups',
          ),
        ],
      ),
    );
  }
}
