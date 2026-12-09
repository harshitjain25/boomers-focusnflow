import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/study_course.dart';
import '../models/study_group.dart';
import '../services/course_group_service.dart';

class CreateGroupScreen extends StatefulWidget {
  final StudyCourse course;
  final CourseGroupService service;

  const CreateGroupScreen({
    super.key,
    required this.course,
    required this.service,
  });

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _capacity = 5;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createGroup() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() => _saving = true);

    try {
      final groupId = await widget.service.createGroup(
        courseId: widget.course.id,
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        capacity: _capacity,
      );

      if (!mounted) return;

      setState(() => _saving = false);

      // Return the created group ID to the previous screen.
      Navigator.of(context).pop(groupId);
    } on GroupActionException catch (error) {
      if (mounted) {
        _showError(error.message);
      }
    } on FirebaseException catch (error) {
      if (mounted) {
        if (error.code == 'permission-denied') {
          _showError('You do not have permission to create a group.');
        } else {
          _showError(
            'Unable to create the group. '
            'Check your connection and try again.',
          );
        }
      }
    } catch (_) {
      if (mounted) {
        _showError('Unable to create the group.');
      }
    } finally {
      if (mounted && _saving) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Create Study Group')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Start a study group',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Create a space where classmates can '
                  'study and collaborate together.',
                ),

                const SizedBox(height: 20),

                Card(
                  child: ListTile(
                    leading: const Icon(Icons.school_outlined),
                    title: Text(widget.course.displayName),
                    subtitle: Text(widget.course.semester),
                  ),
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: _nameController,
                  enabled: !_saving,
                  maxLength: StudyGroup.maximumNameLength,
                  decoration: const InputDecoration(
                    labelText: 'Group name',
                    hintText: 'Final Exam Study Group',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                  validator: (value) {
                    if (!StudyGroup.isValidName(value ?? '')) {
                      return 'Enter a valid group name.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                TextFormField(
                  controller: _descriptionController,
                  enabled: !_saving,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Private description',
                    hintText: 'What will your group study?',
                    helperText: 'Visible to group members only.',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length > 500) {
                      return 'Description is too long.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<int>(
                  initialValue: _capacity,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Maximum members',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.people_outline),
                  ),
                  items: List.generate(
                    StudyGroup.maximumCapacity - StudyGroup.minimumCapacity + 1,
                    (index) {
                      final capacity = index + StudyGroup.minimumCapacity;

                      return DropdownMenuItem(
                        value: capacity,
                        child: Text('$capacity students'),
                      );
                    },
                  ),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _capacity = value);
                          }
                        },
                ),

                const SizedBox(height: 16),

                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.admin_panel_settings_outlined),
                  title: Text('You will be the group owner'),
                  subtitle: Text(
                    'Your membership counts toward capacity. '
                    'You can manage ordinary group members.',
                  ),
                ),

                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _saving ? null : _createGroup,
                  icon: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add),
                  label: Text(_saving ? 'Creating...' : 'Create Group'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
