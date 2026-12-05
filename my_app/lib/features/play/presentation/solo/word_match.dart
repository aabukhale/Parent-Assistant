import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

/// Word Pairs: read the word, tap its picture. Words follow the app
/// language (en / ar / he).
class WordMatchGame extends SoloGame {
  const WordMatchGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static const rounds = 10;

  /// icon, en, ar, he
  static const words = <(IconData, String, String, String)>[
    (Icons.wb_sunny_rounded, 'sun', 'شمس', 'שמש'),
    (Icons.nightlight_round, 'moon', 'قمر', 'ירח'),
    (Icons.star_rounded, 'star', 'نجمة', 'כוכב'),
    (Icons.park_rounded, 'tree', 'شجرة', 'עץ'),
    (Icons.home_rounded, 'house', 'بيت', 'בית'),
    (Icons.directions_car_rounded, 'car', 'سيارة', 'מכונית'),
    (Icons.sailing_rounded, 'boat', 'قارب', 'סירה'),
    (Icons.pedal_bike_rounded, 'bike', 'درّاجة', 'אופניים'),
    (Icons.local_florist_rounded, 'flower', 'زهرة', 'פרח'),
    (Icons.cake_rounded, 'cake', 'كعكة', 'עוגה'),
    (Icons.menu_book_rounded, 'book', 'كتاب', 'ספר'),
    (Icons.music_note_rounded, 'music', 'موسيقى', 'מוזיקה'),
    (Icons.flight_rounded, 'plane', 'طائرة', 'מטוס'),
    (Icons.train_rounded, 'train', 'قطار', 'רכבת'),
    (Icons.sports_soccer_rounded, 'ball', 'كرة', 'כדור'),
    (Icons.vpn_key_rounded, 'key', 'مفتاح', 'מפתח'),
    (Icons.favorite_rounded, 'heart', 'قلب', 'לב'),
    (Icons.cloud_rounded, 'cloud', 'غيمة', 'ענן'),
    (Icons.ac_unit_rounded, 'snow', 'ثلج', 'שלג'),
    (Icons.umbrella_rounded, 'umbrella', 'مظلّة', 'מטרייה'),
    (Icons.notifications_rounded, 'bell', 'جرس', 'פעמון'),
    (Icons.card_giftcard_rounded, 'gift', 'هديّة', 'מתנה'),
    (Icons.photo_camera_rounded, 'camera', 'كاميرا', 'מצלמה'),
    (Icons.pets_rounded, 'pet', 'حيوان أليف', 'חיית מחמד'),
  ];

  static String word((IconData, String, String, String) w, String lang) =>
      switch (lang) {
        'ar' => w.$3,
        'he' => w.$4,
        _ => w.$2,
      };

  @override
  State<WordMatchGame> createState() => _WordMatchGameState();
}

class _WordMatchGameState extends State<WordMatchGame> {
  late final Random _r = Random(widget.seed);
  late final List<int> _order = [
    for (var i = 0; i < WordMatchGame.words.length; i++) i,
  ]..shuffle(_r);
  int _index = 0;
  int _firstTry = 0;
  bool _missed = false;
  int? _wrong;
  bool _solved = false;
  late List<int> _options = _makeOptions();

  int get _target => _order[_index];

  List<int> _makeOptions() {
    final count = widget.level == 1 ? 3 : (widget.level == 2 ? 4 : 6);
    final set = <int>{_order[_index]};
    while (set.length < count) {
      set.add(_r.nextInt(WordMatchGame.words.length));
    }
    return set.toList()..shuffle(_r);
  }

  Future<void> _pick(int i) async {
    if (_solved) return;
    if (i != _target) {
      setState(() {
        _wrong = i;
        _missed = true;
      });
      return;
    }
    setState(() => _solved = true);
    if (!_missed) _firstTry++;
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    if (_index + 1 >= WordMatchGame.rounds) {
      widget.onFinished(_firstTry * 100 ~/ WordMatchGame.rounds, {
        'first_try': _firstTry,
        'rounds': WordMatchGame.rounds,
      });
      return;
    }
    setState(() {
      _index++;
      _missed = false;
      _wrong = null;
      _solved = false;
      _options = _makeOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final target = WordMatchGame.words[_target];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoundHeader(
          label: l.playRoundOf(_index + 1, WordMatchGame.rounds),
          value: _index / WordMatchGame.rounds,
        ),
        const SizedBox(height: AppSpacing.xxl),
        Text(
          l.playFindPicture,
          style: context.type.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          WordMatchGame.word(target, lang),
          style: context.type.displaySmall,
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            for (final i in _options)
              ChoiceTile(
                size: 96,
                // The picture's own word is spoken, so a screen-reader user
                // can still play by matching words.
                semanticLabel: WordMatchGame.word(WordMatchGame.words[i], lang),
                state: _solved && i == _target
                    ? ChoiceState.correct
                    : i == _wrong
                    ? ChoiceState.wrong
                    : ChoiceState.idle,
                onTap: () => _pick(i),
                child: Icon(
                  WordMatchGame.words[i].$1,
                  size: 52,
                  color: context.mamily.brand.foreground,
                ),
              ),
          ],
        ),
        const Spacer(),
      ],
    );
  }
}
