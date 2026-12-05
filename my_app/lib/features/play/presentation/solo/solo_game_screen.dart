import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/util/client_id.dart';
import '../../application/play_providers.dart';
import '../../data/play_models.dart';
import '../../data/play_repository.dart';
import '../how_to_play.dart';
import 'maze.dart';
import 'memory_match.dart';
import 'pattern_complete.dart';
import 'quick_math.dart';
import 'sequence_order.dart';
import 'solo_common.dart';
import 'word_match.dart';

/// Builds the widget for a solo engine id; null for unknown engines.
SoloGame? buildSoloGame(
  String engine, {
  required Key key,
  required int level,
  required int seed,
  required GameFinished onFinished,
}) => switch (engine) {
  'memory_match' => MemoryMatchGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  'pattern_complete' => PatternCompleteGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  'maze' => MazeGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  'word_match' => WordMatchGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  'sequence_order' => SequenceOrderGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  'quick_math' => QuickMathGame(
    key: key,
    level: level,
    seed: seed,
    onFinished: onFinished,
  ),
  _ => null,
};

const soloEngines = {
  'memory_match',
  'pattern_complete',
  'maze',
  'word_match',
  'sequence_order',
  'quick_math',
};

enum _Phase { intro, playing, finished }

/// Start → play → finish → replay, for every solo game. Each round is a
/// backend session (idempotent start, single submit), so progress and best
/// scores persist; if the phone is offline the round is still playable and
/// the child is told the score wasn't saved.
class SoloGameScreen extends ConsumerStatefulWidget {
  const SoloGameScreen({super.key, required this.game});
  final PlayGame game;

  @override
  ConsumerState<SoloGameScreen> createState() => _SoloGameScreenState();
}

class _SoloGameScreenState extends ConsumerState<SoloGameScreen> {
  _Phase _phase = _Phase.intro;
  int _level = 1;
  int _seed = 0;
  int _round = 0;
  int _score = 0;
  int? _best;
  bool? _saved;
  String? _sessionId;

  @override
  void initState() {
    super.initState();
    _best = widget.game.bestScore;
  }

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.playing;
      _seed = Random().nextInt(1 << 31);
      _round++;
      _saved = null;
      _sessionId = null;
    });
    try {
      _sessionId = await ref
          .read(kidGamesApiProvider)
          .startSession(widget.game.id, newClientId());
    } catch (_) {
      _sessionId = null; // offline: play anyway
    }
  }

  Future<void> _finished(int score, Map<String, Object?> progress) async {
    setState(() {
      _phase = _Phase.finished;
      _score = score;
      if (_best == null || score > _best!) _best = score;
    });
    final id = _sessionId;
    var ok = false;
    if (id != null) {
      try {
        await ref
            .read(kidGamesApiProvider)
            .submit(id, score: score, progress: {...progress, 'level': _level});
        ok = true;
        ref.invalidate(kidGameCatalogProvider);
      } catch (_) {}
    }
    if (mounted) setState(() => _saved = ok);
  }

  Future<bool> _confirmLeave() async {
    if (_phase != _Phase.playing) return true;
    final id = _sessionId;
    if (id != null) {
      // Best effort: an abandoned round still counts as played.
      ref
          .read(kidGamesApiProvider)
          .submit(id, score: 0, abandoned: true)
          .ignore();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final g = widget.game;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(g.title)),
        body: SafeArea(
          child: AppContentFrame(
            maxWidth: 640,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: switch (_phase) {
                _Phase.intro => _intro(context),
                _Phase.playing =>
                  buildSoloGame(
                        g.engine,
                        key: ValueKey(_round),
                        level: _level,
                        seed: _seed,
                        onFinished: _finished,
                      ) ??
                      EmptyView(
                        icon: Icons.extension_off_rounded,
                        message: l.playUnknownGame,
                      ),
                _Phase.finished => _result(context),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final l = context.l10n;
    final g = widget.game;
    return ListView(
      children: [
        if (g.description != null) ...[
          Text(g.description!, style: context.type.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
        ],
        HowToPlayList(steps: g.howToPlay),
        const SizedBox(height: AppSpacing.xl),
        Text(l.playChooseLevel, style: context.type.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 1, label: Text(l.playLevelEasy)),
            ButtonSegment(value: 2, label: Text(l.playLevelMedium)),
            ButtonSegment(value: 3, label: Text(l.playLevelHard)),
          ],
          selected: {_level},
          onSelectionChanged: (s) => setState(() => _level = s.first),
        ),
        if (_best != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(l.playBestScore(_best!), style: context.type.bodyMedium),
        ],
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(l.playStart),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.minTouchTargetKid),
          ),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(Icons.emoji_events_rounded, size: 96, color: c.accent.foreground),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          liveRegion: true,
          child: Text(
            l.playYourScore(_score),
            style: context.type.headlineMedium,
            textAlign: TextAlign.center,
          ),
        ),
        if (_best != null)
          Text(
            l.playBestScore(_best!),
            style: context.type.bodyLarge,
            textAlign: TextAlign.center,
          ),
        const SizedBox(height: AppSpacing.md),
        if (_saved == false)
          NoticeBanner(message: l.playNotSaved, tone: AppTone.warning),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton.icon(
          onPressed: _start,
          icon: const Icon(Icons.replay_rounded),
          label: Text(l.playAgain),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.minTouchTargetKid),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: () => setState(() => _phase = _Phase.intro),
          child: Text(l.playChangeLevel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(l.playBackToGames),
        ),
      ],
    );
  }
}
