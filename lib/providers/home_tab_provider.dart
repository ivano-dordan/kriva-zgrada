import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
