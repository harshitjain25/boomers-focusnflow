import 'package:flutter/material.dart';

import '../models/study_session.dart';

class SessionDraft {
  final String title;
  final DateTime startAt;
  final DateTime endAt;

  const SessionDraft({
    required this.title,
    required this.startAt,
    required this.endAt,
  });
}

class SessionEditorScreen extends StatefulWidget {
  final StudySession? existingSession;

  const SessionEditorScreen({super.key, this.existingSession});

  @override
  State<SessionEditorScreen> createState() => _SessionEditorScreenState();
}

class _SessionEditorScreenState extends State<SessionEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;

  late DateTime _date;
  late TimeOfDay _startTime;
  late int _durationMinutes;

  bool get _isRevision => widget.existingSession != null;

  DateTime get _startAt => DateTime(
    _date.year,
    _date.month,
    _date.day,
    _startTime.hour,
    _startTime.minute,
  );

  DateTime get _endAt => _startAt.add(Duration(minutes: _durationMinutes));

  @override
  void initState() {
    super.initState();

    final existing = widget.existingSession;

    final initialStart =
        existing?.startAt.toLocal() ??
        DateTime.now().add(const Duration(hours: 1));

    _titleController = TextEditingController(text: existing?.title ?? '');

    _date = DateUtils.dateOnly(initialStart);
    _startTime = TimeOfDay.fromDateTime(initialStart);

    _durationMinutes = existing?.duration.inMinutes ?? 60;
  }

  Future<void> _selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final lastDate = today.add(const Duration(days: 30));

    final initialDate = _date.isBefore(today)
        ? today
        : _date.isAfter(lastDate)
        ? lastDate
        : _date;

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: today,
      lastDate: lastDate,
    );

    if (!mounted || selected == null) return;

    setState(() => _date = selected);
  }

  Future<void> _selectStartTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );

    if (!mounted || selected == null) return;

    setState(() => _startTime = selected);
  }

  String _formatDateTime(DateTime value) {
    final localizations = MaterialLocalizations.of(context);

    final date = localizations.formatMediumDate(value);
    final time = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(value));

    return '$date, $time';
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final start = _startAt;
    final end = _endAt;
    final now = DateTime.now();

    if (!start.isAfter(now)) {
      _showError('Choose a start time in the future.');
      return;
    }

    if (!StudySession.isValidTimeRange(start, end)) {
      _showError('Duration must be between 15 minutes and 3 hours.');
      return;
    }

    if (end.isAfter(now.add(const Duration(days: 30)))) {
      _showError('The session must finish within the next 30 days.');
      return;
    }

    Navigator.of(context).pop(
      SessionDraft(
        title: _titleController.text.trim(),
        startAt: start.toUtc(),
        endAt: end.toUtc(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final durationOptions = <int>{
      ...List.generate(12, (index) => (index + 1) * 15),
      _durationMinutes,
    }.toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isRevision ? 'Revise Session' : 'Propose Session'),
      ),

      body: SafeArea(
        child: Form(
          key: _formKey,

          child: ListView(
            padding: const EdgeInsets.all(20),

            children: [
              Text(
                _isRevision ? 'Update study session' : 'Plan a study session',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Text(
                _isRevision
                    ? 'Revising the session releases existing '
                          'reservations. Members must accept again.'
                    : 'Propose a time for your group. '
                          'Members can accept when available.',
              ),

              const SizedBox(height: 24),

              TextFormField(
                controller: _titleController,

                maxLength: StudySession.maximumTitleLength,

                decoration: const InputDecoration(
                  labelText: 'Session title',
                  hintText: 'Final Exam Preparation',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.edit_outlined),
                ),

                validator: (value) {
                  if (!StudySession.isValidTitle(value ?? '')) {
                    return 'Enter a valid session title.';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today),

                  title: const Text('Session date'),

                  subtitle: Text(
                    MaterialLocalizations.of(context).formatFullDate(_date),
                  ),

                  trailing: const Icon(Icons.chevron_right),

                  onTap: _selectDate,
                ),
              ),

              Card(
                child: ListTile(
                  leading: const Icon(Icons.schedule),

                  title: const Text('Start time'),

                  subtitle: Text(_startTime.format(context)),

                  trailing: const Icon(Icons.chevron_right),

                  onTap: _selectStartTime,
                ),
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<int>(
                initialValue: _durationMinutes,

                isExpanded: true,

                decoration: const InputDecoration(
                  labelText: 'Session duration',
                  prefixIcon: Icon(Icons.timer_outlined),
                  border: OutlineInputBorder(),
                ),

                items: durationOptions.map((minutes) {
                  return DropdownMenuItem(
                    value: minutes,
                    child: Text('$minutes minutes'),
                  );
                }).toList(),

                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _durationMinutes = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 20),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Session summary',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),

                      const SizedBox(height: 12),

                      Text('Starts: ${_formatDateTime(_startAt)}'),

                      const SizedBox(height: 8),

                      Text('Ends: ${_formatDateTime(_endAt)}'),

                      const SizedBox(height: 8),

                      Text('Duration: $_durationMinutes minutes'),

                      const SizedBox(height: 8),

                      const Text('Times are shown in your device timezone.'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              FilledButton.icon(
                onPressed: _save,

                icon: Icon(_isRevision ? Icons.save : Icons.event_available),

                label: Text(
                  _isRevision ? 'Submit Revision' : 'Propose Session',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }
}
