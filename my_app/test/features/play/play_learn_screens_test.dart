import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/cache/offline_cache.dart';
import 'package:my_app/core/providers.dart';
import 'package:my_app/features/play/data/play_repository.dart';
import 'package:my_app/features/learn/presentation/kid_course_screen.dart';
import 'package:my_app/features/learn/presentation/kid_learn_screen.dart';
import 'package:my_app/features/play/presentation/kid_games_screen.dart';
import 'package:my_app/l10n/app_localizations.dart';

import '../../support/memory_offline_cache.dart';
import '../../support/test_api.dart';

Widget _host(TestApi api, Widget home, {String locale = 'en'}) =>
    UncontrolledProviderScope(
      container: api.container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: Locale(locale),
        home: Scaffold(body: home),
      ),
    );

Map<String, Object?> _ok(Object? data) => {'success': true, 'data': data};

void main() {
  final l = lookupAppLocalizations(const Locale('en'));
  late TestApi api;

  setUp(() {
    api = TestApi.create(
      token: 'child-token',
      locale: 'en',
      overrides: [
        offlineCacheProvider.overrideWithValue(MemoryOfflineCache()),
        // A child session plays as /child.
        matchApiProvider.overrideWith(
          (ref) => MatchApi(ref.watch(apiClientProvider), '/child'),
        ),
      ],
    );
  });
  tearDown(() => api.dispose());

  testWidgets(
    'Games tab lists solo games with rules and the together section',
    (tester) async {
      api.adapter
        ..onGet(
          '/child/games',
          (s) => s.reply(
            200,
            _ok([
              {
                'id': 'g1',
                'slug': 'memory-garden',
                'title': 'Memory Garden',
                'description': 'Find pairs',
                'engine': 'memory_match',
                'mode': 'solo',
                'how_to_play': ['Tap a card'],
                'best_score': 80,
              },
              {
                'id': 'g2',
                'slug': 'three-in-a-row',
                'title': 'Three in a Row',
                'engine': 'three_in_row',
                'mode': 'together',
                'how_to_play': ['Take turns'],
              },
            ]),
          ),
        )
        ..onGet(
          '/child/game-matches',
          (s) => s.reply(
            200,
            _ok({
              'open': [
                {
                  'id': 'm1',
                  'game': {
                    'slug': 'three-in-a-row',
                    'title': 'Three in a Row',
                    'engine': 'three_in_row',
                  },
                  'status': 'invited',
                  'version': 1,
                  'needs_my_answer': true,
                  'my_seat': 1,
                  'players': [
                    {
                      'seat': 0,
                      'name': 'Omar',
                      'accepted': true,
                      'is_me': false,
                    },
                    {
                      'seat': 1,
                      'name': 'Sara',
                      'accepted': false,
                      'is_me': true,
                    },
                  ],
                  'state': {},
                },
              ],
              'recent': [],
            }),
          ),
        );

      await tester.pumpWidget(_host(api, const KidGamesScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Memory Garden'), findsOneWidget);
      expect(find.text(l.playBestScore(80)), findsOneWidget);
      expect(find.text(l.playWith('Omar')), findsOneWidget);
      expect(find.text(l.playPillInvite), findsOneWidget);

      await tester.tap(find.byTooltip(l.playHowToPlay).first);
      await tester.pumpAndSettle();
      expect(find.text('Tap a card'), findsOneWidget);
    },
  );

  testWidgets(
    'Learn: locked course explains a parent can unlock it, with no buy button',
    (tester) async {
      api.adapter
        ..onGet(
          '/child/courses',
          (s) => s.reply(
            200,
            _ok([
              {
                'id': 'c1',
                'title': 'Feelings Explorers',
                'is_free': true,
                'lesson_count': 3,
                'available': true,
                'completed_lessons': 1,
              },
              {
                'id': 'c2',
                'title': 'Money Smart Kids',
                'is_free': false,
                'lesson_count': 4,
                'available': false,
              },
            ]),
          ),
        )
        ..onGet(
          '/child/courses/c2',
          (s) => s.reply(
            200,
            _ok({
              'id': 'c2',
              'title': 'Money Smart Kids',
              'is_free': false,
              'lesson_count': 2,
              'available': false,
              'locked_message': 'Ask a parent to unlock this course for you.',
              'lessons': [
                {
                  'id': 'l1',
                  'position': 1,
                  'title': 'Needs and wants',
                  'locked': false,
                  'is_preview': true,
                  'minutes': 6,
                },
                {
                  'id': 'l2',
                  'position': 2,
                  'title': 'Saving',
                  'locked': true,
                  'minutes': 6,
                },
              ],
            }),
          ),
        );

      await tester.pumpWidget(_host(api, const KidLearnScreen()));
      await tester.pumpAndSettle();
      expect(find.text(l.learnLessonsDone(1, 3)), findsOneWidget);
      expect(find.text(l.learnLockedShort), findsOneWidget);

      await tester.pumpWidget(
        _host(
          api,
          const KidCourseScreen(courseId: 'c2', title: 'Money Smart Kids'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l.learnLockedTitle), findsOneWidget);
      expect(find.text(l.learnFreePreview), findsOneWidget);
      expect(find.text(l.learnBuy), findsNothing);
      expect(find.textContaining('\$'), findsNothing);
    },
  );

  testWidgets('Games tab renders in Arabic and Hebrew without overflow', (
    tester,
  ) async {
    api.adapter
      ..onGet(
        '/child/games',
        (s) => s.reply(
          200,
          _ok([
            {
              'id': 'g1',
              'slug': 'memory-garden',
              'title': 'حديقة الذاكرة',
              'engine': 'memory_match',
              'mode': 'solo',
              'how_to_play': [],
            },
          ]),
        ),
      )
      ..onGet(
        '/child/game-matches',
        (s) => s.reply(200, _ok({'open': [], 'recent': []})),
      );
    for (final loc in ['ar', 'he']) {
      await tester.pumpWidget(_host(api, const KidGamesScreen(), locale: loc));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text(lookupAppLocalizations(Locale(loc)).playTogether),
        findsOneWidget,
      );
    }
  });
}
