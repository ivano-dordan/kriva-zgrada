import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/screens/calendar_screen.dart';
import 'package:ferit_raspored/screens/lectures_screen.dart';
import 'package:ferit_raspored/screens/settings_screen.dart';
import 'package:ferit_raspored/theme/app_colors.dart';

enum HomeTab {
  day('Dan', Icons.schedule),
  calendar('Kalendar', Icons.calendar_today_outlined),
  settings('Postavke', Icons.tune);

  const HomeTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Which tab is open. A provider, so other screens can switch tabs
/// (Kalendar's "Prikaži tjedan" jumps to Dan).
class HomeTabNotifier extends Notifier<HomeTab> {
  @override
  HomeTab build() => HomeTab.day;

  void select(HomeTab tab) => state = tab;
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, HomeTab>(
  HomeTabNotifier.new,
);

/// The main app after onboarding: three tabs + the floating nav pill.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(homeTabProvider);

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
          Positioned(
            left: 20,
            right: 20,
            bottom: 14,
            child: SafeArea(
              top: false,
              child: _NavPill(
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

/// Floating white pill: Dan / Kalendar / Postavke.
class _NavPill extends StatelessWidget {
  const _NavPill({required this.selected, required this.onSelect});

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
          for (final tab in HomeTab.values)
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
            Text(
              tab.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
