import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';

const _dayNames = ['Pon', 'Uto', 'Sri', 'Čet', 'Pet', 'Sub', 'Ned'];

String _formatTime(DateTime time) {
  final hours = time.hour.toString().padLeft(2, '0');
  final minutes = time.minute.toString().padLeft(2, '0');
  return '$hours:$minutes';
}

class LecturesScreen extends ConsumerWidget {
  const LecturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myLectures = ref.watch(myLecturesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Moji termini')),
      body: myLectures.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _ErrorMessage(
          onRetry: () => ref.invalidate(scheduleProvider),
        ),
        data: (lectures) => lectures.isEmpty
            ? const Center(child: Text('Ovaj tjedan nema nastave.'))
            : _LectureList(lectures: lectures),
      ),
    );
  }
}

class _LectureList extends StatelessWidget {
  const _LectureList({required this.lectures});

  final List<Lecture> lectures;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: lectures.length,
      itemBuilder: (context, index) {
        final lecture = lectures[index];
        final day = _dayNames[lecture.start.weekday - 1];
        final time =
            '${_formatTime(lecture.start)} – ${_formatTime(lecture.end)}';

        return ListTile(
          leading: CircleAvatar(child: Text(lecture.type.code)),
          title: Text(lecture.subject),
          subtitle: Text(
            '$day $time\n'
            '${lecture.group ?? '[nepoznata grupa]'} · ${lecture.room}',
          ),
          isThreeLine: true,
        );
      },
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Raspored se ne može učitati. Provjeri internetsku vezu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Pokušaj ponovno'),
            ),
          ],
        ),
      ),
    );
  }
}
