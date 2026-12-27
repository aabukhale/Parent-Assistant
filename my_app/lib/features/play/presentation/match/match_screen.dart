import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import '../../application/play_providers.dart';
import '../../data/play_models.dart';
import 'match_boards.dart';

/// One family match, on this player's own phone. The board is always the
/// server's; taps only send a move for the version on screen.
class MatchScreen extends ConsumerWidget {
  const MatchScreen({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final view = ref.watch(matchControllerProvider(matchId));
    final ctrl = ref.read(matchControllerProvider(matchId).notifier);
    final m = view.match;

    return Scaffold(
      appBar: AppBar(title: Text(m?.gameTitle ?? l.playTogether)),
      body: SafeArea(
        child: AppContentFrame(
          maxWidth: 560,
          child: m == null
              ? (view.error != null
                    ? ErrorRetryView(error: view.error!, onRetry: ctrl.refresh)
                    : const LoadingView())
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    _Scores(match: m),
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _status(context, m),
                        style: context.type.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    if (view.notice != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      NoticeBanner(
                        message: view.notice!,
                        tone: AppTone.warning,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AbsorbPointer(
                      absorbing: view.sending,
                      child: Opacity(
                        opacity: m.status == 'invited' ? 0.5 : 1,
                        child: matchBoard(
                          context,
                          m,
                          enabled: m.myTurn && !view.sending,
                          onMove: ctrl.play,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ..._actions(context, m, ctrl, view.sending),
                  ],
                ),
        ),
      ),
    );
  }

  String _status(BuildContext context, GameMatch m) {
    final l = context.l10n;
    final other = m.opponent?.name ?? '';
    return switch (m.status) {
      'invited' when m.needsMyAnswer => l.playInvitedYou(other),
      'invited' => l.playWaitingToAccept(other),
      'active' when m.myTurn => l.playYourTurn,
      'active' => l.playTheirTurn(other),
      'finished' when m.isDraw => l.playDraw,
      'finished' when m.endReason == 'left' && m.iWon => l.playOtherLeft(other),
      'finished' when m.iWon => l.playYouWon,
      'finished' => l.playTheyWon(other),
      'declined' => l.playDeclined,
      _ => l.playCancelled,
    };
  }

  List<Widget> _actions(
    BuildContext context,
    GameMatch m,
    MatchController ctrl,
    bool sending,
  ) {
    final l = context.l10n;
    final nav = Navigator.of(context);
    if (m.status == 'invited' && m.needsMyAnswer) {
      return [
        FilledButton.icon(
          onPressed: sending ? null : () => ctrl.act('accept'),
          icon: const Icon(Icons.check_rounded),
          label: Text(l.playAccept),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: sending ? null : () => ctrl.act('decline'),
          child: Text(l.playNotNow),
        ),
      ];
    }
    if (m.status == 'invited') {
      return [
        OutlinedButton(
          onPressed: sending ? null : () => ctrl.act('decline'),
          child: Text(l.playCancelInvite),
        ),
      ];
    }
    if (m.status == 'active') {
      return [
        TextButton(
          onPressed: sending
              ? null
              : () async {
                  final ok = await confirmAction(
                    context,
                    title: l.playLeaveTitle,
                    body: l.playLeaveBody,
                    confirmLabel: l.playLeave,
                  );
                  if (ok) await ctrl.act('resign');
                },
          child: Text(l.playLeave),
        ),
      ];
    }
    return [
      FilledButton.icon(
        onPressed: sending
            ? null
            : () async {
                final next = await ctrl.act('rematch');
                if (next != null && context.mounted) {
                  await nav.pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => MatchScreen(matchId: next.id),
                    ),
                  );
                }
              },
        icon: const Icon(Icons.replay_rounded),
        label: Text(l.playRematch),
      ),
      const SizedBox(height: AppSpacing.sm),
      OutlinedButton(
        onPressed: () => nav.maybePop(),
        child: Text(l.playBackToGames),
      ),
    ];
  }
}

class _Scores extends StatelessWidget {
  const _Scores({required this.match});
  final GameMatch match;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final showScore = match.engine != 'three_in_row';
    return Row(
      children: [
        for (final p in match.players)
          Expanded(
            child: AppCard(
              color: match.turnSeat == p.seat && match.status == 'active'
                  ? context.mamily.brand.background
                  : null,
              child: Column(
                children: [
                  Icon(
                    match.engine == 'three_in_row'
                        ? (p.seat == 0
                              ? Icons.close_rounded
                              : Icons.circle_outlined)
                        : Icons.person_rounded,
                    color: seatColor(context, p.seat),
                  ),
                  Text(
                    p.isMe ? l.playYou : p.name,
                    style: context.type.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (showScore)
                    Text('${p.score}', style: context.type.headlineSmall),
                  if (!p.accepted)
                    Text(l.playInvited, style: context.type.labelSmall),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
