import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/providers.dart';
import '../data/play_models.dart';
import 'together_section.dart';

/// Together games a parent can start (from the parent catalog).
final parentTogetherGamesProvider = FutureProvider.autoDispose<List<PlayGame>>((
  ref,
) async {
  final env = await ref
      .watch(apiClientProvider)
      .get('/games', query: {'per_page': 50});
  return [
    for (final g in env.dataList.whereType<Map>())
      if ((g['config'] as Map?)?['multiplayer'] == true)
        PlayGame(
          id: g['id'] as String,
          slug: g['slug'] as String,
          title: g['title'] as String? ?? '',
          description: g['description'] as String?,
          engine: (g['config'] as Map)['engine'] as String? ?? '',
          together: true,
          howToPlay: [
            for (final s
                in ((g['config'] as Map)['how_to_play'] as List? ?? const []))
              '$s',
          ],
        ),
  ];
});

/// Parent: play a game with your child, each on your own phone.
class ParentPlayScreen extends ConsumerWidget {
  const ParentPlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final games = ref.watch(parentTogetherGamesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.playWithYourChild)),
      body: SafeArea(
        child: AppContentFrame(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(l.playWithYourChildBody, style: context.type.bodyMedium),
              const SizedBox(height: AppSpacing.lg),
              games.when(
                loading: () => const LoadingView(),
                error: (e, _) => ErrorRetryView(
                  error: e,
                  onRetry: () async =>
                      ref.invalidate(parentTogetherGamesProvider),
                ),
                data: (g) => TogetherSection(games: g),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
