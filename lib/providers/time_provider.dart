import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:ferit_raspored/utils/dates.dart';

/// The current time, as a function (it changes every moment). A provider
/// so tests can pretend it's a certain time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// "Today". A provider so tests can pretend it's a different day.
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));
