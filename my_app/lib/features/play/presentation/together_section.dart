import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/localization/l10n.dart';
import '../application/play_providers.dart';
import '../data/play_models.dart';
import '../data/play_repository.dart';
import 'how_to_play.dart';
import 'match/match_screen.dart';

/// "Play together": invitations, games in progress, recent results and an
/// invite button. Shared by the child Games tab and the parent screen.
class TogetherSection extends ConsumerWidget {
  const TogetherSection({super.key, required this.games});

  /// Together games the invite sheet offers (slug, title, rules).
  final List<PlayGame> games;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final list = ref.watch(matchListProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.tonalIcon(
          onPressed: games.isEmpty
              ? null
              : () => showInviteSheet(context, ref, games),
          icon: const Icon(Icons.group_add_rounded),
          label: Text(l.playInviteSomeone),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.minTouchTargetKid),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        list.when(
          skipLoadingOnRefresh: true,
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => ErrorRetryView(
            error: e,
            onRetry: () async => ref.invalidate(matchListProvider),
          ),
          data: (ml) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ml.open.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    l.playNoMatches,
                    style: context.type.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final m in ml.open) _MatchTile(match: m),
              if (ml.recent.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(l.playRecent, style: context.type.labelLarge),
                const SizedBox(height: AppSpacing.xs),
                for (final m in ml.recent.take(5)) _MatchTile(match: m),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({required this.match});
  final GameMatch match;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final other = match.opponent?.name ?? '';
    final (label, tone) = switch (match.status) {
      'invited' when match.needsMyAnswer => (l.playPillInvite, AppTone.accent),
      'invited' => (l.playPillWaiting, AppTone.neutral),
      'active' when match.myTurn => (l.playPillYourTurn, AppTone.success),
      'active' => (l.playPillTheirTurn, AppTone.neutral),
      'finished' when match.isDraw => (l.playDraw, AppTone.neutral),
      'finished' when match.iWon => (l.playPillWon, AppTone.success),
      'finished' => (l.playPillLost, AppTone.neutral),
      _ => (l.playPillEnded, AppTone.neutral),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppListTile(
        leading: const Icon(Icons.sports_esports_rounded),
        title: match.gameTitle,
        subtitle: l.playWith(other),
        trailing: StatusPill(label: label, tone: tone),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MatchScreen(matchId: match.id),
          ),
        ),
      ),
    );
  }
}

/// Pick a game and a family member, then open the new match.
Future<void> showInviteSheet(
  BuildContext context,
  WidgetRef ref,
  List<PlayGame> games,
) async {
  final l = context.l10n;
  var game = games.first;
  PlayPlayer? who;
  var sending = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    // The sheet is its own route: it watches through its own Consumer, or it
    // would never rebuild when the player list arrives.
    builder: (ctx) => Consumer(
      builder: (ctx, sheetRef, _) => StatefulBuilder(
        builder: (ctx, setState) {
          final players = sheetRef.watch(matchPlayersProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l.playInviteSomeone, style: ctx.type.titleLarge),
                    const SizedBox(height: AppSpacing.md),
                    Text(l.playPickGame, style: ctx.type.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    RadioGroup<String>(
                      groupValue: game.slug,
                      onChanged: (v) => setState(
                        () => game = games.firstWhere((g) => g.slug == v),
                      ),
                      child: Column(
                        children: [
                          for (final g in games)
                            RadioListTile<String>(
                              value: g.slug,
                              title: Text(g.title),
                              subtitle: g.description == null
                                  ? null
                                  : Text(g.description!),
                              secondary: IconButton(
                                tooltip: l.playHowToPlay,
                                icon: const Icon(Icons.help_outline_rounded),
                                onPressed: () =>
                                    showHowToPlay(ctx, g.title, g.howToPlay),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(l.playPickPlayer, style: ctx.type.labelLarge),
                    const SizedBox(height: AppSpacing.xs),
                    players.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text(l.playPlayersError),
                      data: (ps) => ps.isEmpty
                          ? Text(l.playNoPlayers, style: ctx.type.bodyMedium)
                          : Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                for (final p in ps)
                                  ChoiceChip(
                                    label: Text(p.name),
                                    avatar: Icon(
                                      p.type == 'parent'
                                          ? Icons.face_rounded
                                          : Icons.child_care_rounded,
                                      size: 18,
                                    ),
                                    selected: who?.id == p.id,
                                    onSelected: (_) => setState(() => who = p),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton.icon(
                      onPressed: who == null || sending
                          ? null
                          : () async {
                              setState(() => sending = true);
                              try {
                                final m = await ref
                                    .read(matchApiProvider)
                                    .invite(game.slug, who!);
                                ref.read(matchSignalProvider.notifier).state++;
                                if (!ctx.mounted) return;
                                Navigator.of(ctx).pop();
                                if (context.mounted) {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          MatchScreen(matchId: m.id),
                                    ),
                                  );
                                }
                              } on ApiException catch (e) {
                                setState(() => sending = false);
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        e.rawMessage ?? l.playPlayersError,
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                      icon: const Icon(Icons.send_rounded),
                      label: Text(l.playSendInvite),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSizes.minTouchTargetKid,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
