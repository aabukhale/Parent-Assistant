import 'package:flutter/material.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';

/// Numbered "how to play" steps.
class HowToPlayList extends StatelessWidget {
  const HowToPlayList({super.key, required this.steps});
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(l.playHowToPlay, style: context.type.titleMedium),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 14,
                    child: Text('${i + 1}', style: context.type.labelMedium),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(steps[i], style: context.type.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> showHowToPlay(
  BuildContext context,
  String title,
  List<String> steps,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (ctx) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: ctx.type.titleLarge),
          const SizedBox(height: AppSpacing.md),
          HowToPlayList(steps: steps),
        ],
      ),
    ),
  ),
);
