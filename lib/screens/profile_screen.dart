import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';
import '../services/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _coursesController = TextEditingController();

  final _service = ProfileService();
  final _availability = <StudyWindow>[];

  bool _allowGroupContact = false;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final profile = await _service.getProfile();

      if (!mounted) return;

      if (profile != null) {
        _nameController.text = profile.displayName;
        _coursesController.text = profile.courseIds.join(', ');
        _availability
          ..clear()
          ..addAll(profile.availability);
        _allowGroupContact = profile.allowGroupContact;
      } else {
        _nameController.text =
            FirebaseAuth.instance.currentUser?.displayName ?? '';
      }
    } catch (_) {
      if (mounted) {
        _loadError = 'Unable to load your profile.';
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatTime(int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);
  }

  Future<void> _addAvailability() async {
    final weekday = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select a day'),
        children: List.generate(
          _days.length,
          (index) => SimpleDialogOption(
            onPressed: () => Navigator.pop(context, index + 1),
            child: Text(_days[index]),
          ),
        ),
      ),
    );

    if (weekday == null || !mounted) return;

    final start = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );

    if (start == null || !mounted) return;

    final end = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 11, minute: 0),
    );

    if (end == null || !mounted) return;

    final startMinute = start.hour * 60 + start.minute;
    final endMinute = end.hour * 60 + end.minute;

    if (endMinute <= startMinute) {
      _showMessage('End time must be after start time.');
      return;
    }

    final overlaps = _availability.any(
      (window) =>
          window.weekday == weekday &&
          startMinute < window.endMinute &&
          endMinute > window.startMinute,
    );

    if (overlaps) {
      _showMessage('This time overlaps an existing study window.');
      return;
    }

    setState(() {
      _availability.add(
        StudyWindow(
          weekday: weekday,
          startMinute: startMinute,
          endMinute: endMinute,
        ),
      );
    });
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    if (_nameController.text.trim().isEmpty) {
      _showMessage('Please enter your name.');
      return;
    }

    setState(() => _saving = true);

    try {
      final courses = _coursesController.text
          .split(',')
          .map((course) => course.trim())
          .where((course) => course.isNotEmpty)
          .toSet()
          .toList();

      await _service.saveProfile(
        UserProfile(
          uid: user.uid,
          displayName: _nameController.text.trim(),
          courseIds: courses,
          allowGroupContact: _allowGroupContact,
          availability: List.of(_availability),
        ),
      );

      if (mounted) {
        _showMessage('Profile saved successfully.');
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to save your profile. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _coursesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_loadError!),
                  TextButton(
                    onPressed: _loadProfile,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const CircleAvatar(
                  radius: 42,
                  child: Icon(Icons.person, size: 42),
                ),

                const SizedBox(height: 24),

                TextField(
                  controller: _nameController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: _coursesController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Enrolled courses',
                    helperText: 'Separate course IDs with commas',
                    border: OutlineInputBorder(),
                  ),
                ),

                SwitchListTile(
                  title: const Text('Allow group contact'),
                  value: _allowGroupContact,
                  onChanged: _saving
                      ? null
                      : (value) {
                          setState(() => _allowGroupContact = value);
                        },
                ),

                const SizedBox(height: 20),

                Text(
                  'Study availability',
                  style: Theme.of(context).textTheme.titleLarge,
                ),

                if (_availability.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('No study availability added yet.'),
                  ),

                ..._availability.asMap().entries.map((entry) {
                  final window = entry.value;

                  return Card(
                    child: ListTile(
                      title: Text(_days[window.weekday - 1]),
                      subtitle: Text(
                        '${_formatTime(window.startMinute)} to '
                        '${_formatTime(window.endMinute)}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _saving
                            ? null
                            : () {
                                setState(() {
                                  _availability.removeAt(entry.key);
                                });
                              },
                      ),
                    ),
                  );
                }),

                OutlinedButton.icon(
                  onPressed: _saving ? null : _addAvailability,
                  icon: const Icon(Icons.add),
                  label: const Text('Add study time'),
                ),

                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _saving ? null : _saveProfile,
                  child: Text(_saving ? 'Saving...' : 'Save Profile'),
                ),
              ],
            ),
    );
  }
}
