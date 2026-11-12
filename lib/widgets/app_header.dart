import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/theme/app_colors.dart';
import 'package:ferit_raspored/widgets/app_logo.dart';
import 'package:ferit_raspored/widgets/browse_dialog.dart';

// Side padding of headers and screen bodies (design: 20 px).
const screenSidePadding = 20.0;

/// Font size of every header title (onboarding, Postavke, attendance).
const headerTitleSize = 20.0;

// Height of the header's first row = the program chip's height. Postavke
// (logo + title) gets the same row, so every tab's header is equally tall.
const _titleRowHeight = 48.0;

// Space a body needs at the bottom so its end isn't hidden under the
// floating nav pill (64 px pill + 14 px gap + some air).
const bottomNavClearance = 100.0;

/// [bottomNavClearance] plus the phone's bottom safe area (home indicator):
/// the pill sits above that area, so the content must clear it too.
double bottomNavSpace(BuildContext context) =>
    bottomNavClearance + MediaQuery.paddingOf(context).bottom;

/// Navy header: logo + [title] in the first row, then optional [below].
///
/// On a screen opened on top of another (e.g. Korak 1 from Postavke) the
/// logo becomes a back button, since these screens have no AppBar.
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
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _titleRowHeight),
                child: Row(
                  children: [
                    if (ModalRoute.of(context)?.canPop ?? false)
                      const _BackButton()
                    else
                      const _HeaderLogo(),
                    const SizedBox(width: 12),
                    Expanded(child: title),
                  ],
                ),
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

/// Same size and place as the logo: a 46 px back button.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.navyLight,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).pop(),
        child: const SizedBox(
          width: 46,
          height: 46,
          child: Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
    );
  }
}

/// Header title: "Odaberi studij" (+ optional subtitle) on the left and, in
/// onboarding, "Korak 1/3" on the right.
class StepTitle extends StatelessWidget {
  const StepTitle({super.key, required this.title, this.subtitle, this.step});

  final String title;
  final String? subtitle;
  final String? step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                // One line, the same size in every header; too long → "…".
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: headerTitleSize,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              if (subtitle case final subtitle?)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppColors.onNavyMuted,
                  ),
                ),
            ],
          ),
        ),
        if (step case final step?)
          Text(
            step,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.onNavyMuted,
            ),
          ),
      ],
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

/// Two-line label with my study (or the browsed one), and next to it the
/// search button for browsing another study. The label isn't tappable:
/// my study changes only in Postavke.
class ProgramChip extends ConsumerWidget {
  const ProgramChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final browsing = ref.watch(browseStudyProvider);
    final study = browsing ?? ref.watch(studyProvider);

    return Row(
      children: [
        Expanded(
          // A label, not a button: screen readers say whose study it is.
          child: Semantics(
            container: true,
            label: browsing == null ? 'Moj studij' : 'Pregledavaš',
            // Always exactly as tall as the header row. The phone's text
            // size may enlarge the text only a little, so two lines fit.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: Container(
                height: _titleRowHeight,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.navyLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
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
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: AppColors.navyLight,
          borderRadius: BorderRadius.circular(14),
          child: Tooltip(
            message: 'Pregledaj raspored drugog studija',
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => showBrowseDialog(context),
              child: const SizedBox.square(
                dimension: _titleRowHeight,
                child: Icon(Icons.search, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
