import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import '../../data/play_models.dart';

typedef MovePlayed = void Function(Map<String, int> move);

Color seatColor(BuildContext context, int? seat) => switch (seat) {
  0 => context.mamily.brand.foreground,
  1 => context.mamily.accent.foreground,
  _ => context.mamily.ink3,
};

/// Board for an engine; only enabled when it's my turn and nothing is sending.
Widget matchBoard(
  BuildContext context,
  GameMatch m, {
  required bool enabled,
  required MovePlayed onMove,
}) => switch (m.engine) {
  'three_in_row' => ThreeInRowBoard(match: m, enabled: enabled, onMove: onMove),
  'dots_boxes' => DotsBoxesBoard(match: m, enabled: enabled, onMove: onMove),
  'pair_duel' => PairDuelBoard(match: m, enabled: enabled, onMove: onMove),
  _ => EmptyView(
    icon: Icons.extension_off_rounded,
    message: context.l10n.playUnknownGame,
  ),
};

class ThreeInRowBoard extends StatelessWidget {
  const ThreeInRowBoard({
    super.key,
    required this.match,
    required this.enabled,
    required this.onMove,
  });
  final GameMatch match;
  final bool enabled;
  final MovePlayed onMove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cells = (match.state['cells'] as List? ?? List.filled(9, null));
    final line = [
      for (final x in (match.state['line'] as List? ?? const []))
        (x as num).toInt(),
    ];
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          for (var i = 0; i < 9; i++)
            Builder(
              builder: (context) {
                final seat = (cells[i] as num?)?.toInt();
                final mark = seat == null
                    ? null
                    : (seat == 0 ? Icons.close_rounded : Icons.circle_outlined);
                final label = seat == null
                    ? l.playSquareEmpty(i + 1)
                    : l.playSquareTaken(
                        i + 1,
                        match.players
                                .where((p) => p.seat == seat)
                                .firstOrNull
                                ?.name ??
                            '',
                      );
                return Semantics(
                  button: seat == null && enabled,
                  label: label,
                  child: Material(
                    color: line.contains(i)
                        ? context.mamily.success.background
                        : context.mamily.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: AppRadii.largeAll,
                      side: BorderSide(
                        color: context.mamily.border,
                        width: AppSizes.borderWidthStrong,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: AppRadii.largeAll,
                      onTap: seat == null && enabled
                          ? () => onMove({'cell': i})
                          : null,
                      child: Center(
                        child: mark == null
                            ? null
                            : Icon(
                                mark,
                                size: 56,
                                color: seatColor(context, seat),
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

/// 4×4 dots; tap a gap to draw a line. Edge ids match the server engine.
class DotsBoxesBoard extends StatelessWidget {
  const DotsBoxesBoard({
    super.key,
    required this.match,
    required this.enabled,
    required this.onMove,
  });
  final GameMatch match;
  final bool enabled;
  final MovePlayed onMove;

  static const n = 3;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final edges = (match.state['edges'] as List? ?? List.filled(24, null));
    final boxes = (match.state['boxes'] as List? ?? List.filled(9, null));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.maxWidth;
            final gap = size / (n + 0.5);
            final pad = gap / 4;
            final hit = gap * 0.36;
            Offset dot(int r, int c) => Offset(pad + c * gap, pad + r * gap);
            final children = <Widget>[];
            // Claimed boxes.
            for (var r = 0; r < n; r++) {
              for (var c = 0; c < n; c++) {
                final owner = (boxes[r * n + c] as num?)?.toInt();
                if (owner == null) continue;
                final o = dot(r, c);
                children.add(
                  Positioned(
                    left: o.dx,
                    top: o.dy,
                    width: gap,
                    height: gap,
                    child: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: seatColor(
                          context,
                          owner,
                        ).withValues(alpha: 0.25),
                        borderRadius: AppRadii.smallAll,
                      ),
                    ),
                  ),
                );
              }
            }
            Widget edge(int id, Offset a, Offset b, bool horizontal) {
              final owner = (edges[id] as num?)?.toInt();
              final rect = horizontal
                  ? Rect.fromLTWH(
                      a.dx + 8,
                      a.dy - hit / 2,
                      b.dx - a.dx - 16,
                      hit,
                    )
                  : Rect.fromLTWH(
                      a.dx - hit / 2,
                      a.dy + 8,
                      hit,
                      b.dy - a.dy - 16,
                    );
              return Positioned.fromRect(
                rect: rect,
                child: Semantics(
                  button: owner == null && enabled,
                  label: owner == null
                      ? l.playLineOpen(id + 1)
                      : l.playLineDrawn(id + 1),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: owner == null && enabled
                        ? () => onMove({'edge': id})
                        : null,
                    child: Center(
                      child: Container(
                        width: horizontal ? double.infinity : 6,
                        height: horizontal ? 6 : double.infinity,
                        decoration: BoxDecoration(
                          color: owner == null
                              ? context.mamily.border.withValues(alpha: 0.5)
                              : seatColor(context, owner),
                          borderRadius: AppRadii.pillAll,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            for (var r = 0; r <= n; r++) {
              for (var c = 0; c < n; c++) {
                children.add(edge(r * n + c, dot(r, c), dot(r, c + 1), true));
              }
            }
            for (var r = 0; r < n; r++) {
              for (var c = 0; c <= n; c++) {
                children.add(
                  edge(12 + r * (n + 1) + c, dot(r, c), dot(r + 1, c), false),
                );
              }
            }
            for (var r = 0; r <= n; r++) {
              for (var c = 0; c <= n; c++) {
                final o = dot(r, c);
                children.add(
                  Positioned(
                    left: o.dx - 7,
                    top: o.dy - 7,
                    width: 14,
                    height: 14,
                    child: ExcludeSemantics(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.mamily.ink,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                );
              }
            }
            return Stack(children: children);
          },
        ),
      ),
    );
  }
}

class PairDuelBoard extends StatelessWidget {
  const PairDuelBoard({
    super.key,
    required this.match,
    required this.enabled,
    required this.onMove,
  });
  final GameMatch match;
  final bool enabled;
  final MovePlayed onMove;

  static const symbols = {
    'sun': Icons.wb_sunny_rounded,
    'moon': Icons.nightlight_round,
    'star': Icons.star_rounded,
    'leaf': Icons.eco_rounded,
    'fish': Icons.set_meal_rounded,
    'bell': Icons.notifications_rounded,
    'kite': Icons.toys_rounded,
    'drum': Icons.music_note_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final faces = (match.state['faces'] as List? ?? List.filled(12, null));
    final matched = (match.state['matched'] as List? ?? List.filled(12, null));
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      mainAxisSpacing: AppSpacing.sm,
      crossAxisSpacing: AppSpacing.sm,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (var i = 0; i < faces.length; i++)
          Builder(
            builder: (context) {
              final face = faces[i] as String?;
              final owner = (matched[i] as num?)?.toInt();
              return Semantics(
                button: face == null && enabled,
                label: face == null
                    ? l.playCardFaceDown(i + 1)
                    : '${l.playCardFaceUp(i + 1)}: $face',
                child: Material(
                  color: owner != null
                      ? seatColor(context, owner).withValues(alpha: 0.2)
                      : face != null
                      ? context.mamily.brand.background
                      : context.mamily.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppRadii.mediumAll,
                    side: BorderSide(
                      color: context.mamily.border,
                      width: AppSizes.borderWidthStrong,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: AppRadii.mediumAll,
                    onTap: face == null && enabled
                        ? () => onMove({'card': i})
                        : null,
                    child: Center(
                      child: Icon(
                        face == null
                            ? Icons.help_outline_rounded
                            : (symbols[face] ?? Icons.star_rounded),
                        size: 36,
                        color: face == null
                            ? context.mamily.ink3
                            : context.mamily.brand.foreground,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
