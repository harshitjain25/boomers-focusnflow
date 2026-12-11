import 'package:flutter/material.dart';

import '../models/study_course.dart';
import '../models/study_group.dart';
import '../services/course_group_service.dart';
import 'create_group_screen.dart';
import 'group_details_screen.dart';

class CourseGroupsScreen extends StatefulWidget {
  final CourseGroupService? service;
  final List<String> preferredCourseIds;

  const CourseGroupsScreen({
    super.key,
    this.service,
    this.preferredCourseIds = const [],
  });

  @override
  State<CourseGroupsScreen> createState() => _CourseGroupsScreenState();
}

class _CourseGroupsScreenState extends State<CourseGroupsScreen> {
  late final CourseGroupService _service;
  late final Stream<List<StudyCourse>> _coursesStream;

  String? _selectedCourseId;
  String _search = '';

  @override
  void initState() {
    super.initState();

    _service = widget.service ?? CourseGroupService();
    _coursesStream = _service.watchCourses();
  }

  Future<void> _openCreateGroup(StudyCourse course) async {
    final groupId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CreateGroupScreen(course: course, service: _service),
      ),
    );

    if (!mounted || groupId == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Study group created successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StudyCourse>>(
      stream: _coursesStream,
      builder: (context, snapshot) {
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Study Groups',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'Find classmates and collaborate '
              'in course-based study groups.',
            ),

            const SizedBox(height: 20),

            if (snapshot.hasError)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Unable to load courses. '
                    'Check your connection and permissions.',
                  ),
                ),
              )
            else if (!snapshot.hasData)
              const Center(child: CircularProgressIndicator())
            else if (snapshot.data!.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No courses available yet.'),
                ),
              )
            else
              ..._buildCourseContent(snapshot.data!),
          ],
        );
      },
    );
  }

  List<Widget> _buildCourseContent(List<StudyCourse> courses) {
    final selectedCourse = courses.firstWhere(
      (course) => course.id == _selectedCourseId,
      orElse: () => courses.firstWhere(
        (course) => widget.preferredCourseIds.contains(course.id),
        orElse: () => courses.first,
      ),
    );

    return [
      Text('Select a course', style: Theme.of(context).textTheme.titleMedium),

      const SizedBox(height: 8),

      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: selectedCourse.id,
            items: courses.map((course) {
              return DropdownMenuItem<String>(
                value: course.id,
                child: Text(
                  course.displayName,
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedCourseId = value;
              });
            },
          ),
        ),
      ),

      const SizedBox(height: 16),

      FilledButton.icon(
        onPressed: () => _openCreateGroup(selectedCourse),
        icon: const Icon(Icons.add),
        label: const Text('Create Group'),
      ),

      const SizedBox(height: 16),

      TextField(
        decoration: const InputDecoration(
          labelText: 'Search study groups',
          hintText: 'Enter a group name',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        onChanged: (value) {
          setState(() => _search = value);
        },
      ),

      const SizedBox(height: 20),

      _CourseGroupResults(
        key: ValueKey(selectedCourse.id),
        courseId: selectedCourse.id,
        service: _service,
        search: _search,
      ),
    ];
  }
}

// This widget owns its Firestore subscription.
// Switching courses disposes the old subscription.
class _CourseGroupResults extends StatefulWidget {
  final String courseId;
  final CourseGroupService service;
  final String search;

  const _CourseGroupResults({
    super.key,
    required this.courseId,
    required this.service,
    required this.search,
  });

  @override
  State<_CourseGroupResults> createState() => _CourseGroupResultsState();
}

class _CourseGroupResultsState extends State<_CourseGroupResults> {
  late final Stream<List<StudyGroup>> _groupsStream;

  @override
  void initState() {
    super.initState();

    _groupsStream = widget.service.watchGroupsByCourse(widget.courseId);
  }

  void _openGroup(StudyGroup group) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) =>
            GroupDetailsScreen(groupId: group.id, service: widget.service),
      ),
    );
  }

  Widget _buildGroupCard(StudyGroup group) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: colors.primaryContainer,
                  child: Icon(
                    Icons.groups_outlined,
                    color: colors.onPrimaryContainer,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        '${group.memberCount} / '
                        '${group.capacity} members',
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            LinearProgressIndicator(
              value: group.memberCount / group.capacity,
              minHeight: 7,
              color: group.isFull ? colors.error : colors.primary,
              semanticsLabel: 'Group membership capacity',
            ),

            const SizedBox(height: 10),

            Text(
              group.isFull
                  ? 'Group is full'
                  : '${group.availableSpots} spots remaining',
              style: TextStyle(
                color: group.isFull ? colors.error : colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openGroup(group),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('View Group'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<StudyGroup>>(
      stream: _groupsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Unable to load study groups. '
                'Check your connection and permissions.',
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final groups = snapshot.data!
            .where(
              (group) =>
                  group.isValid &&
                  group.belongsToCourse(widget.courseId) &&
                  group.matchesSearch(widget.search),
            )
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${groups.length} groups found',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            const SizedBox(height: 12),

            const Text(
              'Membership availability is confirmed '
              'when you join a group.',
            ),

            const SizedBox(height: 12),

            if (groups.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.groups_outlined, size: 48),

                        const SizedBox(height: 12),

                        Text(
                          widget.search.trim().isEmpty
                              ? 'No study groups for this course yet.'
                              : 'No groups match your search.',
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 8),

                        const Text(
                          'Create a group to get started.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...groups.map(_buildGroupCard),
          ],
        );
      },
    );
  }
}
