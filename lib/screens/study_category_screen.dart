import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/models/study_program.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/screens/study_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_header.dart';
import 'package:ferit_raspored/widgets/error_message.dart';

/// Order of the cards, as in the design.
const _categoryOrder = [
  StudyCategory.undergraduate,
  StudyCategory.professional,
  StudyCategory.graduate,
  StudyCategory.bridging,
];

/// Korak 1/3 – vrsta studija (prijediplomski, stručni, diplomski…).
class StudyCategoryScreen extends ConsumerWidget {
  const StudyCategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programs = ref.watch(studyProgramsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          const AppHeader(
            title: StepTitle(title: 'Odaberi studij', step: 'Korak 1/3'),
          ),
          Expanded(
            child: programs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => ErrorMessage(
                onRetry: () => ref.invalidate(studyProgramsProvider),
              ),
              data: (programs) => ListView(
                padding: const EdgeInsets.fromLTRB(
                  screenSidePadding,
                  24,
                  screenSidePadding,
                  24,
                ),
                children: [
                  const Text(
                    'Vrsta studija',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Odaberi vrstu studija, a u idućem koraku smjer i godinu.',
                    style: TextStyle(fontSize: 15, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 16),
                  for (final category in _categoryOrder)
                    // Only categories FERIT actually lists right now.
                    if (programs.any((p) => p.category == category))
                      _CategoryCard(
                        label: category.label,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) =>
                                StudyScreen(category: category),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Big white card with a ›.
class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F0F1B33),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 22),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
