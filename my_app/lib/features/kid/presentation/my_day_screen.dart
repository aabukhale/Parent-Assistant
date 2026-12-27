import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../../auth/application/auth_controller.dart';
import '../../safety/application/kid_safety_providers.dart';
import '../../safety/presentation/kid_help_screen.dart';
import '../../safety/presentation/kid_safety_widgets.dart';
import '../application/kid_providers.dart';
import '../data/kid_models.dart';
import 'kid_requests_screen.dart';
import 'kid_widgets.dart';
import 'mood_sheet.dart';
import 'routine_run_screen.dart';
import 'task_sheet.dart';

/// "Today": one obvious next step, what is paused and why, today's plan, and
/// what the child is working towards. Every item is real data for this child.
class MyDayScreen extends ConsumerWidget {
  const MyDayScreen({
    super.key,
    this.onOpenRewards,
    this.onOpenTogether,
    this.onOpenScreenTime,
    this.onOpenProfile,
    this.onOpenDiscover,
  });

  final VoidCallback? onOpenRewards;
  final VoidCallback? onOpenTogether;
  final VoidCallback? onOpenScreenTime;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenDiscover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(kidMyDayProvider);
    final session = ref.watch(childSessionProvider);
    final journey = ref.watch(kidJourneyProvider).valueOrNull;
    Future<void> refresh() async {
      ref
        ..invalidate(kidMyDayProvider)
        ..invalidate(kidScreenTimeProvider)
        ..invalidate(kidJourneyProvider)
        ..invalidate(kidActivitiesProvider);
    }

