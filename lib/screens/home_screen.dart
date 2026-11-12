import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/providers/home_tab_provider.dart';
import 'package:ferit_raspored/providers/reminder_provider.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/screens/calendar_screen.dart';
import 'package:ferit_raspored/screens/lectures_screen.dart';
import 'package:ferit_raspored/screens/settings_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

/// The main app after onboarding: three tabs + the floating nav pill.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // Tells us when the app comes back to the screen (e.g. after hours in
  // the background). Every week in memory then re-checks the 3-hour rule
  // the next time it's shown: fresh ones come from the phone, older ones
  // are downloaded again.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(scheduleProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps class reminders in step with the schedule and settings. listen
    // (not watch): HomeScreen doesn't need to rebuild when they're set.
    ref.listen(reminderSyncProvider, (previous, next) {});
    final tab = ref.watch(homeTabProvider);
    // Browsing another study: no Postavke, and a back button instead.
    final browsing = ref.watch(browseStudyProvider) != null;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Stack(
        children: [
          // IndexedStack keeps every tab alive, so going back to Dan keeps
          // its selected day and scroll position.
          IndexedStack(
            index: tab.index,
            children: const [
              LecturesScreen(),
              CalendarScreen(),
              SettingsScreen(),
            ],
          ),
          if (browsing)
            Positioned(
              left: 20,
              bottom: 14,
              child: SafeArea(
                top: false,
                child: _BackButton(onTap: () => backToMySchedule(ref)),
              ),
            ),
          Positioned(
            // Browsing: moved right, next to the back button.
            left: browsing ? 112 : 20,
            right: browsing ? 70 : 20,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: _NavPill(
                tabs: browsing
                    ? const [HomeTab.day, HomeTab.calendar]
                    : HomeTab.values,
                selected: tab,
                onSelect: ref.read(homeTabProvider.notifier).select,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round blue "back to my schedule" button of the browse view.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const CircleBorder(),
      elevation: 6,
      shadowColor: const Color(0x401F4FD8),
      child: Tooltip(
        message: 'Natrag na moj raspored',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox.square(
            dimension: 64,
            child: Icon(Icons.arrow_back, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

/// Floating white pill: Dan / Kalendar / Postavke (fewer while browsing).
class _NavPill extends StatelessWidget {
  const _NavPill({
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  final List<HomeTab> tabs;
  final HomeTab selected;
  final void Function(HomeTab tab) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F1B33),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: _NavItem(
                tab: tab,
                isSelected: tab == selected,
                onTap: () => onSelect(tab),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
  });

  static const _activeColor = Color(0xFF1A45B8);

  final HomeTab tab;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? _activeColor : AppColors.textMuted;

    return Material(
      color: isSelected ? AppColors.primarySoft : Colors.transparent,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(tab.icon, size: 22, color: color),
            const SizedBox(height: 2),
            // Shrinks on a narrow pill instead of wrapping to two lines.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
