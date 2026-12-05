import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

/// Memory Garden: flip two cards, keep pairs, find them all.
class MemoryMatchGame extends SoloGame {
  const MemoryMatchGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static const icons = [
    Icons.local_florist_rounded,
    Icons.pets_rounded,
    Icons.bug_report_rounded,
    Icons.eco_rounded,
    Icons.wb_sunny_rounded,
    Icons.water_drop_rounded,
    Icons.cloud_rounded,
    Icons.park_rounded,
    Icons.emoji_nature_rounded,
    Icons.spa_rounded,
  ];

  static int pairsFor(int level) => switch (level) {
    1 => 6,
    2 => 8,
    _ => 10,
  };

  /// 100 for a perfect game, −5 per extra move, never below 10.
  static int scoreFor(int pairs, int moves) =>
      (100 - (moves - pairs) * 5).clamp(10, 100);

  @override
  State<MemoryMatchGame> createState() => _MemoryMatchGameState();
}

class _MemoryMatchGameState extends State<MemoryMatchGame> {
  late final List<int> _deck;
  final Set<int> _matched = {};
  final List<int> _open = [];
  int _moves = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final pairs = MemoryMatchGame.pairsFor(widget.level);
    _deck = [
      for (var i = 0; i < pairs; i++) ...[i, i],
    ]..shuffle(Random(widget.seed));
  }

  Future<void> _tap(int i) async {
    if (_busy || _matched.contains(i) || _open.contains(i)) return;
    setState(() => _open.add(i));
    if (_open.length < 2) return;
    _moves++;
    final [a, b] = _open;
    if (_deck[a] == _deck[b]) {
      setState(() {
        _matched.addAll([a, b]);
        _open.clear();
      });
      if (_matched.length == _deck.length) {
        widget.onFinished(MemoryMatchGame.scoreFor(_deck.length ~/ 2, _moves), {
          'moves': _moves,
          'pairs': _deck.length ~/ 2,
        });
      }
      return;
    }
    _busy = true;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _open.clear();
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final columns = _deck.length <= 12 ? 3 : 4;
    return Column(
      children: [
        RoundHeader(
          label: l.playMovesPairs(
            _moves,
            _matched.length ~/ 2,
            _deck.length ~/ 2,
          ),
          value: _matched.length / _deck.length,
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final rows = (_deck.length / columns).ceil();
              final size = min(
                (box.maxWidth - AppSpacing.sm * (columns - 1)) / columns,
                (box.maxHeight - AppSpacing.sm * (rows - 1)) / rows,
              ).clamp(48.0, 120.0);
              return Center(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.center,
                  children: [
                    for (var i = 0; i < _deck.length; i++)
                      _card(context, i, size),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, int i, double size) {
    final faceUp = _matched.contains(i) || _open.contains(i);
    final l = context.l10n;
    return ChoiceTile(
      size: size,
      semanticLabel: faceUp
          ? l.playCardFaceUp(i + 1)
          : l.playCardFaceDown(i + 1),
      state: _matched.contains(i)
          ? ChoiceState.correct
          : _open.contains(i)
          ? ChoiceState.selected
          : ChoiceState.idle,
      onTap: faceUp ? null : () => _tap(i),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: faceUp
            ? Icon(
                MemoryMatchGame.icons[_deck[i]],
                key: ValueKey('f$i'),
                size: size * 0.5,
                color: context.mamily.brand.foreground,
              )
            : Icon(
                Icons.help_outline_rounded,
                key: ValueKey('b$i'),
                size: size * 0.35,
                color: context.mamily.ink3,
              ),
      ),
    );
  }
}
