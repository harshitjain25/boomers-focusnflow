import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/study_task.dart';
import '../models/user_profile.dart';
import '../services/earliest_deadline_scheduler.dart';
import '../services/profile_service.dart';
import '../services/study_task_service.dart';
import '../services/study_history.dart';
import '../services/app_insights.dart';
import '../services/saved_plan_service.dart';
import '../services/schedule_explanations.dart';
import 'course_groups_screen.dart';

class StudyPlannerScreen extends StatefulWidget {
  const StudyPlannerScreen({super.key, required this.userId});

  final String userId;

  @override
  State<StudyPlannerScreen> createState() => _StudyPlannerScreenState();
}

class _StudyPlannerScreenState extends State<StudyPlannerScreen> {
  late final _service = StudyTaskService(widget.userId);
  late var _tasks = _service.watchTasks();
  bool _generatingSchedule = false;
  bool _useHistory = false;
  late final _savedPlans = SavedPlanService(widget.userId);

  @override
  void initState() {
    super.initState();
    unawaited(AppInsights.event('planner_opened'));
  }

  Future<void> _testCrash() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Crashlytics test'),
        content: const Text(
          'This intentionally closes the debug app. Reopen it to upload the test report.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Test crash'),
          ),
        ],
      ),
    );
    if (confirmed == true) AppInsights.crashForDemo();
  }

  Future<void> _showSavedPlan() async {
    try {
      final plan = await _savedPlans.load();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Saved study plan'),
          scrollable: true,
          content: plan == null
              ? const Text(
                  'No plan saved yet. Generate a schedule and save it.',
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generated: ${_formatDueAt(context, (plan['generatedAt'] as Timestamp).toDate())}',
                    ),
                    const Text(
                      'Snapshot only. Regenerate if your tasks or availability change.',
                    ),
                    if (plan['historyAdjusted'] == true)
                      const Text(
                        'Includes history-adjusted duration estimates.',
                      ),
                    const Divider(),
                    for (final block
                        in (plan['blocks'] as List)
                            .cast<Map<String, dynamic>>())
                      _studyBlock(
                        context,
                        title: block['title'] as String,
                        start: (block['start'] as Timestamp).toDate(),
                        end: (block['end'] as Timestamp).toDate(),
                        explanation: savedStudyBlockExplanation(block),
                      ),
                    if ((plan['unscheduled'] as List).isNotEmpty)
                      const Text(
                        'Unscheduled tasks',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    for (final task in plan['unscheduled'] as List)
                      Text("• ${task['title']}: ${task['reason']}"),
                    for (final warning in plan['riskWarnings'] as List)
                      Text('• $warning'),
                  ],
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load saved plan.')),
        );
      }
    }
  }

  Widget _studyBlock(
    BuildContext context, {
    required String title,
    required DateTime start,
    required DateTime end,
    required String? explanation,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title\n${_formatDueAt(context, start)} to ${_formatDueAt(context, end)}',
          ),
          if (explanation != null)
            Text(
              'Why this time? $explanation',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  Future<void> _completeTask(StudyTask task, bool completed) async {
    if (!completed) {
      await _write(() => _service.setCompleted(task.id, false));
      return;
    }
    var input = '';
    final form = GlobalKey<FormState>();
    final actual = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Complete task'),
        content: Form(
          key: form,
          child: TextFormField(
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Actual study minutes (optional)',
              helperText: 'Used only for personal study estimates.',
            ),
            onChanged: (value) => input = value,
            validator: (value) {
              if ((value ?? '').trim().isEmpty) return null;
              final number = int.tryParse(value!.trim());
              return number == null || number < 1 || number > 1440
                  ? 'Enter 1 to 1440 minutes.'
                  : null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, int.tryParse(input.trim()) ?? 0);
              }
            },
            child: const Text('Complete'),
          ),
        ],
      ),
    );
    if (actual == null || !mounted) return;
    await _write(
      () => _service.setCompleted(
        task.id,
        true,
        actualMinutes: actual == 0 ? null : actual,
        estimatedAtCompletion: actual == 0 ? null : task.durationMinutes,
      ),
    );
  }

  Future<void> _generateSchedule(List<StudyTask> tasks) async {
    setState(() => _generatingSchedule = true);

    try {
      final profile = await ProfileService().getProfile();
      if (!mounted) return;

      final availability = profile?.schedulingAvailability ?? [];
      if (availability.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Add study availability outside your class times in My Profile.',
            ),
          ),
        );
        return;
      }

      final now = DateTime.now();
      final maxDailyStudyMinutes = profile?.maxDailyStudyMinutes ?? 0;
      final useHistory = _useHistory;
      final planningTasks = useHistory ? adjustFromHistory(tasks) : tasks;
      final courses = profile?.courseIds ?? const <String>[];
      final historyNotes = <String>[
        if (useHistory)
          for (var i = 0; i < tasks.length; i++)
            if (!tasks[i].completed && tasks[i].durationMinutes > 0)
              historySampleCount(tasks[i], tasks) < 3
                  ? '${tasks[i].title}: limited history; original estimate retained.'
                  : '${tasks[i].title}: ${tasks[i].durationMinutes} → ${planningTasks[i].durationMinutes} min (based on completed tasks).',
      ];
      final baseline = scheduleByEarliestDeadline(
        tasks: planningTasks,
        availability: availability,
        now: now,
        maxDailyStudyMinutes: maxDailyStudyMinutes,
      );
      final needsEstimate = planningTasks.any(
        (task) => !task.completed && task.durationMinutes <= 0,
      );
      final slack = needsEstimate
          ? null
          : scheduleByEarliestDeadline(
              tasks: planningTasks,
              availability: availability,
              now: now,
              maxDailyStudyMinutes: maxDailyStudyMinutes,
              prioritizeBySlack: true,
            );
      final prerequisiteAware = scheduleByEarliestDeadline(
        tasks: planningTasks,
        availability: availability,
        now: now,
        maxDailyStudyMinutes: maxDailyStudyMinutes,
        respectPrerequisites: true,
      );
      final boundedSearch = scheduleWithBoundedSearch(
        tasks: planningTasks,
        availability: availability,
        now: now,
        maxDailyStudyMinutes: maxDailyStudyMinutes,
        breakAfterMinutes: profile?.breakAfterMinutes ?? 0,
      );
      Map<String, String> explanations(
        StudySchedule schedule,
        ScheduleAlgorithm algorithm,
      ) => explainSchedule(
        schedule: schedule,
        algorithm: algorithm,
        now: now,
        maxDailyStudyMinutes: maxDailyStudyMinutes,
        tasks: planningTasks,
        breakAfterMinutes: profile?.breakAfterMinutes ?? 0,
      );

      final baselineExplanations = explanations(
        baseline,
        ScheduleAlgorithm.earliestDeadline,
      );
      final slackExplanations = slack == null
          ? null
          : explanations(slack, ScheduleAlgorithm.slackPriority);
      final prerequisiteExplanations = explanations(
        prerequisiteAware,
        ScheduleAlgorithm.prerequisiteAware,
      );
      final boundedExplanations = explanations(
        boundedSearch.schedule,
        ScheduleAlgorithm.boundedSearch,
      );
      final riskWarnings = deadlineRiskWarnings(boundedSearch.schedule, now);
      unawaited(
        AppInsights.event(
          'plan_generated',
          parameters: {
            'tasks_scheduled': boundedSearch.schedule.blocks.length,
            'tasks_total':
                boundedSearch.schedule.blocks.length +
                boundedSearch.schedule.unscheduled.length,
          },
        ),
      );
      final sensitivityResults = runSensitivityAnalysis(
        tasks: planningTasks,
        availability: availability,
        now: now,
        maxDailyStudyMinutes: maxDailyStudyMinutes,
        breakAfterMinutes: profile?.breakAfterMinutes ?? 0,
      );
      final save = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          String sensitivitySummary(StudySchedule schedule) {
            final count = schedule.blocks.length;
            final total = count + schedule.unscheduled.length;
            final percent = total == 0 ? 0 : (100 * count / total).round();

            final minutes = schedule.unscheduled
                .where((task) => task.durationMinutes > 0)
                .fold<int>(0, (total, task) => total + task.durationMinutes);

            return 'Scheduled: $count of $total ($percent%)\n'
                'Unscheduled work: $minutes min\n'
                'Busiest day: ${busiestDayMinutes(schedule.blocks)} min';
          }

          List<Widget> summarize(
            StudySchedule schedule,
            Map<String, String> blockExplanations,
          ) {
            final scheduled = schedule.blocks.length;
            final total = scheduled + schedule.unscheduled.length;
            final percent = total == 0 ? 0 : (100 * scheduled / total).round();
            final minutes = schedule.unscheduled
                .where((task) => task.durationMinutes > 0)
                .fold<int>(0, (total, task) => total + task.durationMinutes);

            return [
              Text(
                'Scheduled by deadline: $scheduled of $total ($percent%)\n'
                'Unscheduled work: $minutes min\n'
                'Busiest day: ${busiestDayMinutes(schedule.blocks)} min',
              ),
              for (final block in schedule.blocks)
                _studyBlock(
                  dialogContext,
                  title: block.task.title,
                  start: block.start,
                  end: block.end,
                  explanation: blockExplanations[block.task.id]!,
                ),
              if (schedule.unscheduled.isNotEmpty)
                const Text('Unscheduled tasks'),
              for (final task in schedule.unscheduled)
                Text(
                  '• ${task.title} (${schedule.unscheduledReasons[task.id]})',
                ),
            ];
          }

          return AlertDialog(
            title: const Text('Compare study schedules'),
            scrollable: true,
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Today and the next six days'),
                Text(
                  'Maximum daily study time: '
                  '${dailyStudyLimitOptions[maxDailyStudyMinutes]}',
                ),
                if (useHistory) ...[
                  const SizedBox(height: 8),
                  const Text('History-adjusted estimates'),
                  for (final note in historyNotes) Text('• $note'),
                ],
                const SizedBox(height: 8),
                Text(
                  courses.isEmpty
                      ? 'Add enrolled courses in My Profile to discover related groups.'
                      : 'Study resources: explore groups for ${courses.join(', ')}.',
                ),
                if (courses.isNotEmpty)
                  TextButton.icon(
                    icon: const Icon(Icons.groups_outlined),
                    label: const Text('Browse course groups'),
                    onPressed: () => Navigator.of(dialogContext).push<void>(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('Course groups')),
                          body: SafeArea(
                            child: CourseGroupsScreen(
                              preferredCourseIds: courses,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                const Text('Earliest deadline'),
                ...summarize(baseline, baselineExplanations),
                const Divider(height: 24),
                if (slack == null)
                  const Text(
                    'Add a positive time estimate to each unfinished task '
                    'to compare schedules.',
                  )
                else ...[
                  const Text('Slack priority'),
                  ...summarize(slack, slackExplanations!),
                ],
                const Divider(height: 24),
                const Text('Prerequisite-aware'),
                ...summarize(prerequisiteAware, prerequisiteExplanations),
                const Divider(height: 24),
                const Text('Bounded search'),
                ...summarize(boundedSearch.schedule, boundedExplanations),
                Text('Runtime: ${boundedSearch.elapsedMicroseconds} µs'),
                const Divider(height: 24),
                Text(
                  'Deadline risk indicators',
                  style: Theme.of(dialogContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (riskWarnings.isEmpty)
                  const Text('No deadline risks detected in this schedule.')
                else
                  for (final warning in riskWarnings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('• $warning'),
                    ),
                const Divider(height: 24),
                Text(
                  'Sensitivity analysis',
                  style: Theme.of(dialogContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'What-if scenarios. Your saved tasks and profile '
                  'are unchanged.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Current schedule',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(sensitivitySummary(boundedSearch.schedule)),
                if (boundedSearch.hitLimit) const Text('Search limit reached.'),
                for (final scenario in sensitivityResults) ...[
                  const SizedBox(height: 12),
                  Text(
                    scenario.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(sensitivitySummary(scenario.schedule)),
                  if (scenario.hitLimit) const Text('Search limit reached.'),
                ],
                if (boundedSearch.hitLimit)
                  const Text(
                    'Search limit reached. Showing the best result found.',
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Save bounded plan'),
              ),
            ],
          );
        },
      );
      if (save == true && mounted) {
        try {
          await _savedPlans.save(
            schedule: boundedSearch.schedule,
            explanations: boundedExplanations,
            generatedAt: now,
            historyAdjusted: useHistory,
          );
          unawaited(
            AppInsights.event(
              'plan_saved',
              parameters: {
                'tasks_scheduled': boundedSearch.schedule.blocks.length,
              },
            ),
          );
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Study plan saved.')));
          }
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not save plan. Try again.')),
            );
          }
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not generate your schedule. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _generatingSchedule = false);
    }
  }

  Future<void> _openEditor([StudyTask? task]) async {
    final taskOptions = _service.watchTasks();
    final draft = await showDialog<_TaskDraft>(
      context: context,
      builder: (_) => _TaskEditor(task: task, taskOptions: taskOptions),
    );
    if (draft == null || !mounted) return;

    await _write(
      () => _service.saveTask(
        taskId: task?.id,
        title: draft.title,
        dueAt: draft.dueAt,
        durationMinutes: draft.durationMinutes,
        prerequisiteIds: draft.prerequisiteIds,
        importance: draft.importance,
        difficulty: draft.difficulty,
      ),
    );
  }

  Future<void> _write(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the task. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(child: Text('Study Planner', style: text.titleLarge)),
              FilledButton.icon(
                onPressed: _openEditor,
                icon: const Icon(Icons.add),
                label: const Text('Add task'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Use past study times'),
                  value: _useHistory,
                  onChanged: _generatingSchedule
                      ? null
                      : (value) => setState(() => _useHistory = value),
                ),
              ),
              TextButton(
                onPressed: _showSavedPlan,
                child: const Text('Saved plan'),
              ),
            ],
          ),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: AppInsights.plannerTips,
          builder: (context, showTips, _) => showTips
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text(
                    'Planner tip: leave extra time before deadlines and use realistic duration estimates.',
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (AppInsights.allowTestCrash)
          TextButton(
            onPressed: _testCrash,
            child: const Text('Crashlytics demo test'),
          ),
        Expanded(
          child: StreamBuilder<List<StudyTask>>(
            stream: _tasks,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Could not load your tasks.'),
                      TextButton(
                        onPressed: () {
                          setState(() => _tasks = _service.watchTasks());
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              final tasks = snapshot.data;
              if (tasks == null) {
                return const Center(child: CircularProgressIndicator());
              }
              if (tasks.isEmpty) {
                return const Center(
                  child: Text('You have no study tasks yet.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: tasks.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed:
                            _generatingSchedule ||
                                tasks.every((task) => task.completed)
                            ? null
                            : () => _generateSchedule(tasks),
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(
                          _generatingSchedule
                              ? 'Generating schedule…'
                              : 'Generate schedule',
                        ),
                      ),
                    );
                  }

                  final task = tasks[index - 1];
                  return Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: task.completed,
                        semanticLabel: 'Complete ${task.title}',
                        onChanged: (value) => _completeTask(task, value!),
                      ),
                      title: Text(task.title),
                      subtitle: Text(
                        '${_formatDueAt(context, task.dueAt)}'
                        ' · ${task.durationMinutes} min\n'
                        'Importance: ${task.importanceLabel}'
                        ' · Difficulty: ${task.difficultyLabel}',
                      ),
                      trailing: IconButton(
                        tooltip: 'Edit ${task.title}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _openEditor(task),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

typedef _TaskDraft = ({
  String title,
  DateTime dueAt,
  int durationMinutes,
  List<String> prerequisiteIds,
  int importance,
  int difficulty,
});

class _TaskEditor extends StatefulWidget {
  const _TaskEditor({this.task, required this.taskOptions});

  final StudyTask? task;
  final Stream<List<StudyTask>> taskOptions;

  @override
  State<_TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<_TaskEditor> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _duration = TextEditingController(
    text: widget.task?.durationMinutes.toString(),
  );
  late final _prerequisiteIds = <String>{...?widget.task?.prerequisiteIds};
  late DateTime? _dueAt = widget.task?.dueAt;
  bool _showMissingDeadline = false;
  late int _importance = widget.task?.importance ?? 2;
  late int _difficulty = widget.task?.difficulty ?? 2;

  @override
  void dispose() {
    _title.dispose();
    _duration.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initial = _dueAt ?? now;
    final firstYear = initial.year < now.year ? initial.year : now.year;
    final lastYear = initial.year > now.year ? initial.year : now.year;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(firstYear),
      lastDate: DateTime(lastYear + 10, 12, 31),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;

    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _showMissingDeadline = false;
    });
  }

  void _save() {
    final valid = _formKey.currentState!.validate();
    final dueAt = _dueAt;
    if (dueAt == null) {
      setState(() => _showMissingDeadline = true);
      return;
    }
    if (!valid) return;

    Navigator.pop<_TaskDraft>(context, (
      title: _title.text.trim(),
      dueAt: dueAt,
      durationMinutes: int.parse(_duration.text.trim(), radix: 10),
      prerequisiteIds: _prerequisiteIds.toList(),
      importance: _importance,
      difficulty: _difficulty,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final dueAt = _dueAt;
    return AlertDialog(
      title: Text(widget.task == null ? 'Add task' : 'Edit task'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Task title'),
              validator: (value) {
                return value == null || value.trim().isEmpty
                    ? 'Enter a task title.'
                    : null;
              },
            ),
            TextFormField(
              controller: _duration,
              decoration: const InputDecoration(
                labelText: 'Duration (minutes)',
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                final minutes = int.tryParse(value?.trim() ?? '', radix: 10);
                return minutes == null || minutes < 1
                    ? 'Enter a positive whole number.'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: _pickDeadline,
              icon: const Icon(Icons.event_outlined),
              label: Text(
                dueAt == null
                    ? 'Choose due date and time'
                    : _formatDueAt(context, dueAt),
              ),
            ),
            if (_showMissingDeadline)
              Text(
                'Choose a due date and time.',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: _importance,
              decoration: const InputDecoration(labelText: 'Importance'),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Low')),
                DropdownMenuItem(value: 2, child: Text('Medium')),
                DropdownMenuItem(value: 3, child: Text('High')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _importance = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _difficulty,
              decoration: const InputDecoration(labelText: 'Difficulty'),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Easy')),
                DropdownMenuItem(value: 2, child: Text('Medium')),
                DropdownMenuItem(value: 3, child: Text('Hard')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _difficulty = value);
                }
              },
            ),
            const SizedBox(height: 16),
            const Text('Prerequisites (optional)'),
            StreamBuilder<List<StudyTask>>(
              stream: widget.taskOptions,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('Could not load prerequisite options.');
                }

                final tasks = snapshot.data;
                if (tasks == null) {
                  return const LinearProgressIndicator();
                }

                final options = tasks
                    .where((task) => task.id != widget.task?.id)
                    .toList();
                if (options.isEmpty) {
                  return const Text(
                    'Add another task to use as a prerequisite.',
                  );
                }

                return Column(
                  children: [
                    for (final option in options)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(option.title),
                        value: _prerequisiteIds.contains(option.id),
                        onChanged: (selected) {
                          setState(() {
                            if (selected == true) {
                              _prerequisiteIds.add(option.id);
                            } else {
                              _prerequisiteIds.remove(option.id);
                            }
                          });
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

String _formatDueAt(BuildContext context, DateTime dueAt) {
  final localizations = MaterialLocalizations.of(context);
  final date = localizations.formatMediumDate(dueAt);
  final time = TimeOfDay.fromDateTime(dueAt).format(context);
  return '$date at $time';
}
