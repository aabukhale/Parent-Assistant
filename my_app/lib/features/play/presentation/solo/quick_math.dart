import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

class MathQuestion {
  const MathQuestion(this.a, this.op, this.b, this.answer, this.options);
  final int a;
  final String op;
  final int b;
  final int answer;
  final List<int> options;

  String get text => '$a $op $b';

  /// Easy: + within 10 · Medium: + / − within 20 · Hard: × up to 10 and + within 50.
  static MathQuestion generate(Random r, int level) {
    late int a, b, ans;
    late String op;
    switch (level) {
      case 1:
        a = r.nextInt(6);
        b = r.nextInt(5);
        op = '+';
        ans = a + b;
      case 2:
        if (r.nextBool()) {
          a = r.nextInt(11);
          b = r.nextInt(10);
          op = '+';
          ans = a + b;
        } else {
          a = 5 + r.nextInt(16);
          b = r.nextInt(a + 1);
          op = '−';
          ans = a - b;
        }
      default:
        if (r.nextBool()) {
          a = 2 + r.nextInt(9);
          b = 2 + r.nextInt(9);
          op = '×';
          ans = a * b;
        } else {
          a = 10 + r.nextInt(30);
          b = r.nextInt(20);
          op = '+';
          ans = a + b;
        }
    }
    final opts = <int>{ans};
    while (opts.length < 4) {
      final delta = r.nextInt(5) + 1;
      final v = r.nextBool() ? ans + delta : ans - delta;
      if (v >= 0) opts.add(v);
    }
    return MathQuestion(a, op, b, ans, opts.toList()..shuffle(r));
  }
}

/// Number Splash: ten quick sums; faster right answers earn a bonus.
class QuickMathGame extends SoloGame {
  const QuickMathGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static const rounds = 10;
  static const seconds = 10;

  /// 7 for a right answer + up to 3 for speed → 100 max over 10 rounds.
  static int pointsFor({required bool correct, required int secondsLeft}) =>
      correct ? 7 + (secondsLeft * 3 / seconds).floor().clamp(0, 3) : 0;

  @override
  State<QuickMathGame> createState() => _QuickMathGameState();
}

class _QuickMathGameState extends State<QuickMathGame> {
  late final Random _r = Random(widget.seed);
  late MathQuestion _q = MathQuestion.generate(_r, widget.level);
  int _index = 0;
  int _score = 0;
  int _correct = 0;
  int _left = QuickMathGame.seconds;
  int? _picked;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = QuickMathGame.seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _answer(null);
    });
  }

  Future<void> _answer(int? v) async {
    if (_picked != null) return;
    _timer?.cancel();
    final ok = v == _q.answer;
    setState(() => _picked = v ?? -1);
    if (ok) _correct++;
    _score += QuickMathGame.pointsFor(correct: ok, secondsLeft: _left);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    if (_index + 1 >= QuickMathGame.rounds) {
      widget.onFinished(_score.clamp(0, 100), {
        'correct': _correct,
        'rounds': QuickMathGame.rounds,
        'level': widget.level,
      });
      return;
    }
    setState(() {
      _index++;
      _picked = null;
      _q = MathQuestion.generate(_r, widget.level);
    });
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoundHeader(
          label: l.playRoundOf(_index + 1, QuickMathGame.rounds),
          value: _index / QuickMathGame.rounds,
        ),
        const SizedBox(height: AppSpacing.xxl),
        Center(
          child: Semantics(
            liveRegion: true,
            label: l.playSecondsLeft(_left),
            child: SizedBox(
              width: 180,
              height: 180,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: _left / QuickMathGame.seconds,
                    strokeWidth: 10,
                    backgroundColor: c.info.background,
                  ),
                  Center(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(_q.text, style: context.type.displaySmall),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final o in _q.options)
              ChoiceTile(
                semanticLabel: '$o',
                state: _picked == null
                    ? ChoiceState.idle
                    : o == _q.answer
                    ? ChoiceState.correct
                    : o == _picked
                    ? ChoiceState.wrong
                    : ChoiceState.idle,
                onTap: () => _answer(o),
                child: Text('$o', style: context.type.headlineMedium),
              ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}
