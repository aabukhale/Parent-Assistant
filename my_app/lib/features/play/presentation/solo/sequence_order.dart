import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/design_system.dart';
import '../../../../core/localization/l10n.dart';
import 'solo_common.dart';

/// Story Steps: put the steps of an everyday story in order.
class SequenceOrderGame extends SoloGame {
  const SequenceOrderGame({
    super.key,
    required super.level,
    required super.seed,
    required super.onFinished,
  });

  static const rounds = 5;

  /// Each story: steps in the right order, per language.
  static const stories = <String, List<List<String>>>{
    'en': [
      [
        'Dig a small hole',
        'Put the seed in',
        'Cover it with soil',
        'Water it',
        'Watch it grow',
      ],
      [
        'Put toothpaste on the brush',
        'Brush your teeth',
        'Rinse your mouth',
        'Rinse the brush',
      ],
      [
        'Get two slices of bread',
        'Spread the cheese',
        'Put the slices together',
        'Eat your sandwich',
      ],
      [
        'Put on pyjamas',
        'Brush your teeth',
        'Read a story',
        'Turn off the light',
        'Go to sleep',
      ],
      [
        'Turn on the tap',
        'Wet your hands',
        'Rub with soap',
        'Rinse the soap off',
        'Dry your hands',
      ],
      [
        'Mix flour and eggs',
        'Pour into the tin',
        'Bake in the oven',
        'Let it cool',
        'Share the cake',
      ],
      ['Put on socks', 'Put on shoes', 'Tie the laces', 'Go outside'],
    ],
    'ar': [
      [
        'احفر حفرة صغيرة',
        'ضع البذرة',
        'غطّها بالتراب',
        'اسقِها بالماء',
        'شاهدها تنمو',
      ],
      ['ضع المعجون على الفرشاة', 'نظّف أسنانك', 'اشطف فمك', 'اشطف الفرشاة'],
      ['خذ شريحتي خبز', 'ادهن الجبنة', 'ضع الشريحتين معًا', 'كُل الشطيرة'],
      ['البس ملابس النوم', 'نظّف أسنانك', 'اقرأ قصة', 'أطفئ الضوء', 'نَم'],
      [
        'افتح الصنبور',
        'بلّل يديك',
        'افرك بالصابون',
        'اشطف الصابون',
        'جفّف يديك',
      ],
      [
        'اخلط الطحين والبيض',
        'اسكب في القالب',
        'اخبز في الفرن',
        'اتركها تبرد',
        'شارك الكعكة',
      ],
      ['البس الجوارب', 'البس الحذاء', 'اربط الأربطة', 'اخرج'],
    ],
    'he': [
      [
        'חופרים גומה קטנה',
        'שמים את הזרע',
        'מכסים באדמה',
        'משקים במים',
        'מסתכלים איך זה גדל',
      ],
      [
        'שמים משחה על המברשת',
        'מצחצחים שיניים',
        'שוטפים את הפה',
        'שוטפים את המברשת',
      ],
      [
        'לוקחים שתי פרוסות לחם',
        'מורחים גבינה',
        'מחברים את הפרוסות',
        'אוכלים את הכריך',
      ],
      [
        'לובשים פיג׳מה',
        'מצחצחים שיניים',
        'קוראים סיפור',
        'מכבים את האור',
        'הולכים לישון',
      ],
      [
        'פותחים את הברז',
        'מרטיבים ידיים',
        'משפשפים בסבון',
        'שוטפים את הסבון',
        'מנגבים ידיים',
      ],
      [
        'מערבבים קמח וביצים',
        'שופכים לתבנית',
        'אופים בתנור',
        'מחכים שיתקרר',
        'מחלקים את העוגה',
      ],
      ['גרביים', 'נעליים', 'קושרים שרוכים', 'יוצאים החוצה'],
    ],
  };

  @override
  State<SequenceOrderGame> createState() => _SequenceOrderGameState();
}

class _SequenceOrderGameState extends State<SequenceOrderGame> {
  late final Random _r = Random(widget.seed);
  late final List<int> _storyOrder = [
    for (var i = 0; i < SequenceOrderGame.stories['en']!.length; i++) i,
  ]..shuffle(_r);
  int _index = 0;
  int _firstTry = 0;
  bool _missed = false;
  late List<int> _shuffled;
  final List<int> _placed = [];
  bool? _verdict;

  List<String> _steps(String lang) {
    final all =
        SequenceOrderGame.stories[lang] ?? SequenceOrderGame.stories['en']!;
    final story = all[_storyOrder[_index]];
    // Easy: first 3 steps; medium: 4; hard: all.
    final n = widget.level == 1 ? 3 : (widget.level == 2 ? 4 : story.length);
    return story.take(min(n, story.length)).toList();
  }

  void _deal(int count) {
    do {
      _shuffled = [for (var i = 0; i < count; i++) i]..shuffle(_r);
    } while (count > 1 && _isSorted(_shuffled));
    _placed.clear();
    _verdict = null;
  }

  bool _isSorted(List<int> l) {
    for (var i = 1; i < l.length; i++) {
      if (l[i - 1] > l[i]) return false;
    }
    return true;
  }

  bool _dealt = false;

  Future<void> _check(int count) async {
    final ok = _isSorted(_placed) && _placed.length == count;
    setState(() => _verdict = ok);
    if (!ok) {
      _missed = true;
      return;
    }
    if (!_missed) _firstTry++;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    if (_index + 1 >= SequenceOrderGame.rounds) {
      widget.onFinished(_firstTry * 100 ~/ SequenceOrderGame.rounds, {
        'first_try': _firstTry,
        'rounds': SequenceOrderGame.rounds,
      });
      return;
    }
    setState(() {
      _index++;
      _missed = false;
      _dealt = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final steps = _steps(Localizations.localeOf(context).languageCode);
    if (!_dealt) {
      _deal(steps.length);
      _dealt = true;
    }
    final c = context.mamily;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoundHeader(
          label: l.playRoundOf(_index + 1, SequenceOrderGame.rounds),
          value: _index / SequenceOrderGame.rounds,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          l.playTapInOrder,
          style: context.type.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: ListView(
            children: [
              for (var k = 0; k < _placed.length; k++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AppListTile(
                    leading: CircleAvatar(child: Text('${k + 1}')),
                    title: steps[_placed[k]],
                    trailing: Icon(
                      Icons.undo_rounded,
                      color: c.ink3,
                      semanticLabel: l.playTakeBack,
                    ),
                    onTap: _verdict == true
                        ? null
                        : () => setState(() {
                            _placed.removeRange(k, _placed.length);
                            _verdict = null;
                          }),
                  ),
                ),
              if (_placed.isNotEmpty) const Divider(),
              for (final i in _shuffled)
                if (!_placed.contains(i))
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppListTile(
                      leading: Icon(
                        Icons.radio_button_unchecked_rounded,
                        color: c.brand.foreground,
                      ),
                      title: steps[i],
                      onTap: () => setState(() {
                        _placed.add(i);
                        _verdict = null;
                      }),
                    ),
                  ),
            ],
          ),
        ),
        if (_verdict == false)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: NoticeBanner(message: l.playNotQuite, tone: AppTone.warning),
          ),
        FilledButton.icon(
          onPressed: _placed.length == steps.length && _verdict != true
              ? () => _check(steps.length)
              : null,
          icon: const Icon(Icons.check_rounded),
          label: Text(l.playCheckOrder),
        ),
      ],
    );
  }
}
