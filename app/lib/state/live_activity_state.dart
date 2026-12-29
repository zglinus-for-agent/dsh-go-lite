// Feeds the live activity (lib/notify/live_activity.dart) from the app's task
// state. The pet overlay that used to supply the mood and picture is gone, so
// no activity is published; the providers remain for the notification settings
// page and the app's lifecycle invalidation.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../notify/live_activity.dart';
import '../notify/notify_channel.dart';
import 'locale_state.dart';
import 'notify_state.dart';

export '../notify/live_activity.dart';

/// What the live activity shows now; null: nothing.
final liveActivityProvider = Provider<LiveActivity?>((ref) => null);

/// What `dsh/notify` is told: off with notifications or the switch.
final livePushProvider = Provider<LivePush>((ref) {
  ref.watch(appLanguageProvider);
  final prefs = ref.watch(notifyPrefsProvider);
  return LivePush(
    enabled: prefs.enabled && prefs.live,
    locale: AppLocale.current.languageCode,
  );
});

/// What the phone offers; re-read with `ref.invalidate` when the app comes back.
final liveSystemStatusProvider = FutureProvider<LiveSystemStatus>(
  (ref) => ref.watch(notifyChannelProvider).liveStatus(fresh: true),
);