    return ColoredBox(
      // Match the soft lavender page background used by the parent home.
      color: const Color(0xFFF8F5FF),
      child: SafeArea(
        bottom: false,
        child: AppContentFrame(
          maxWidth: 720,
          child: async.when(
            skipLoadingOnRefresh: true,
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(error: e, onRetry: refresh),
            data: (fresh) => RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  0,
                  0,
                  0,
                  AppSpacing.xxxl + 100,
                ),
                children: [
                  _Header(
                    day: fresh.value,
                    name: session?.name ?? '',
                    avatarKey: session?.avatarKey,
                    avatarColor: session?.avatarColor,
                    seed: session?.childId,
                    onOpenProfile: onOpenProfile,
                  ),
                  if (fresh.fromCache) ...[
                    const SizedBox(height: AppSpacing.sm),
                    FreshnessLine(fetchedAt: fresh.fetchedAt, fromCache: true),
                  ],
                  if (journey != null && journey.isLive) ...[
                    JourneyBanner(journey: journey),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: KidSectionTitle(context.l10n.kidTodayPlan),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _NextStepCard(day: fresh.value),
                  ),
                  if (fresh.value.timeline.isNotEmpty) ...[
                    for (final item in fresh.value.timeline) ...[
                      _TimelineTile(item: item),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                  if (onOpenDiscover != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: TextButton.icon(
                          onPressed: onOpenDiscover,
                          icon: const Icon(Icons.auto_awesome_rounded),
                          label: Text(context.l10n.kidRoutineChallenges),
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  _ScreenTimeStatus(onOpenDetails: onOpenScreenTime),
                  if (fresh.value.newEncouragements.isNotEmpty) ...[
                    KidSectionTitle(context.l10n.kidMessages),
                    for (final e in fresh.value.newEncouragements)
                      _MessageCard(e: e, onOpen: onOpenTogether),
                  ],
                  if (!fresh.value.checkedInToday) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: _MoodPrompt(),
                    ),
                  ],
                  if (fresh.value.rewardGoal != null) ...[
                    KidSectionTitle(context.l10n.kidSavingFor),
                    _GoalCard(
                      goal: fresh.value.rewardGoal!,
                      balance: fresh.value.pointsBalance,
                      onTap: onOpenRewards,
                    ),
                  ],
                  if (fresh.value.goals.isNotEmpty) ...[
                    KidSectionTitle(context.l10n.kidMyGoals),
                    for (final g in fresh.value.goals)
                      _LearningGoalRow(goal: g),
                  ],
                  KidSectionTitle(context.l10n.kidActivitiesTitle),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: KidActivitiesSection(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.day,
    required this.name,
    this.avatarKey,
    this.avatarColor,
    this.seed,
    this.onOpenProfile,
  });

  final MyDay day;
  final String name;
  final String? avatarKey;
  final String? avatarColor;
  final String? seed;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final greeting = switch (day.greeting) {
      'afternoon' => l.kidGreetingAfternoon(name),
      'evening' => l.kidGreetingEvening(name),
      _ => l.kidGreetingMorning(name),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Reference proportions, measured in logical pixels rather than the
        // desktop screenshot's enlarged emulator pixels.
        final heroHeight = (width * .63).clamp(225.0, 310.0);
        final narrow = width < 375;
        return SizedBox(
          width: width,
          height: heroHeight,
          child: ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(34),
              topRight: Radius.circular(34),
            ),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFD6C2F5),
                          Color(0xFFF0E4FA),
                          Color(0xFFE2D3FA),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(painter: _HeroWavePainter()),
                ),
                // Place the mascot below the greeting; crop the lower body.
                Positioned(
                  left: -width * .065,
                  bottom: -heroHeight * .35,
                  width: width * .65,
                  height: heroHeight * 1.13,
                  child: const _KidMascot(),
                ),
                Positioned(top: 12, left: 14, child: _HelpButton()),
                Positioned(
                  top: 12,
                  right: 14,
                  child: GestureDetector(
                    onTap: onOpenProfile,
                    child: ChildAvatar(
                      name: name,
                      avatarKey: avatarKey,
                      colorHex: avatarColor,
                      seed: seed,
                      size: narrow ? 50 : 57,
                    ),
                  ),
                ),
                Positioned(
                  top: heroHeight * .24,
                  left: width * .47,
                  child: const Icon(
                    Icons.star_rounded,
                    size: 31,
                    color: Color(0xFFFFCC33),
                    shadows: [Shadow(color: Color(0x33AC7D25), blurRadius: 7)],
                  ),
                ),
                Positioned(
                  top: heroHeight * .39,
                  left: width * .48,
                  right: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 38,
                        width: double.infinity,
                        child: FittedBox(
                          alignment: Alignment.centerRight,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            greeting,
                            maxLines: 1,
                            softWrap: false,
                            textDirection: Directionality.of(context),
                            style: const TextStyle(
                              fontSize: 25,
                              height: 1.0,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF30206C),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF2E9FF),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(color: const Color(0xFFC8A8F7)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x337D58B5),
                                blurRadius: 11,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Row(
                            // Explicit LTR: number on the left, star on the right,
                            // regardless of Arabic/Hebrew locale.
                            textDirection: TextDirection.ltr,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${day.pointsBalance}',
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF62439C),
                                ),
                              ),
                              const SizedBox(width: 9),
                              const Icon(
                                Icons.star_rounded,
                                color: Color(0xFFFFCC33),
                                size: 27,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final top = Path()
      ..moveTo(0, size.height * .16)
      ..cubicTo(
        size.width * .25,
        -size.height * .03,
        size.width * .50,
        size.height * .18,
        size.width * .72,
        size.height * .17,
      )
      ..cubicTo(
        size.width * .85,
        size.height * .16,
        size.width * .90,
        size.height * .05,
        size.width,
        size.height * .10,
      )
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0x66FFFFFF));

    final farHills = Path()
      ..moveTo(0, size.height * .91)
      ..cubicTo(
        size.width * .16,
        size.height * .85,
        size.width * .30,
        size.height * .96,
        size.width * .45,
        size.height * .93,
      )
      ..cubicTo(
        size.width * .59,
        size.height * .79,
        size.width * .70,
        size.height * .86,
        size.width * .82,
        size.height * .91,
      )
      ..quadraticBezierTo(
        size.width * .92,
        size.height * .86,
        size.width,
        size.height * .79,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(farHills, Paint()..color = const Color(0x66B9A3F5));
    final nearHills = Path()
      ..moveTo(0, size.height * .96)
      ..quadraticBezierTo(
        size.width * .27,
        size.height * .91,
        size.width * .53,
        size.height * .97,
      )
      ..quadraticBezierTo(
        size.width * .75,
        size.height * .84,
        size.width,
        size.height * .97,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(nearHills, Paint()..color = const Color(0x55A98DF4));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A real frame-by-frame wave: the paw and face move independently.
/// Tap to replay the greeting without changing any parent/child API logic.
class _KidMascot extends StatefulWidget {
  const _KidMascot();

  @override
  State<_KidMascot> createState() => _KidMascotState();
}

class _KidMascotState extends State<_KidMascot> {
  int _playCount = 0;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: 'Friendly bear waving hello',
      child: GestureDetector(
        onTap: () {
          if (!reduceMotion) setState(() => _playCount++);
        },
        child: Image.asset(
          reduceMotion
              ? 'assets/images/kid_bear_3d.png'
              : 'assets/images/kid_bear_wave.gif',
          key: ValueKey(_playCount),
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.contain,
          gaplessPlayback: false,
          errorBuilder: (context, error, stackTrace) =>
              const Text('🐻', style: TextStyle(fontSize: 72)),
        ),
      ),
    );
  }
}

class _NextStepCard extends ConsumerWidget {
  const _NextStepCard({required this.day});

  final MyDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.mamily;
    final next = day.nextItem;

    if (next == null) {
      final allDone = day.timeline.isNotEmpty;
      return _KidPastelPanel(
        colors: allDone
            ? const [Color(0xFFE4F8E9), Color(0xFFF2FFF4)]
            : const [Color(0xFFE9DCFF), Color(0xFFF8F3FF)],
        child: Row(
          children: [
            IconTile(
              icon: allDone
                  ? Icons.emoji_events_rounded
                  : Icons.wb_sunny_rounded,
              size: 56,
              fill: c.surface,
              color: allDone ? c.success.foreground : c.brand.foreground,
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                allDone ? l.kidAllDone : l.kidNothingToday,
                style: context.type.titleMedium?.copyWith(
                  color: const Color(0xFF30206C),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final routine = next.routine;
    final task = next.task;
    final icon = routine != null
        ? routineIcon(routine.kind)
        : taskIcon(task?.iconKey ?? task?.category);
    final subtitle = routine != null
        ? l.kidRoutineStepsLeft(routine.steps.length - routine.doneCount)
        : task != null && task.points > 0
        ? l.kidPoints(task.points)
        : null;
    final label = routine != null
        ? (next.state == 'in_progress'
              ? l.kidContinueRoutine
              : l.kidStartRoutine)
        : (next.state == 'rejected' ? l.kidTryAgain : l.kidIDidIt);

    void open() {
      if (routine != null) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RoutineRunScreen(routineId: routine.id),
          ),
        );
      } else if (task != null && task.canSubmit) {
        submitKidTask(context, ref, task);
      } else if (task != null) {
        showKidTaskSheet(context, task);
      }
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: AppRadii.xlAll,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [c.warning.background, c.brand.background],
        ),
        border: Border.all(color: c.warning.border, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x228F76B7),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.kidNextStep,
            style: context.type.labelLarge?.copyWith(color: c.brand.foreground),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              IconTile(icon: icon, size: 64, fill: c.surface),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(next.title, style: context.type.headlineSmall),
                    if (subtitle != null || next.time != null)
                      Text(
                        [?next.time, ?subtitle].join(' · '),
                        style: context.type.bodyLarge?.copyWith(color: c.ink2),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (routine != null && routine.doneCount > 0) ...[
            const SizedBox(height: AppSpacing.md),
            ProgressBar(
              value: routine.progress,
              color: c.success.foreground,
              semanticsLabel: routine.title,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: open,
              icon: Icon(
                routine != null
                    ? Icons.play_arrow_rounded
                    : Icons.check_rounded,
              ),
              label: Text(label),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({required this.item});

  final TimelineItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.mamily;
    final l = context.l10n;
    final routine = item.routine;
    final task = item.task;
    final event = item.event;
    final icon = routine != null
        ? routineIcon(routine.kind)
        : event != null
        ? Icons.event_rounded
        : taskIcon(task?.iconKey ?? task?.category);

    VoidCallback? onTap;
    if (routine != null) {
      onTap = () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RoutineRunScreen(routineId: routine.id),
        ),
      );
    } else if (task != null) {
      onTap = () => showKidTaskSheet(context, task);
    }

    return KidCard(
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              item.time ?? '—',
              style: context.type.labelLarge?.copyWith(color: c.ink2),
              textAlign: TextAlign.center,
            ),
          ),
          IconTile(icon: icon, size: 48),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: context.type.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                if (routine != null && routine.steps.isNotEmpty) ...[
                  ProgressBar(
                    value: routine.progress,
                    height: 8,
                    color: c.success.foreground,
                    semanticsLabel: item.title,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    KidStateBadge(state: item.state),
                    if (task != null && task.points > 0)
                      Text(
                        l.kidPointsValue(task.points),
                        style: context.type.labelLarge?.copyWith(
                          color: const Color(0xFF9064CF),
                        ),
                      ),
                    if (event?['location'] case final String loc
                        when loc.isNotEmpty)
                      Text(
                        loc,
                        style: context.type.bodySmall?.copyWith(color: c.ink2),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null) Icon(Icons.chevron_right_rounded, color: c.ink3),
        ],
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, required this.balance, this.onTap});

  final RewardGoal goal;
  final int balance;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.mamily;
    final l = context.l10n;
    return _KidPastelPanel(
      colors: const [Color(0xFFE8D9FF), Color(0xFFF7F0FF)],
      onTap: onTap,
      child: Row(
        children: [
          ProgressRing(
            value: goal.progress,
            size: 72,
            color: const Color(0xFF9064CF),
            semanticsLabel: goal.title,
            center: Icon(
              Icons.card_giftcard_rounded,
              size: 30,
              color: const Color(0xFF9064CF),
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(goal.title, style: context.type.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l.kidPointsToGo(goal.pointsNeeded),
                  style: context.type.bodyLarge?.copyWith(
                    color: goal.pointsNeeded == 0
                        ? c.success.foreground
                        : c.ink2,
                  ),
                ),
                Text(
                  l.kidPointsOf(balance, goal.pointsCost),
                  style: context.type.bodySmall?.copyWith(color: c.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoodPrompt extends StatelessWidget {
  const _MoodPrompt();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return _KidPastelPanel(
      colors: const [Color(0xFFE5DCFF), Color(0xFFF2E9FF)],
      inset: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.kidHowFeel,
            textAlign: TextAlign.right,
            style: context.type.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF30206C),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) {
              const gap = 8.0;
              final tileWidth = ((box.maxWidth - gap * 3) / 4).clamp(
                62.0,
                105.0,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < moods.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      Semantics(
                        button: true,
                        label: moodLabel(l, moods[i]),
                        excludeSemantics: true,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () =>
                                showMoodSheet(context, initialMood: moods[i]),
                            borderRadius: BorderRadius.circular(26),
                            child: Container(
                              width: tileWidth,
                              height: 108,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 3,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xEFFFFFFF),
                                borderRadius: BorderRadius.circular(26),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x22796BAA),
                                    blurRadius: 11,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (i == 2)
                                    const SizedBox(
                                      width: 61,
                                      height: 61,
                                      child: Center(
                                        child: Text('😐', style: TextStyle(fontSize: 46)),
                                      ),
                                    )
                                  else if (i < 4)
                                    Image.asset(
                                      'assets/images/mood_3d_$i.png',
                                      width: 61,
                                      height: 61,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) => Text(
                                            const ['😄', '😊', '😐', '😴'][i],
                                            style: const TextStyle(
                                              fontSize: 46,
                                            ),
                                          ),
                                    )
                                  else
                                    Text(
                                      const [
                                        '😄',
                                        '😊',
                                        '😐',
                                        '😴',
                                        '😢',
                                        '😠',
                                      ][i % 6],
                                      style: const TextStyle(fontSize: 46),
                                    ),
                                  const SizedBox(height: 5),
                                  Text(
                                    moodLabel(l, moods[i]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: context.type.labelMedium?.copyWith(
                                      color: const Color(0xFF30206C),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends ConsumerWidget {
  const _MessageCard({required this.e, this.onOpen});

  final Encouragement e;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.mamily;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: _KidPastelPanel(
        colors: const [Color(0xFFEAE4FF), Color(0xFFF8F2FF)],
        onTap: () {
          ref.read(kidActionsProvider).markSeen(e.id);
          onOpen?.call();
        },
        child: Row(
          children: [
            IconTile(
              icon: badgeIcon(e.badgeKey),
              size: 52,
              fill: c.surface,
              color: c.sleep.foreground,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (e.senderName != null)
                    Text(
                      e.senderName!,
                      style: context.type.labelLarge?.copyWith(
                        color: c.sleep.foreground,
                      ),
                    ),
                  Text(e.message, style: context.type.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LearningGoalRow extends StatelessWidget {
  const _LearningGoalRow({required this.goal});

  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) {
    final progress = (goal['progress'] as num?)?.toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: _KidPastelPanel(
        colors: const [Color(0xFFE6F5FF), Color(0xFFF1F7FF)],
        child: Row(
          children: [
            const IconTile(icon: Icons.flag_rounded, size: 44),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal['title'] as String? ?? '',
                    style: context.type.titleSmall,
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    ProgressBar(
                      value: progress,
                      height: 8,
                      semanticsLabel: goal['title'] as String?,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Labelled "Help" button in the Today header. Opens the help page; sending
/// an alert there needs a deliberate press-and-hold.
class _HelpButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final label = locale == 'ar'
        ? 'مساعدة SOS'
        : locale == 'he'
        ? 'עזרה SOS'
        : 'SOS ${context.l10n.kidHelp}';

    return Material(
      color: const Color(0xFFFFF4F1),
      elevation: 5,
      shadowColor: const Color(0x668D5D71),
      shape: StadiumBorder(
        side: const BorderSide(color: Color(0xFFFF776F), width: 1.1),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const KidHelpScreen())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: [
              const Text('🚨', style: TextStyle(fontSize: 25)),
              const SizedBox(width: 9),
              Text(
                label,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFD02B25),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What screen-time situation the child is in, said calmly, with the one
/// thing they can do about it. Never claims enforcement this phone hasn't
/// confirmed: without it, the limit is described as the family's plan.
class _ScreenTimeStatus extends ConsumerWidget {
  const _ScreenTimeStatus({this.onOpenDetails});

  final VoidCallback? onOpenDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.mamily;
    final st = ref.watch(kidScreenTimeProvider).valueOrNull?.value;
    if (st == null && onOpenDetails == null) return const SizedBox.shrink();

    String hhmm(DateTime t) =>
        MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay.fromDateTime(t),
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        );

    final pending = st?.pending;
    final limit = st?.limitMinutes;
    final remaining = st?.remainingMinutes;
    final String? headline;
    final IconData icon;
    var tone = c.info;
    var paused = false;
    if (st != null && st.restrictionKind == 'restrict_now') {
      paused = true;
      headline = st.restrictionUntil == null
          ? l.kidPausedNow
          : l.kidPausedUntil(hhmm(st.restrictionUntil!));
      icon = Icons.pause_circle_rounded;
    } else if (st != null &&
        st.restrictionKind == 'schedule' &&
        st.restrictionUntil != null) {
      paused = true;
      headline = l.kidPausedNamed(
        st.restrictionName ?? '',
        hhmm(st.restrictionUntil!),
      );
      icon = Icons.bedtime_rounded;
    } else if (remaining != null && limit != null) {
      final left = remaining;
      headline = left > 0 ? l.kidTimeLeft(left) : l.kidTimeUsedUp;
      icon = Icons.timer_rounded;
      if (left == 0) tone = c.warning;
    } else if (limit != null) {
      headline = l.kidTimeAgreement(limit);
      icon = Icons.timer_rounded;
    } else {
      headline = null;
      icon = Icons.timer_rounded;
    }
    // Keep the extra-time request action visible even without a screen-time limit.

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: _KidPastelPanel(
        inset: 14,
        colors: paused
            ? const [Color(0xFFEAE3FF), Color(0xFFF7F1FF)]
            : const [Color(0xFFF0E9FF), Color(0xFFF8F2FF)],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.stTitle, style: context.type.titleMedium),
            if (headline != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Icon(
                    icon,
                    size: 32,
                    color: paused ? c.sleep.foreground : tone.foreground,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(headline, style: context.type.titleMedium),
                  ),
                ],
              ),
            ],
            if (paused) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(l.kidPausedStillOk, style: context.type.bodyMedium),
            ],
            if (!paused && limit != null && limit > 0 && remaining != null) ...[
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(
                value: (1 - remaining / limit).clamp(0.0, 1.0).toDouble(),
                semanticsLabel: l.stTitle,
                semanticsValue: headline,
              ),
            ],
            if (st != null) const SizedBox(height: AppSpacing.md),
            if (pending != null)
              Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, color: c.ink2),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${l.kidWaitingParent} ${l.kidMinutes(pending.minutes)}',
                      style: context.type.bodyLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => ref
                        .read(kidActionsProvider)
                        .cancelScreenTime(pending.id),
                    child: Text(l.kidWithdraw),
                  ),
                ],
              )
            else if (st != null)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: Color(0xFF352173), width: 1.4),
                  shape: const StadiumBorder(),
                  foregroundColor: const Color(0xFF30206C),
                ),
                onPressed: () => askForMoreTime(context, ref),
                icon: const Icon(Icons.more_time_rounded),
                label: Text(l.kidAskMoreTime),
              ),
            if (onOpenDetails != null)
              TextButton.icon(
                onPressed: onOpenDetails,
                icon: const Icon(Icons.pie_chart_rounded),
                label: Text(l.kidScreenTimeDetails),
              ),
          ],
        ),
      ),
    );
  }
}

/// Decorative kid-only panel. It never changes the data or tap actions.
class _KidPastelPanel extends StatelessWidget {
  const _KidPastelPanel({
    required this.colors,
    required this.child,
    this.onTap,
    this.inset = 20,
  });

  final double inset;
  final List<Color> colors;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      gradient: LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: colors,
      ),
      borderRadius: BorderRadius.circular(27),
      border: Border.all(color: const Color(0x44E6D8FF), width: 0.5),
      boxShadow: const [
        BoxShadow(
          color: Color(0x237E68A0),
          blurRadius: 20,
          offset: Offset(0, 9),
        ),
      ],
    );
    return Container(
      width: double.infinity,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(padding: EdgeInsets.all(inset), child: child),
        ),
      ),
    );
  }
}
