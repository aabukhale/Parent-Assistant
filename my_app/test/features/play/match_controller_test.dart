import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/api_exception.dart';
import 'package:my_app/features/play/application/play_providers.dart';
import 'package:my_app/features/play/data/play_repository.dart';

import '../../support/fake_api_client.dart';

Map<String, Object?> _match({
  int version = 2,
  int turn = 0,
  String status = 'active',
  List<Object?>? cells,
}) => {
  'id': 'm1',
  'game': {
    'slug': 'three-in-a-row',
    'title': 'Three in a Row',
    'engine': 'three_in_row',
  },
  'status': status,
  'version': version,
  'turn_seat': turn,
  'my_seat': 0,
  'my_turn': status == 'active' && turn == 0,
  'needs_my_answer': false,
  'players': [
    {
      'seat': 0,
      'type': 'child',
      'name': 'Sara',
      'accepted': true,
      'score': 0,
      'is_me': true,
    },
    {
      'seat': 1,
      'type': 'child',
      'name': 'Omar',
      'accepted': true,
      'score': 0,
      'is_me': false,
    },
  ],
  'state': {'cells': cells ?? List<Object?>.filled(9, null)},
};

void main() {
  test('sends the version on screen and a unique client move id', () async {
    final client = FakeApiClient(
      (m, p, b) => m == 'POST' ? _match(version: 3, turn: 1) : _match(),
    );
    final c = MatchController(
      MatchApi(client, '/child'),
      'm1',
      poll: const Duration(hours: 1),
    );
    await Future<void>.delayed(Duration.zero);
    expect(c.state.match!.version, 2);

    await c.play({'cell': 4});
    final (method, path, body) = client.calls.last;
    expect((method, path), ('POST', '/child/game-matches/m1/moves'));
    expect((body! as Map)['expected_version'], 2);
    expect((body as Map)['client_move_id'], isA<String>());
    expect(c.state.match!.version, 3);
    expect(c.state.match!.myTurn, isFalse);

    // Not my turn → the controller doesn't even send.
    final before = client.calls.length;
    await c.play({'cell': 5});
    expect(client.calls.length, before);
    c.dispose();
  });

  test(
    'a refused move (stale board) shows the reason and the server board',
    () async {
      var serverVersion = 2;
      final client = FakeApiClient((m, p, b) {
        if (m == 'POST') {
          serverVersion = 5; // the other player moved meanwhile
          throw apiError(
            ApiErrorKind.conflict,
            'The board changed. Showing the latest.',
          );
        }
        return _match(version: serverVersion);
      });
      final c = MatchController(
        MatchApi(client, '/child'),
        'm1',
        poll: const Duration(hours: 1),
      );
      await Future<void>.delayed(Duration.zero);
      await c.play({'cell': 0});
      expect(c.state.notice, 'The board changed. Showing the latest.');
      expect(c.state.match!.version, 5);
      expect(c.state.sending, isFalse);
      c.dispose();
    },
  );

  test('an older poll reply never replaces a newer board', () async {
    final slow = Completer<Object?>();
    var n = 0;
    final client = FakeApiClient((m, p, b) {
      if (m == 'POST') return _match(version: 4, turn: 1);
      n++;
      return n == 1 ? _match() : _match(version: 3);
    });
    final c = MatchController(
      MatchApi(client, '/child'),
      'm1',
      poll: const Duration(hours: 1),
    );
    await Future<void>.delayed(Duration.zero);
    await c.play({'cell': 1}); // now at v4
    await c.refresh(); // a late v3 reply
    expect(c.state.match!.version, 4);
    slow.complete(null);
    c.dispose();
  });
}
