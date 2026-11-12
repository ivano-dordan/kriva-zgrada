import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/data/reminder_service.dart';
import 'package:ferit_raspored/data/reminders.dart';
import 'package:ferit_raspored/providers/schedule_provider.dart';
import 'package:ferit_raspored/providers/settings_provider.dart';
import 'package:ferit_raspored/utils/dates.dart';

/// The choices in Postavke.
const reminderMinuteOptions = [15, 30, 60];

/// Reminder settings from Postavke: off, or on with N minutes before.
class ReminderSettings {
  const ReminderSettings({required this.enabled, required this.minutesBefore});

  final bool enabled;
  final int minutesBefore;
}

class ReminderSettingsNotifier extends Notifier<ReminderSettings> {
  static const _enabledKey = 'remindersEnabled';
  static const _minutesKey = 'reminderMinutes';

  @override
  ReminderSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return ReminderSettings(
      enabled: prefs.getBool(_enabledKey) ?? false, // off until turned on
      // 15 unless a still-offered choice is saved (an older version
      // offered 5 min).
      minutesBefore: switch (prefs.getInt(_minutesKey)) {
        final minutes? when reminderMinuteOptions.contains(minutes) => minutes,
        _ => 15,
      },
    );
  }

  /// Turning on asks for permission first; returns false if refused.
  Future<bool> setEnabled(bool enabled) async {
    if (enabled &&
        !await ref.read(reminderServiceProvider).requestPermission()) {
      return false;
    }
    await ref.read(sharedPreferencesProvider).setBool(_enabledKey, enabled);
    state = ReminderSettings(
      enabled: enabled,
      minutesBefore: state.minutesBefore,
    );
    return true;
  }

  Future<void> setMinutesBefore(int minutes) async {
    await ref.read(sharedPreferencesProvider).setInt(_minutesKey, minutes);
    state = ReminderSettings(enabled: state.enabled, minutesBefore: minutes);
  }
}

final reminderSettingsProvider =
    NotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
      ReminderSettingsNotifier.new,
    );

/// Shows the notifications. Overridden in main() (and with a fake in tests).
final reminderServiceProvider = Provider<ReminderService>(
  (ref) => throw UnimplementedError('Overridden in main()'),
);

/// Keeps the phone's scheduled reminders in step with the app: whenever
/// the settings, my groups or this/next week's classes change, all
/// reminders are replaced. HomeScreen listens to it so it stays active.
///
/// This and next week only: reminders are set again every time the app
/// opens, so that's always enough ahead (and under iOS's limit of 64).
final reminderSyncProvider = FutureProvider<void>((ref) async {
  final settings = ref.watch(reminderSettingsProvider);
  final service = ref.watch(reminderServiceProvider);
  if (!settings.enabled) {
    await service.replaceAll([]); // turned off: remove any left
    return;
  }
  final myGroups = ref.watch(myGroupsProvider) ?? {};
  final thisMonday = mondayOf(ref.watch(todayProvider));
  final weeks = await Future.wait([
    ref.watch(scheduleProvider(thisMonday).future),
    ref.watch(scheduleProvider(addDays(thisMonday, 7)).future),
  ]);
  await service.replaceAll(
    planReminders(
      lectures: [for (final week in weeks) ...week.lectures],
      myGroups: myGroups,
      minutesBefore: settings.minutesBefore,
      now: ref.read(clockProvider)(),
      // The evening reminders: the days whose schedule we just read.
      days: [for (var i = 0; i < 14; i++) addDays(thisMonday, i)],
    ),
  );
}, retry: (retryCount, error) => null);
