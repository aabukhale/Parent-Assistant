import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/providers.dart';
import '../../../core/util/client_id.dart';
import '../../auth/application/auth_controller.dart';
import 'play_models.dart';

/// Family matches for either side. The acting player is always the token's
/// owner: [base] is `/child` for a child session and `/families/{id}` for a
/// parent; the server re-checks membership, turn and version on every call.
class MatchApi {
  MatchApi(this._client, this.base);

  final ApiClient _client;
  final String base;

  Future<List<PlayPlayer>> players() async => [
    for (final p in (await _client.get(
      '$base/game-players',
    )).dataList.whereType<Map>())
      PlayPlayer.fromJson(p.cast<String, dynamic>()),
  ];

  Future<MatchList> matches() async =>
      MatchList.fromJson((await _client.get('$base/game-matches')).dataMap);

  Future<GameMatch> invite(String game, PlayPlayer opponent) async =>
      GameMatch.fromJson(
        (await _client.post(
          '$base/game-matches',
          body: {
            'game': game,
            'opponent_type': opponent.type,
            'opponent_id': opponent.id,
          },
        )).dataMap,
      );

  Future<GameMatch> match(String id) async =>
      GameMatch.fromJson((await _client.get('$base/game-matches/$id')).dataMap);

  Future<GameMatch> act(String id, String action) async => GameMatch.fromJson(
    (await _client.post('$base/game-matches/$id/$action')).dataMap,
  );

  /// [clientMoveId] makes retries safe; [expectedVersion] makes a move from
  /// a stale board fail (409) instead of landing on a board that changed.
  Future<GameMatch> move(
    String id, {
    required int expectedVersion,
    required Map<String, int> move,
    String? clientMoveId,
  }) async => GameMatch.fromJson(
    (await _client.post(
      '$base/game-matches/$id/moves',
      body: {
        'client_move_id': clientMoveId ?? newClientId(),
        'expected_version': expectedVersion,
        'move': move,
      },
    )).dataMap,
  );
}

/// Child-only: the solo catalog and its sessions.
class KidGamesApi {
  KidGamesApi(this._client);
  final ApiClient _client;

  Future<List<PlayGame>> catalog() async => [
    for (final g in (await _client.get(
      '/child/games',
    )).dataList.whereType<Map>())
      PlayGame.fromJson(g.cast<String, dynamic>()),
  ];

  Future<String> startSession(String gameId, String clientSessionId) async =>
      (await _client.post(
            '/child/game-sessions',
            body: {'game_id': gameId, 'client_session_id': clientSessionId},
          )).dataMap['id']
          as String;

  Future<void> submit(
    String sessionId, {
    required int score,
    Map<String, Object?> progress = const {},
    bool abandoned = false,
  }) async {
    await _client.post(
      '/child/game-sessions/$sessionId/submit',
      body: {
        'score': score,
        'progress': progress,
        'status': abandoned ? 'abandoned' : 'completed',
      },
    );
  }
}

final kidGamesApiProvider = Provider<KidGamesApi>(
  (ref) => KidGamesApi(ref.watch(apiClientProvider)),
);

/// Which side this device plays as: the child session, or the parent's
/// active family.
final matchApiProvider = Provider<MatchApi>((ref) {
  final isChild = ref.watch(authControllerProvider.select((a) => a.isChild));
  final familyId = ref.watch(activeFamilyIdProvider);
  return MatchApi(
    ref.watch(apiClientProvider),
    isChild ? '/child' : '/families/${familyId ?? 'none'}',
  );
});
