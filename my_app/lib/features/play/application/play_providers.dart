import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exception.dart';
import '../data/play_models.dart';
import '../data/play_repository.dart';

/// Bumped whenever a `game_match` push or a pulse change arrives, so open
/// lists and match screens re-fetch at once instead of waiting for a poll.
final matchSignalProvider = StateProvider<int>((_) => 0);

final kidGameCatalogProvider = FutureProvider.autoDispose<List<PlayGame>>(
  (ref) => ref.watch(kidGamesApiProvider).catalog(),
);

final matchListProvider = FutureProvider.autoDispose<MatchList>((ref) {
  ref.watch(matchSignalProvider);
  return ref.watch(matchApiProvider).matches();
});

final matchPlayersProvider = FutureProvider.autoDispose<List<PlayPlayer>>(
  (ref) => ref.watch(matchApiProvider).players(),
);

class MatchView {
  const MatchView({this.match, this.error, this.sending = false, this.notice});

  final GameMatch? match;
  final Object? error;
  final bool sending;

  /// One-line explanation after a refused move ("not your turn", "the board
  /// changed") — the board itself is always the server's latest.
  final String? notice;

  MatchView copyWith({
    GameMatch? match,
    Object? error,
    bool? sending,
    String? notice,
    bool clearNotice = false,
  }) => MatchView(
    match: match ?? this.match,
    error: error,
    sending: sending ?? this.sending,
    notice: clearNotice ? null : (notice ?? this.notice),
  );
}

/// One open match: polls while visible (≈1 s; a push or pulse makes it
/// immediate), sends moves with the version it is showing, and never lets
/// an older response replace a newer board.
class MatchController extends StateNotifier<MatchView> {
  MatchController(
    this._api,
    this.id, {
    Duration poll = const Duration(milliseconds: 1200),
  }) : super(const MatchView()) {
    refresh();
    _timer = Timer.periodic(poll, (_) {
      if (state.match?.isOpen ?? true) refresh();
    });
  }

  final MatchApi _api;
  final String id;
  Timer? _timer;
  bool _fetching = false;

  void _accept(GameMatch m) {
    final current = state.match;
    if (current != null && m.version < current.version) return; // stale reply
    state = state.copyWith(match: m);
  }

  Future<void> refresh() async {
    if (_fetching || !mounted) return;
    _fetching = true;
    try {
      final m = await _api.match(id);
      if (mounted) _accept(m);
    } catch (e) {
      if (mounted && state.match == null) state = state.copyWith(error: e);
    } finally {
      _fetching = false;
    }
  }

  Future<void> play(Map<String, int> move) async {
    final m = state.match;
    if (m == null || state.sending || !m.myTurn) return;
    state = state.copyWith(sending: true, clearNotice: true);
    try {
      final next = await _api.move(id, expectedVersion: m.version, move: move);
      if (mounted) _accept(next);
    } on ApiException catch (e) {
      if (!mounted) return;
      state = state.copyWith(notice: e.rawMessage ?? e.kind.name);
      // 409 (turn/version) or 422 (invalid): show the server's board.
      await refresh();
    } finally {
      if (mounted) state = state.copyWith(sending: false);
    }
  }

  Future<GameMatch?> act(String action) async {
    if (state.sending) return null;
    state = state.copyWith(sending: true, clearNotice: true);
    try {
      final next = await _api.act(id, action);
      if (mounted) _accept(next);
      return next;
    } on ApiException catch (e) {
      if (mounted) state = state.copyWith(notice: e.rawMessage ?? e.kind.name);
      await refresh();
      return null;
    } finally {
      if (mounted) state = state.copyWith(sending: false);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final matchControllerProvider = StateNotifierProvider.autoDispose
    .family<MatchController, MatchView, String>((ref, id) {
      final c = MatchController(ref.watch(matchApiProvider), id);
      ref.listen(matchSignalProvider, (_, _) => c.refresh());
      return c;
    });
