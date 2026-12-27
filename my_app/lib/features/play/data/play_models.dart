/// Games tab models (child solo catalog + family matches).
library;

class PlayGame {
  const PlayGame({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.engine,
    required this.together,
    required this.howToPlay,
    this.bestScore,
    this.timesPlayed = 0,
    this.maxScore,
  });

  final String id;
  final String slug;
  final String title;
  final String? description;
  final String engine;
  final bool together;
  final List<String> howToPlay;
  final int? bestScore;
  final int timesPlayed;
  final int? maxScore;

  factory PlayGame.fromJson(Map<String, dynamic> j) => PlayGame(
    id: j['id'] as String,
    slug: j['slug'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String?,
    engine: j['engine'] as String? ?? '',
    together: j['mode'] == 'together',
    howToPlay: [for (final s in (j['how_to_play'] as List? ?? const [])) '$s'],
    bestScore: (j['best_score'] as num?)?.toInt(),
    timesPlayed: (j['times_played'] as num?)?.toInt() ?? 0,
    maxScore: (j['max_score'] as num?)?.toInt(),
  );
}

class PlayPlayer {
  const PlayPlayer({required this.type, required this.id, required this.name});

  final String type; // child | parent
  final String id;
  final String name;

  factory PlayPlayer.fromJson(Map<String, dynamic> j) => PlayPlayer(
    type: j['type'] as String,
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
  );
}

class MatchSeat {
  const MatchSeat({
    required this.seat,
    required this.type,
    required this.name,
    required this.accepted,
    required this.score,
    required this.isMe,
  });

  final int seat;
  final String type;
  final String name;
  final bool accepted;
  final int score;
  final bool isMe;

  factory MatchSeat.fromJson(Map<String, dynamic> j) => MatchSeat(
    seat: (j['seat'] as num).toInt(),
    type: j['type'] as String? ?? 'child',
    name: j['name'] as String? ?? '',
    accepted: j['accepted'] as bool? ?? false,
    score: (j['score'] as num?)?.toInt() ?? 0,
    isMe: j['is_me'] as bool? ?? false,
  );
}

class GameMatch {
  const GameMatch({
    required this.id,
    required this.gameSlug,
    required this.gameTitle,
    required this.engine,
    required this.status,
    required this.version,
    required this.turnSeat,
    required this.mySeat,
    required this.myTurn,
    required this.needsMyAnswer,
    required this.winnerSeat,
    required this.isDraw,
    required this.endReason,
    required this.players,
    required this.state,
  });

  final String id;
  final String gameSlug;
  final String gameTitle;
  final String engine;

  /// invited | active | finished | declined | cancelled
  final String status;
  final int version;
  final int? turnSeat;
  final int? mySeat;
  final bool myTurn;
  final bool needsMyAnswer;
  final int? winnerSeat;
  final bool isDraw;
  final String? endReason;
  final List<MatchSeat> players;
  final Map<String, dynamic> state;

  bool get isOpen => status == 'invited' || status == 'active';
  bool get isOver => !isOpen;
  bool get iWon =>
      status == 'finished' && winnerSeat != null && winnerSeat == mySeat;

  MatchSeat? get me => players.where((p) => p.isMe).firstOrNull;
  MatchSeat? get opponent => players.where((p) => !p.isMe).firstOrNull;

  factory GameMatch.fromJson(Map<String, dynamic> j) {
    final game = (j['game'] as Map? ?? const {}).cast<String, dynamic>();
    return GameMatch(
      id: j['id'] as String,
      gameSlug: game['slug'] as String? ?? '',
      gameTitle: game['title'] as String? ?? '',
      engine: game['engine'] as String? ?? '',
      status: j['status'] as String? ?? 'invited',
      version: (j['version'] as num?)?.toInt() ?? 1,
      turnSeat: (j['turn_seat'] as num?)?.toInt(),
      mySeat: (j['my_seat'] as num?)?.toInt(),
      myTurn: j['my_turn'] as bool? ?? false,
      needsMyAnswer: j['needs_my_answer'] as bool? ?? false,
      winnerSeat: (j['winner_seat'] as num?)?.toInt(),
      isDraw: j['is_draw'] as bool? ?? false,
      endReason: j['end_reason'] as String?,
      players: [
        for (final p in (j['players'] as List? ?? const []).whereType<Map>())
          MatchSeat.fromJson(p.cast<String, dynamic>()),
      ],
      state: (j['state'] as Map? ?? const {}).cast<String, dynamic>(),
    );
  }
}

class MatchList {
  const MatchList({required this.open, required this.recent});
  final List<GameMatch> open;
  final List<GameMatch> recent;

  factory MatchList.fromJson(Map<String, dynamic> j) => MatchList(
    open: [
      for (final m in (j['open'] as List? ?? const []).whereType<Map>())
        GameMatch.fromJson(m.cast<String, dynamic>()),
    ],
    recent: [
      for (final m in (j['recent'] as List? ?? const []).whereType<Map>())
        GameMatch.fromJson(m.cast<String, dynamic>()),
    ],
  );
}
