import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/reminders.dart';
import 'package:ferit_raspored/models/attendance.dart';
import 'package:ferit_raspored/models/lecture.dart';
import 'package:ferit_raspored/providers/attendance_provider.dart';
import 'package:ferit_raspored/providers/reminder_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/attendance_list_screen.dart';
import 'package:ferit_raspored/screens/attendance_subject_screen.dart';
import 'package:ferit_raspored/screens/groups_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/theme/lecture_type_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/attendance_widgets.dart';
import 'package:ferit_raspored/widgets/change_study_warning.dart';

const _actionColor = Color(0xFF1A45B8);

/// Postavke – change study or groups. No login, no logout.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyProvider);
    final groups = [...?ref.watch(myGroupsProvider)]
      // Design order: PR, AV, LV, KV, then by name inside each type.
      ..sort((a, b) {
        final byType = LectureType.fromGroupLabel(a).index
            .compareTo(LectureType.fromGroupLabel(b).index);
        return byType != 0 ? byType : a.compareTo(b);
      });

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const AppHeader(
            title: Text(
              'Postavke',
              style: TextStyle(
                fontSize: headerTitleSize, // same in every header
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                screenSidePadding,
                20,
                screenSidePadding,
                16,
              ),
              children: [
                _SettingsCard(
                  icon: Icons.school_outlined,
                  label: 'Moj studij',
                  trailing: _CardAction(
                    label: 'Promijeni',
                    // Warns first if attendance marks would be lost.
                    onTap: () => openStudyChange(context, ref),
                  ),
                  children: [
                    Text(
                      study?.name ?? '',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    // Older saves have no full name; fall back to the subtitle.
                    if (study?.fullName ?? study?.subtitle case final text?)
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _SettingsCard(
                  icon: Icons.people_outline,
                  label: 'Moje grupe',
                  trailing: _CardAction(
                    label: 'Uredi',
                    onTap: () => _open(context, const GroupsScreen()),
                  ),
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final group in groups) _GroupChip(group: group),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Samo ti termini prikazuju se u "Moji termini".',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const _AttendanceCard(),
                const SizedBox(height: 14),
                const _RemindersCard(),
              ],
            ),
          ),
          Padding(
            // Close to the nav pill: bottomNavSpace leaves 22 px above it,
            // 12 of them are taken back, so ~10 px stay.
            padding: EdgeInsets.fromLTRB(
              screenSidePadding,
              8,
              screenSidePadding,
              bottomNavSpace(context) - 12,
            ),
            child: const Text(
              'Neslužbena aplikacija · podaci s ferit.unios.hr',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens [screen] on top of Postavke (it gets a back arrow).
void _open(BuildContext context, Widget screen) {
  Navigator.of(context).push(MaterialPageRoute(builder: (context) => screen));
}

/// White rounded card: icon tile + label + [trailing] in the top row,
/// then [children].
class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.children,
  });

  final IconData icon;
  final String label;
  final Widget trailing; // "Promijeni ›", or a switch
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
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
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: _actionColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              trailing,
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

/// "Promijeni ›" – the blue text button in a card's top row.
class _CardAction extends StatelessWidget {
  const _CardAction({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: _actionColor,
        padding: const EdgeInsets.only(left: 12, right: 4),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text(label), const Icon(Icons.chevron_right, size: 20)],
      ),
    );
  }
}

/// "Prisutnost": this semester's subjects with the lowest attendance first
/// (at most 4); "Sve ›" opens the full list.
class _AttendanceCard extends ConsumerWidget {
  const _AttendanceCard();

  static const _maxRows = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = [
      for (final entry in ref.watch(semesterAttendanceProvider))
        if (entry.summary.percent != null) entry,
    ]..sort((a, b) => a.summary.percent!.compareTo(b.summary.percent!));

    return _SettingsCard(
      icon: Icons.checklist,
      label: 'Prisutnost',
      trailing: _CardAction(
        label: 'Sve',
        onTap: () => _open(context, const AttendanceListScreen()),
      ),
      children: [
        if (rows.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Označi prisutnost u detaljima termina i ovdje ćeš vidjeti '
              'koliko si sati bio na nastavi.',
              style: TextStyle(fontSize: 15, color: AppColors.textMuted),
            ),
          ),
        for (final entry in rows.take(_maxRows))
          _AttendanceRow(
            entry: entry,
            onTap: () => _open(
              context,
              AttendanceSubjectScreen(subject: entry.subject, type: entry.type),
            ),
          ),
      ],
    );
  }
}

/// Programsko inženjerstvo   PR 14/16
/// ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬  88 %
class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({required this.entry, required this.onTap});

  final SubjectAttendance entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final summary = entry.summary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TypeBadge(entry.type),
                const SizedBox(width: 10),
                Text(
                  '${summary.attendedHours}/${summary.countedHours}',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: AttendanceBar(summary: summary, type: entry.type),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    percentText(summary),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            if (summary.isBelowThreshold)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: LowAttendanceWarning(),
              ),
          ],
        ),
      ),
    );
  }
}

/// "Podsjetnici": on/off, and 5 / 15 / 30 min before each of my classes.
class _RemindersCard extends ConsumerWidget {
  const _RemindersCard();

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool on) async {
    final changed = await ref
        .read(reminderSettingsProvider.notifier)
        .setEnabled(on);
    if (!changed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Obavijesti nisu dopuštene. Uključi ih u postavkama telefona.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(reminderSettingsProvider);

    return _SettingsCard(
      icon: Icons.notifications_outlined,
      label: 'Podsjetnici',
      trailing: Switch(
        value: settings.enabled,
        activeTrackColor: AppColors.primary,
        onChanged: (on) => _toggle(context, ref, on),
      ),
      children: [
        Text(
          settings.enabled
              ? 'Obavijest ${minutesLabel(settings.minutesBefore)} prije '
                    'svakog tvog termina i svaku večer u $eveningHour h za '
                    'sutra.'
              : 'Uključi za obavijest prije svakog tvog termina i svaku '
                    'večer u $eveningHour h za sutra.',
          style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
        ),
        // AnimatedSize: the minute choices slide open when turned on.
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: settings.enabled
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final minutes in reminderMinuteOptions)
                        ChoiceChip(
                          label: Text(minutesLabel(minutes)),
                          selected: settings.minutesBefore == minutes,
                          showCheckmark: false,
                          selectedColor: AppColors.primarySoft,
                          labelStyle: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: settings.minutesBefore == minutes
                                ? _actionColor
                                : AppColors.text,
                          ),
                          onSelected: (_) => ref
                              .read(reminderSettingsProvider.notifier)
                              .setMinutesBefore(minutes),
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Group label in its class-type colors, e.g. PI-LV1 in orange.
class _GroupChip extends StatelessWidget {
  const _GroupChip({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) {
    final type = LectureType.fromGroupLabel(group);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: type.background,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        group,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: type.labelColor,
        ),
      ),
    );
  }
}
