import 'package:flutter/material.dart';

import 'package:ferit_raspored/screens/study_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

/// Početni zaslon – shown until the student has chosen a study.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          Expanded(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _Logo(),
                    const SizedBox(height: 24),
                    Text(
                      'Neslužbeni FERIT raspored',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.navy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Odaberi studij i grupe jednom i odmah vidi samo '
                      'svoje termine.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.navy,
                // Elliptical corners give the curved top edge.
                borderRadius: BorderRadius.vertical(
                  top: Radius.elliptical(300, 60),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 48, 32, 24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.school,
                        size: 72,
                        color: AppColors.onNavyMuted,
                      ),
                      const Spacer(),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.navy,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            textStyle: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => const StudyScreen(),
                            ),
                          ),
                          child: const Text('Započni'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Neslužbena aplikacija, nije povezana s FERIT-om.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onNavyMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Placeholder logo (96 px) until we have a real app icon.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: AppColors.logoNavy,
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.calendar_month, size: 52, color: Colors.white),
          Positioned(
            right: 16,
            top: 16,
            child: CircleAvatar(
              radius: 6,
              backgroundColor: AppColors.accentYellow,
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: CircleAvatar(
              radius: 6,
              backgroundColor: AppColors.accentBlue,
            ),
          ),
        ],
      ),
    );
  }
}
