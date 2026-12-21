import 'dart:collection';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

/// A perfect maze (one path between any two cells) on an n×n grid.
/// walls[cell] bit 0 = north, 1 = east, 2 = south, 3 = west.
class MazeGrid {
  MazeGrid(this.n, this.walls);
  final int n;
  final List<int> walls;

  static const dr = [-1, 0, 1, 0];
  static const dc = [0, 1, 0, -1];

  /// Recursive backtracker (iterative), seeded so a level is reproducible.
  factory MazeGrid.generate(int n, Random r) {
    final walls = List<int>.filled(n * n, 0xF);
    final seen = List<bool>.filled(n * n, false);
    final stack = <int>[0];
    seen[0] = true;
    while (stack.isNotEmpty) {
      final cell = stack.last;
      final row = cell ~/ n, col = cell % n;
      final options = [
        for (var d = 0; d < 4; d++)
          if (row + dr[d] >= 0 &&
              row + dr[d] < n &&
              col + dc[d] >= 0 &&
              col + dc[d] < n &&
              !seen[(row + dr[d]) * n + col + dc[d]])
            d,
      ];
      if (options.isEmpty) {
        stack.removeLast();
        continue;
      }
      final d = options[r.nextInt(options.length)];
      final next = (row + dr[d]) * n + col + dc[d];
      walls[cell] &= ~(1 << d);
      walls[next] &= ~(1 << ((d + 2) % 4));
      seen[next] = true;
      stack.add(next);
    }
    return MazeGrid(n, walls);
  }

  bool open(int cell, int d) => walls[cell] & (1 << d) == 0;

  int? step(int cell, int d) {
    if (!open(cell, d)) return null;
    return (cell ~/ n + dr[d]) * n + cell % n + dc[d];
  }

  /// Fewest steps from the start (0) to the goal (last cell).
  int shortest() {
    final dist = List<int>.filled(n * n, -1)..[0] = 0;
    final q = Queue<int>()..add(0);
    while (q.isNotEmpty) {
      final c = q.removeFirst();
      for (var d = 0; d < 4; d++) {
        final nx = step(c, d);
        if (nx != null && dist[nx] < 0) {
          dist[nx] = dist[c] + 1;
          q.add(nx);
        }
      }
    }
    return dist[n * n - 1];
  }
}

/// Leafy Maze: guide the ladybug to the flower.
class MazeGame extends SoloGame {
  const MazeGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static int sizeFor(int level) => switch (level) {
    1 => 6,
    2 => 8,
    _ => 10,
  };

  static int scoreFor(int steps, int shortest) =>
      (100 - (steps - shortest) * 3).clamp(20, 100);

  @override
  State<MazeGame> createState() => _MazeGameState();
}

class _MazeGameState extends State<MazeGame> {
  late final MazeGrid _maze = MazeGrid.generate(
    MazeGame.sizeFor(widget.level),
    Random(widget.seed),
  );
  int _pos = 0;
  int _steps = 0;
  bool _done = false;
  final _focus = FocusNode();

  void _move(int d) {
    if (_done) return;
    final next = _maze.step(_pos, d);
    if (next == null) {
      HapticFeedback.lightImpact();
      return;
    }
    setState(() {
      _pos = next;
      _steps++;
    });
    if (_pos == _maze.n * _maze.n - 1) {
      _done = true;
      final best = _maze.shortest();
      widget.onFinished(MazeGame.scoreFor(_steps, best), {
        'steps': _steps,
        'shortest': best,
      });
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dirs = [l.playUp, l.playRight, l.playDown, l.playLeft];
    final icons = [
      Icons.arrow_upward_rounded,
      Icons.arrow_forward_rounded,
      Icons.arrow_downward_rounded,
      Icons.arrow_back_rounded,
    ];
    // Arrows follow the screen, not the reading direction: in RTL the
    // "right" button still moves right on the board.
    Widget arrow(int d) => Directionality(
      textDirection: TextDirection.ltr,
      child: IconButton.filledTonal(
        tooltip: dirs[d],
        iconSize: 32,
        constraints: const BoxConstraints(minWidth: 64, minHeight: 64),
        onPressed: () => _move(d),
        icon: Icon(icons[d]),
      ),
    );

    return KeyboardListener(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (e) {
        if (e is! KeyDownEvent) return;
        final d = switch (e.logicalKey) {
          LogicalKeyboardKey.arrowUp => 0,
          LogicalKeyboardKey.arrowRight => 1,
          LogicalKeyboardKey.arrowDown => 2,
          LogicalKeyboardKey.arrowLeft => 3,
          _ => -1,
        };
        if (d >= 0) _move(d);
      },
      child: Column(
        children: [
          RoundHeader(label: l.playSteps(_steps), value: _done ? 1 : 0),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: GestureDetector(
              onPanEnd: (d) {
                final v = d.velocity.pixelsPerSecond;
                if (v.distance < 200) return;
                _move(
                  v.dx.abs() > v.dy.abs()
                      ? (v.dx > 0 ? 1 : 3)
                      : (v.dy > 0 ? 2 : 0),
                );
              },
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Semantics(
                  label: l.playMazeSemantics,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: _MazePainter(
                        _maze,
                        _pos,
                        wall: context.mamily.success.foreground,
                        floor: context.mamily.success.background,
                      ),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final cell = box.maxWidth / _maze.n;
                          Widget at(int i, IconData icon, Color color) =>
                              Positioned(
                                left: (i % _maze.n) * cell,
                                top: (i ~/ _maze.n) * cell,
                                width: cell,
                                height: cell,
                                child: Icon(
                                  icon,
                                  size: cell * 0.7,
                                  color: color,
                                ),
                              );
                          return Stack(
                            children: [
                              at(
                                _maze.n * _maze.n - 1,
                                Icons.local_florist_rounded,
                                context.mamily.accent.foreground,
                              ),
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 120),
                                left: (_pos % _maze.n) * cell,
                                top: (_pos ~/ _maze.n) * cell,
                                width: cell,
                                height: cell,
                                child: Icon(
                                  Icons.bug_report_rounded,
                                  size: cell * 0.7,
                                  color: context.mamily.danger.foreground,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                arrow(0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [arrow(3), const SizedBox(width: 72), arrow(1)],
                ),
                arrow(2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MazePainter extends CustomPainter {
  _MazePainter(this.maze, this.pos, {required this.wall, required this.floor});
  final MazeGrid maze;
  final int pos;
  final Color wall;
  final Color floor;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / maze.n;
    canvas.drawRect(Offset.zero & size, Paint()..color = floor);
    final p = Paint()
      ..color = wall
      ..strokeWidth = max(3, cell * 0.12)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < maze.n * maze.n; i++) {
      final x = (i % maze.n) * cell, y = (i ~/ maze.n) * cell;
      if (!maze.open(i, 0)) {
        canvas.drawLine(Offset(x, y), Offset(x + cell, y), p);
      }
      if (!maze.open(i, 1)) {
        canvas.drawLine(Offset(x + cell, y), Offset(x + cell, y + cell), p);
      }
      if (!maze.open(i, 2)) {
        canvas.drawLine(Offset(x, y + cell), Offset(x + cell, y + cell), p);
      }
      if (!maze.open(i, 3)) {
        canvas.drawLine(Offset(x, y), Offset(x, y + cell), p);
      }
    }
  }

  @override
  bool shouldRepaint(_MazePainter old) => old.pos != pos || old.maze != maze;
}
