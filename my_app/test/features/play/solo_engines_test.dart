import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/play/presentation/solo/maze.dart';
import 'package:my_app/features/play/presentation/solo/memory_match.dart';
import 'package:my_app/features/play/presentation/solo/pattern_complete.dart';
import 'package:my_app/features/play/presentation/solo/quick_math.dart';

void main() {
  group('maze', () {
    test('is a perfect maze: every cell reachable, goal has a path', () {
      for (final n in [6, 8, 10]) {
        for (var seed = 0; seed < 20; seed++) {
          final m = MazeGrid.generate(n, Random(seed));
          // A perfect maze on n² cells has exactly n²-1 passages.
          var passages = 0;
          for (var c = 0; c < n * n; c++) {
            if (m.open(c, 1)) passages++;
            if (m.open(c, 2)) passages++;
          }
          expect(passages, n * n - 1);
          expect(m.shortest(), greaterThanOrEqualTo(2 * (n - 1)));
        }
      }
    });

    test('walls block moves; the same seed builds the same maze', () {
      final a = MazeGrid.generate(6, Random(7));
      final b = MazeGrid.generate(6, Random(7));
      expect(a.walls, b.walls);
      expect(a.step(0, 0), isNull, reason: 'north edge is always a wall');
      expect(a.step(0, 3), isNull, reason: 'west edge is always a wall');
    });

    test('score: perfect path 100, extra steps cost 3, floor 20', () {
      expect(MazeGame.scoreFor(10, 10), 100);
      expect(MazeGame.scoreFor(14, 10), 88);
      expect(MazeGame.scoreFor(100, 10), 20);
    });
  });

  test('memory score: perfect 100, −5 per extra move, floor 10', () {
    expect(MemoryMatchGame.scoreFor(6, 6), 100);
    expect(MemoryMatchGame.scoreFor(6, 10), 80);
    expect(MemoryMatchGame.scoreFor(6, 60), 10);
    expect(MemoryMatchGame.pairsFor(1), 6);
    expect(MemoryMatchGame.pairsFor(3), 10);
  });

  test('pattern rounds always offer the right answer once among 4 choices', () {
    final r = Random(3);
    for (var level = 1; level <= 3; level++) {
      for (var i = 0; i < 200; i++) {
        final round = PatternRound.generate(r, level);
        expect(round.options.where((o) => o == round.answer).length, 1);
        expect(round.options.toSet().length, round.options.length);
        expect(round.options.length, greaterThanOrEqualTo(4));
        expect(round.shown.length, greaterThanOrEqualTo(4));
      }
    }
  });

  test('math questions are correct, non-negative and include the answer', () {
    final r = Random(11);
    for (var level = 1; level <= 3; level++) {
      for (var i = 0; i < 300; i++) {
        final q = MathQuestion.generate(r, level);
        final expected = switch (q.op) {
          '+' => q.a + q.b,
          '−' => q.a - q.b,
          _ => q.a * q.b,
        };
        expect(q.answer, expected);
        expect(q.answer, greaterThanOrEqualTo(0));
        expect(q.options, contains(q.answer));
        expect(q.options.toSet().length, 4);
        if (level == 1) expect(q.answer, lessThanOrEqualTo(10));
      }
    }
    expect(QuickMathGame.pointsFor(correct: true, secondsLeft: 10), 10);
    expect(QuickMathGame.pointsFor(correct: true, secondsLeft: 0), 7);
    expect(QuickMathGame.pointsFor(correct: false, secondsLeft: 10), 0);
  });
}
