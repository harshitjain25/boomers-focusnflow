import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/focus_timer.dart';
import '../services/focus_timer_service.dart';

class FocusTimerScreen extends StatefulWidget {
  const FocusTimerScreen({
    super.key,
    required this.firestore,
    required this.groupId,
    required this.groupName,
    required this.isOwner,
  });

  final FirebaseFirestore firestore;
  final String groupId;
  final String groupName;
  final bool isOwner;

  @override
  State<FocusTimerScreen> createState() => _FocusTimerScreenState();
}

class _FocusTimerScreenState extends State<FocusTimerScreen> {
  late final FocusTimerService _service;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _stream;
  late final Timer _ticker;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _service = FocusTimerService(widget.firestore, widget.groupId);
    _stream = _service.watch();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  Future<void> _change(
    FocusTimerAction action,
    FocusTimer timer, {
    int? durationMinutes,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.change(
        action,
        timer.version,
        durationMinutes: durationMinutes,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Timer update failed. Reconnect and try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chooseDuration(FocusTimer timer) async {
    final form = GlobalKey<FormState>();
    var input = (timer.durationSeconds ~/ 60).toString();
    final minutes = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Focus duration'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: input,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Minutes (1–180)'),
            onChanged: (value) => input = value,
            validator: (value) {
              final number = int.tryParse(value?.trim() ?? '');
              return number == null || number < 1 || number > 180
                  ? 'Enter a number from 1 to 180.'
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
                Navigator.pop(context, int.parse(input.trim()));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (minutes != null && mounted) {
      await _change(FocusTimerAction.reset, timer, durationMinutes: minutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shared Focus Timer')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Timer access is unavailable.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final doc = snapshot.data!;
          if (doc.metadata.isFromCache || doc.metadata.hasPendingWrites) {
            return const Center(
              child: Text('Reconnect to synchronize the timer.'),
            );
          }
          final timer = _service.read(doc);
          final left = timer.remainingAt(DateTime.now());
          final minutes = (left ~/ 60).toString().padLeft(2, '0');
          final seconds = (left % 60).toString().padLeft(2, '0');
          final finished =
              timer.status == FocusTimerStatus.running && left == 0;
          final status = finished
              ? 'Focus session complete'
              : switch (timer.status) {
                  FocusTimerStatus.idle => 'Ready to start',
                  FocusTimerStatus.running => 'Focus time',
                  FocusTimerStatus.paused => 'Paused',
                };
          final canStart = timer.status == FocusTimerStatus.idle || finished;
          final canPause =
              timer.status == FocusTimerStatus.running && !finished;
          final canResume = timer.status == FocusTimerStatus.paused;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.groupName,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 210,
                    height: 210,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: left / timer.durationSeconds,
                          strokeWidth: 10,
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                        ),
                        Center(
                          child: Text(
                            '$minutes:$seconds',
                            style: Theme.of(context).textTheme.displayMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(status, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text('Synchronized with Firestore'),
                  const SizedBox(height: 24),
                  if (widget.isOwner) ...[
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (canStart)
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _change(FocusTimerAction.start, timer),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Start'),
                          ),
                        if (canPause)
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _change(FocusTimerAction.pause, timer),
                            icon: const Icon(Icons.pause),
                            label: const Text('Pause'),
                          ),
                        if (canResume)
                          FilledButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _change(FocusTimerAction.resume, timer),
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Resume'),
                          ),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _change(FocusTimerAction.reset, timer),
                          child: const Text('Reset'),
                        ),
                        if (canStart)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _chooseDuration(timer),
                            child: const Text('Change duration'),
                          ),
                      ],
                    ),
                  ] else
                    const Text('The group owner controls the shared timer.'),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
