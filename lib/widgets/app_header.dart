import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/screens/study_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_logo.dart';

// Side padding of headers and screen bodies (design: 20 px).
const screenSidePadding = 20.0;

// Space a body needs at the bottom so its end isn't hidden under the
// floating nav pill (64 px pill + 14 px gap + some air).
const bottomNavClearance = 100.0;

/// [bottomNavClearance] plus the phone's bottom safe area (home indicator):
/// the pill sits above that area, so the content must clear it too.
double bottomNavSpace(BuildContext context) =>
    bottomNavClearance + MediaQuery.paddingOf(context).bottom;

/// Navy header: logo + [title] in the first row, then optional [below].
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, required this.title, this.below = const []});

  final Widget title;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.navy,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            screenSidePadding,
            12,
            screenSidePadding,
            16,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const _HeaderLogo(),
                  const SizedBox(width: 12),
                  Expanded(child: title),
                ],
              ),
              for (final widget in below) ...[
                const SizedBox(height: 12),
                widget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 46 px logo with a thin light border, as in the design.
class _HeaderLogo extends StatelessWidget {
  const _HeaderLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: const AppLogo(size: 46),
    );
  }
}

/// Two-line chip with the chosen study. Tap -> change study.
class ProgramChip extends ConsumerWidget {
  const ProgramChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyProvider);

    return Material(
      color: AppColors.navyLight,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (context) => const StudyScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      study?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (study?.subtitle case final subtitle?)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onNavyMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.expand_more, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
