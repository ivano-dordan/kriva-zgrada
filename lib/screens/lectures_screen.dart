import 'package:flutter/material.dart';

import 'package:ferit_raspored/models/lecture.dart';

const _dayNames = ['Pon', 'Uto', 'Sri', 'Čet', 'Pet', 'Sub', 'Ned'];

String _formatTime(DateTime time) {
  final hours = time.hour.toString().padLeft(2, '0');
  final minutes = time.minute.toString().padLeft(2, '0');
  return '$hours:$minutes';
}

class LecturesScreen extends StatelessWidget {
  const LecturesScreen({super.key, required this.lectures});

  final List<Lecture> lectures;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Moji termini')),
      body: ListView.builder(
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
      ),
    );
  }
}
