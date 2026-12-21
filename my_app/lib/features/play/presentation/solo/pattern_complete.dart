import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

/// One symbol in a pattern: a shape in one of four tones.
class PatternItem {
  const PatternItem(this.shape, this.tone);
  final int shape;
  final int tone;

  @override
  bool operator ==(Object other) =>
      other is PatternItem && other.shape == shape && other.tone == tone;

  @override
  int get hashCode => Object.hash(shape, tone);
}

/// A row to complete and the choices offered.
class PatternRound {
  const PatternRound(this.shown, this.answer, this.options);
  final List<PatternItem> shown;
  final PatternItem answer;
  final List<PatternItem> options;

  /// Repeating units: AB, AAB, ABC, ABB, ABCD (harder levels unlock more).
  static PatternRound generate(Random r, int level) {
    final units = <List<int>>[
      [0, 1],
      [0, 0, 1],
      [0, 1, 1],
      if (level >= 2) [0, 1, 2],
      if (level >= 3) [0, 1, 2, 3],
      if (level >= 3) [0, 0, 1, 2],
    ];
    final unit = units[r.nextInt(units.length)];
    final distinct = unit.reduce(max) + 1;
    final palette = <PatternItem>{};
    while (palette.length < distinct) {
      palette.add(PatternItem(r.nextInt(4), r.nextInt(4)));
    }
    final items = palette.toList();
    final length = unit.length * 2 + 1 + r.nextInt(unit.length);
    final seq = [
      for (var i = 0; i <= length; i++) items[unit[i % unit.length]],
    ];
    final answer = seq.removeLast();
    final options = <PatternItem>{answer, ...items};
    while (options.length < 4) {
      options.add(PatternItem(r.nextInt(4), r.nextInt(4)));
    }
    return PatternRound(seq, answer, options.toList()..shuffle(r));
  }
}

/// Pattern Path: what comes next?
class PatternCompleteGame extends SoloGame {
  const PatternCompleteGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static const rounds = 8;
  static const shapes = [
    Icons.circle,
    Icons.square_rounded,
    Icons.change_history_rounded,
    Icons.star_rounded,
  ];

  @override
  State<PatternCompleteGame> createState() => _PatternCompleteGameState();
}

class _PatternCompleteGameState extends State<PatternCompleteGame> {
  late final Random _r = Random(widget.seed);
  late PatternRound _round = PatternRound.generate(_r, widget.level);
  int _index = 0;
  int _correct = 0;
  PatternItem? _picked;

  Color _tone(BuildContext context, int t) {
    final c = context.mamily;
    return [
      c.brand.foreground,
      c.accent.foreground,
      c.success.foreground,
      c.info.foreground,
    ][t];
  }

  String _shapeName(BuildContext context, PatternItem p) {
    final l = context.l10n;
    final shape = [
      l.playShapeCircle,
      l.playShapeSquare,
      l.playShapeTriangle,
      l.playShapeStar,
    ][p.shape];
    return '$shape ${p.tone + 1}';
  }

  Future<void> _pick(PatternItem p) async {
    if (_picked != null) return;
    setState(() => _picked = p);
    if (p == _round.answer) _correct++;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    if (_index + 1 >= PatternCompleteGame.rounds) {
      widget.onFinished((_correct * 100 / PatternCompleteGame.rounds).round(), {
        'correct': _correct,
        'rounds': PatternCompleteGame.rounds,
      });
      return;
    }
    setState(() {
      _index++;
      _picked = null;
      _round = PatternRound.generate(_r, widget.level);
    });
  }

  Widget _symbol(BuildContext context, PatternItem p, double size) => Icon(
    PatternCompleteGame.shapes[p.shape],
    size: size,
    color: _tone(context, p.tone),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoundHeader(
          label: l.playRoundOf(_index + 1, PatternCompleteGame.rounds),
          value: _index / PatternCompleteGame.rounds,
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l.playWhatComesNext,
          style: context.type.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label: [
            for (final p in _round.shown) _shapeName(context, p),
          ].join(', '),
          child: ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final p in _round.shown) _symbol(context, p, 36),
                Icon(Icons.help_rounded, size: 36, color: context.mamily.ink3),
              ],
            ),
          ),
        ),
        const Spacer(),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final p in _round.options)
              ChoiceTile(
                semanticLabel: _shapeName(context, p),
                state: _picked == null
                    ? ChoiceState.idle
                    : p == _round.answer
                    ? ChoiceState.correct
                    : p == _picked
                    ? ChoiceState.wrong
                    : ChoiceState.idle,
                onTap: () => _pick(p),
                child: _symbol(context, p, 44),
              ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}
