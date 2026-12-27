import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../../kid/presentation/kid_widgets.dart';
import '../application/play_providers.dart';
import '../data/play_models.dart';
import 'how_to_play.dart';
import 'solo/solo_game_screen.dart';
import 'together_section.dart';

IconData gameIcon(String engine) => switch (engine) {
  'memory_match' => Icons.style_rounded,
  'pattern_complete' => Icons.category_rounded,
  'maze' => Icons.route_rounded,
  'word_match' => Icons.abc_rounded,
  'sequence_order' => Icons.format_list_numbered_rounded,
  'quick_math' => Icons.calculate_rounded,
  'three_in_row' => Icons.grid_3x3_rounded,
  'dots_boxes' => Icons.grid_on_rounded,
  'pair_duel' => Icons.people_alt_rounded,
  _ => Icons.sports_esports_rounded,
};

/// Child Games tab: solo games (find, learn the rules, start, replay) and
/// "Play together" with family members on their own phones.
class KidGamesScreen extends ConsumerWidget {
  const KidGamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final catalog = ref.watch(kidGameCatalogProvider);
    Future<void> refresh() async {
      ref
        ..invalidate(kidGameCatalogProvider)
        ..invalidate(matchListProvider);
    }

    return SafeArea(
      bottom: false,
      child: AppContentFrame(
        maxWidth: 720,
        child: catalog.when(
          skipLoadingOnRefresh: true,
          loading: () => const LoadingView(),
          error: (e, _) => ErrorRetryView(error: e, onRetry: refresh),
          data: (games) {
            final solo = games
                .where((g) => !g.together && soloEngines.contains(g.engine))
                .toList();
            final together = games.where((g) => g.together).toList();
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  Text(l.kidTabGames, style: context.type.headlineSmall),
                  KidSectionTitle(l.playTogether),
                  TogetherSection(games: together),
                  KidSectionTitle(l.playSolo),
                  if (solo.isEmpty)
                    EmptyView(
                      icon: Icons.sports_esports_rounded,
                      message: l.playNoGames,
                    )
                  else
                    LayoutBuilder(
                      builder: (context, box) {
                        final columns = box.maxWidth > 560 ? 2 : 1;
                        return Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: [
                            for (final g in solo)
                              SizedBox(
                                width: columns == 1
                                    ? box.maxWidth
                                    : (box.maxWidth - AppSpacing.md) / 2,
                                child: _GameCard(game: g),
                              ),
                          ],
                        );
                      },
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({required this.game});
  final PlayGame game;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return KidCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => SoloGameScreen(game: game)),
      ),
      child: Row(
        children: [
          IconTile(icon: gameIcon(game.engine), size: 56),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(game.title, style: context.type.titleMedium),
                if (game.description != null)
                  Text(
                    game.description!,
                    style: context.type.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (game.bestScore != null)
                  Text(
                    l.playBestScore(game.bestScore!),
                    style: context.type.labelMedium,
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: l.playHowToPlay,
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => showHowToPlay(context, game.title, game.howToPlay),
          ),
        ],
      ),
    );
  }
}
