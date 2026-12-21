import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';

/// Called once when a round ends. [score] is 0–100.
typedef GameFinished = void Function(int score, Map<String, Object?> progress);

/// Common inputs for every solo game.
abstract class SoloGame extends StatefulWidget {
  const SoloGame({
    super.key,
    required this.level,
    required this.seed,
    required this.onFinished,
  });

  /// 1 easy · 2 medium · 3 hard.
  final int level;
  final int seed;
  final GameFinished onFinished;
}

/// A big, labelled, tappable tile used by the choice-based games.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.child,
    required this.onTap,
    required this.semanticLabel,
    this.state = ChoiceState.idle,
    this.size = 88,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String semanticLabel;
  final ChoiceState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.mamily;
    final tone = switch (state) {
      ChoiceState.correct => c.success,
      ChoiceState.wrong => c.danger,
      ChoiceState.selected => c.brand,
      ChoiceState.idle => c.neutral,
    };
    return Semantics(
      button: true,
      label: semanticLabel,
      selected: state == ChoiceState.selected,
      child: Material(
        color: state == ChoiceState.idle ? c.surface : tone.background,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.largeAll,
          side: BorderSide(
            color: state == ChoiceState.idle ? c.border : tone.border,
            width: AppSizes.borderWidthStrong,
          ),
        ),
        child: InkWell(
          borderRadius: AppRadii.largeAll,
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(child: ExcludeSemantics(child: child)),
          ),
        ),
      ),
    );
  }
}

enum ChoiceState { idle, selected, correct, wrong }

/// "Round 3 of 8" + progress bar.
class RoundHeader extends StatelessWidget {
  const RoundHeader({super.key, required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(label, style: context.type.labelLarge, textAlign: TextAlign.center),
      const SizedBox(height: AppSpacing.sm),
      ClipRRect(
        borderRadius: AppRadii.smallAll,
        child: LinearProgressIndicator(value: value, minHeight: 8),
      ),
    ],
  );
}
