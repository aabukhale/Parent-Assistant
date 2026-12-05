import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../../device_rules/application/device_rules_sync.dart';
import '../../learn/application/learn_providers.dart';
import '../../play/application/play_providers.dart';

class PulseSnapshot {
  const PulseSnapshot({
    required this.rulesVersion,
    required this.matchesCursor,
    required this.coursesCursor,
    required this.matchesNeedingMe,
  });

  final int rulesVersion;
  final String matchesCursor;
  final String coursesCursor;
  final int matchesNeedingMe;

  factory PulseSnapshot.fromJson(Map<String, dynamic> j) => PulseSnapshot(
    rulesVersion: (j['rules_version'] as num?)?.toInt() ?? 0,
    matchesCursor: j['matches_cursor'] as String? ?? '',
    coursesCursor: j['courses_cursor'] as String? ?? '',
    matchesNeedingMe: (j['open_matches'] as num?)?.toInt() ?? 0,
  );
}

final childPulseStateProvider = StateProvider<PulseSnapshot?>((_) => null);

/// Foreground "what changed?" poll (every [interval] while the child app is
/// visible). There is no socket server: push (FCM/APNs) wakes the app in
/// the background, and this closes the gap when push is late, disabled or
/// not configured — a parent's lock reaches an open child app within one
/// interval. Each cursor only triggers the normal sync path:
///   rules_version   → DeviceRulesSync (coalesced, never applies older rules)
///   matches_cursor  → open match screens / lists re-fetch
///   courses_cursor  → Learn re-fetches (unlock or refund)
class ChildPulse {
  ChildPulse(
    this._client,
    this._onRules,
    this._onMatches,
    this._onCourses,
    this._publish, {
    this.interval = const Duration(seconds: 3),
  });

  final ApiClient _client;
  final void Function() _onRules;
  final void Function() _onMatches;
  final void Function() _onCourses;
  final void Function(PulseSnapshot) _publish;
  final Duration interval;

  Timer? _timer;
  bool _ticking = false;
  PulseSnapshot? _last;

  bool get running => _timer != null;

  void start() {
    if (_timer != null) return;
    tick();
    _timer = Timer.periodic(interval, (_) => tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> tick() async {
    if (_ticking) return;
    _ticking = true;
    try {
      final s = PulseSnapshot.fromJson(
        (await _client.get('/child/pulse')).dataMap,
      );
      final last = _last;
      _last = s;
      _publish(s);
      // First tick after (re)start always reconciles rules with the server.
      if (last == null || s.rulesVersion != last.rulesVersion) _onRules();
      if (last != null && s.matchesCursor != last.matchesCursor) _onMatches();
      if (last != null && s.coursesCursor != last.coursesCursor) _onCourses();
    } catch (_) {
      // Offline / server down: cached rules keep enforcing; try next tick.
    } finally {
      _ticking = false;
    }
  }
}

final childPulseProvider = Provider<ChildPulse>((ref) {
  final p = ChildPulse(
    ref.watch(apiClientProvider),
    () => ref.read(deviceRulesSyncProvider).sync(),
    () => ref.read(matchSignalProvider.notifier).state++,
    () => ref.read(courseSignalProvider.notifier).state++,
    (s) => ref.read(childPulseStateProvider.notifier).state = s,
  );
  ref.onDispose(p.stop);
  return p;
});
