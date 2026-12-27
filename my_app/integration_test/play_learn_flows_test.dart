// Real-backend journeys for Games, Learn and immediate rule delivery, with
// the CHILD app on a simulator/emulator and the parent acting through the
// API (a second account on a "second device").
//
// Run against an ISOLATED backend (throwaway SQLite) started with the local
// purchase verifier, never the normal dev DB:
//
//   cd ../mamily
//   touch /tmp/mamily_it.sqlite
//   DB_DATABASE=/tmp/mamily_it.sqlite php artisan migrate --force
//   DB_DATABASE=/tmp/mamily_it.sqlite php artisan mamily:demo-seed
//   DB_DATABASE=/tmp/mamily_it.sqlite MAMILY_STORE_VERIFIER=fake \
//     PHP_CLI_SERVER_WORKERS=6 php artisan serve --port=8102
//   flutter test integration_test/play_learn_flows_test.dart -d <device> \
//     --dart-define=API_BASE_URL=http://127.0.0.1:8102/api/v1
//
// Latencies are printed as `LATENCY <name> <ms>` for the handoff report.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:my_app/core/storage/secure_token_storage.dart';
import 'package:my_app/features/play/presentation/solo/word_match.dart';

import 'support/backend.dart';
import 'support/ui.dart';

/// Switch child tabs, first closing a one-time sheet (e.g. "your location
/// is shared") that a fresh pairing shows over the tab bar.
Future<void> openTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 300));
    if (find.byType(BottomSheet).evaluate().isNotEmpty) {
      await Navigator.of(
        tester.element(find.byType(BottomSheet).first),
      ).maybePop();
      continue;
    }
    if (tab.hitTestable().evaluate().isNotEmpty) {
      await tester.tap(tab);
      await tester.pump(const Duration(milliseconds: 300));
      return;
    }
  }
  await tester.tap(tab);
}

