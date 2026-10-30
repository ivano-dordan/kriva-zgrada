import 'package:flutter/material.dart';

import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';

/// Kalendar – placeholder until the month grid (phase 6, step 5).
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          AppHeader(title: ProgramChip()),
          Expanded(
            child: Center(
              child: Text(
                'Kalendar dolazi u sljedećem koraku.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
