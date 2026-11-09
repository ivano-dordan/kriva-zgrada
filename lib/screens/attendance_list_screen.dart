import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/attendance_subject_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/attendance_widgets.dart';

/// Prisutnost – every subject of this semester, a row per class type.
class AttendanceListScreen extends ConsumerWidget {
  const AttendanceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studyName = ref.watch(studyProvider)?.name;
    // Subject name -> its types (PR, AV, LV, KV order), subjects A–Z.
    final bySubject = <String, List<SubjectAttendance>>{};
    for (final entry in ref.watch(semesterAttendanceProvider)) {
      bySubject.putIfAbsent(entry.subject, () => []).add(entry);
    }
    final subjects = bySubject.keys.toList()..sort();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          AppHeader(
            title: StepTitle(
              title: 'Prisutnost',
              subtitle: '${studyName ?? ''} · nastavni sati',
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                screenSidePadding,
                20,
                screenSidePadding,
                24,
              ),
              children: [
                if (subjects.isEmpty)
                  const Text(
                    'Još nema označenih termina u ovom semestru.',
                    style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                  ),
                for (final subject in subjects)
                  _SubjectCard(
                    subject: subject,
                    types: bySubject[subject]!
                      ..sort((a, b) => a.type.index.compareTo(b.type.index)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.types});

  final String subject;
  final List<SubjectAttendance> types;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F1B33),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subject,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          for (final entry in types) _TypeRow(entry),
        ],
      ),
    );
  }
}

/// PR  ⚠ Ispod 70 %          8/14  57 %  ›
/// ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬
class _TypeRow extends StatelessWidget {
  const _TypeRow(this.entry);

  final SubjectAttendance entry;

  @override
  Widget build(BuildContext context) {
    final summary = entry.summary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              AttendanceSubjectScreen(subject: entry.subject, type: entry.type),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                // Badge and warning take the free space; with a large font
                // the warning shrinks instead of overflowing the row.
                Expanded(
                  child: Row(
                    children: [
                      TypeBadge(entry.type),
                      if (summary.isBelowThreshold) ...[
                        const SizedBox(width: 8),
                        const Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: LowAttendanceWarning(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '${summary.attendedHours}/${summary.countedHours}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Text(
                    percentText(summary),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
            const SizedBox(height: 8),
            AttendanceBar(summary: summary, type: entry.type),
          ],
        ),
      ),
    );
  }
}