Map<String, dynamic> _d(dynamic r) =>
    ((r.data as Map)['data'] as Map).cast<String, dynamic>();

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ParentApi parent;
  late String omar;

  setUpAll(() async {
    parent = await ParentApi.signIn();
    omar = await parent.childId('Omar');
    await SecureTokenStorage().clearEverything();
  });
  tearDownAll(() async {
    await SecureTokenStorage().clearEverything();
    await parent.signOut();
  });

  testWidgets(
    'parent invites → child sees it, accepts, and both play on separate accounts',
    (tester) async {
      await launchAsChild(tester, parent, omar);
      await openTab(tester, l.kidTabGames);
      await pumpUntil(tester, find.text(l.playInviteSomeone));

      final f = '/families/${parent.familyId}';
      final sw = Stopwatch()..start();
      final m = _d(
        await parent.dio.post<dynamic>(
          '$f/game-matches',
          data: {
            'game': 'three-in-a-row',
            'opponent_type': 'child',
            'opponent_id': omar,
          },
        ),
      );
      final id = m['id'] as String;
      await pumpUntil(
        tester,
        find.text(l.playPillInvite),
        timeout: const Duration(seconds: 15),
      );
      debugPrint('LATENCY invite_visible_on_child ${sw.elapsedMilliseconds}');

      await tester.tap(find.text(l.playPillInvite));
      await pumpUntil(tester, find.text(l.playAccept));
      await tester.tap(find.text(l.playAccept));
      // Parent moves first (seat 0).
      final accepted = await eventually(
        () async => _d(await parent.dio.get<dynamic>('$f/game-matches/$id')),
        (x) => x['status'] == 'active',
      );
      expect(accepted['status'], 'active');
      sw.reset();
      final v = accepted['version'] as int;
      await parent.dio.post<dynamic>(
        '$f/game-matches/$id/moves',
        data: {
          'client_move_id': 'p1-$id',
          'expected_version': v,
          'move': {'cell': 4},
        },
      );
      await pumpUntil(
        tester,
        find.text(l.playYourTurn),
        timeout: const Duration(seconds: 10),
      );
      debugPrint(
        'LATENCY parent_move_visible_on_child ${sw.elapsedMilliseconds}',
      );

      // Child taps square 1 in the app; the server records it for the parent.
      await tester.tap(find.bySemanticsLabel(l.playSquareEmpty(1)));
      final afterChild = await eventually(
        () async => _d(await parent.dio.get<dynamic>('$f/game-matches/$id')),
        (x) => x['turn_seat'] == 0,
      );
      expect((afterChild['state'] as Map)['cells'][0], 1);

      // A stale parent move (old version) is refused; the board is unchanged.
      final stale = await parent.dio.post<dynamic>(
        '$f/game-matches/$id/moves',
        data: {
          'client_move_id': 'p-stale-$id',
          'expected_version': v,
          'move': {'cell': 8},
        },
      );
      expect(stale.statusCode, 409);
      await parent.dio.post<dynamic>('$f/game-matches/$id/resign');
      await pumpUntil(
        tester,
        find.text(l.playOtherLeft(afterChild['players'][0]['name'] as String)),
        timeout: const Duration(seconds: 10),
      );
    },
  );

  testWidgets(
    'a course bought for Omar (sandbox, server-verified) unlocks on his phone',
    (tester) async {
      await launchAsChild(tester, parent, omar);
      await openTab(tester, l.kidTabLearn);
      final f = '/families/${parent.familyId}';
      final courses =
          ((await parent.dio.get<dynamic>('$f/courses')).data['data'] as List)
              .cast<Map>();
      // A paid course Omar doesn't have yet (re-seed the throwaway DB to rerun).
      final course = courses.firstWhere(
        (c) =>
            c['is_free'] != true &&
            !(c['children'] as List).any(
              (x) => x['id'] == omar && x['has_access'] == true,
            ),
      );
      final title = course['title'] as String;
      final lessons = course['lesson_count'] as int;
      await pumpUntil(tester, find.text(title));
      expect(find.text(l.learnLockedShort), findsWidgets);
      final intent = _d(
        await parent.dio.post<dynamic>(
          '$f/course-purchases',
          data: {
            'course_id': course['id'],
            'child_id': omar,
            'platform': 'ios',
          },
        ),
      );
      final sw = Stopwatch()..start();
      final verified = _d(
        await parent.dio.post<dynamic>(
          '$f/course-purchases/${intent['id']}/verify',
          data: {
            'transaction_id': '${DateTime.now().millisecondsSinceEpoch}',
            'account_token': intent['account_token'],
          },
        ),
      );
      expect(verified['status'], 'verified');
      // Appears under "My courses" with progress (no lock) — via the pulse.
      await pumpUntil(
        tester,
        find.text(l.learnLessonsDone(0, lessons)),
        timeout: const Duration(seconds: 15),
      );
      debugPrint(
        'LATENCY course_unlock_visible_on_child ${sw.elapsedMilliseconds}',
      );

      await tester.tap(find.text(title));
      await pumpUntil(tester, find.text(l.learnStart));
      await tester.tap(find.text(l.learnStart));
      await pumpUntil(
        tester,
        find.textContaining(l.learnStepOf(1, 9).split('9').first),
      );
    },
  );

  testWidgets(
    'lock → unlock while the child app is open: the phone fetches the latest within the pulse',
    (tester) async {
      await launchAsChild(tester, parent, omar);
      await pumpUntil(tester, find.text(l.kidTabToday));
      final f = '/families/${parent.familyId}/children/$omar/device-rules';
      final sw = Stopwatch()..start();
      await parent.dio.post<dynamic>('$f/restrict-now', data: {});
      final released = _d(
        await parent.dio.post<dynamic>('$f/release', data: {}),
      );
      final latest = released['version'] as int;
      final st = await eventually(
        () async => _d(await parent.dio.get<dynamic>(f)),
        (s) => ((s['status'] as Map)['devices'] as List).any(
          (d) => (d['received_version'] as int? ?? 0) >= latest,
        ),
        timeout: const Duration(seconds: 15),
      );
      debugPrint(
        'LATENCY rules_latest_received_on_child ${sw.elapsedMilliseconds}',
      );
      final dev = ((st['status'] as Map)['devices'] as List)
          .cast<Map>()
          .firstWhere((d) => (d['received_version'] as int? ?? 0) >= latest);
      expect(dev['received_version'], latest);
      // Simulator: no Screen Time → honest "unsupported/permission_needed", never "active".
      expect(dev['state'], isNot('active'));
    },
  );

  testWidgets('solo: play a whole Word Pairs round, score is saved for the child', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await launchAsChild(tester, parent, omar);
    await openTab(tester, l.kidTabGames);
    final card = await scrollTo(tester, 'Word Pairs');
    await tester.tap(card);
    await pumpUntil(tester, find.text(l.playStart));
    await tester.tap(find.text(l.playStart));
    for (var round = 0; round < WordMatchGame.rounds; round++) {
      await pumpUntil(
        tester,
        find.text(l.playRoundOf(round + 1, WordMatchGame.rounds)),
      );
      // The big word on screen is the target; its picture carries the same label.
      final target = WordMatchGame.words
          .map((w) => w.$2)
          .firstWhere((w) => find.text(w).evaluate().isNotEmpty);
      await tester.tap(find.bySemanticsLabel(target).last);
      await tester.pump(const Duration(milliseconds: 900));
    }
    await pumpUntil(tester, find.text(l.playYourScore(100)));
    final progress = await eventually(
      () async =>
          ((await parent.dio.get<dynamic>(
                    '/families/${parent.familyId}/children/$omar/game-progress',
                  )).data['data']
                  as List)
              .cast<Map>(),
      (p) => p.any((x) => x['best_score'] == 100),
    );
    expect(progress.any((x) => x['best_score'] == 100), isTrue);
    semantics.dispose();
  });
}
