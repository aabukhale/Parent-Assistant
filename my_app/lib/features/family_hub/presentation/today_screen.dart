import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../../auth/application/auth_controller.dart';
import '../../children/presentation/child_form_screen.dart';
import '../../kid/data/kid_models.dart';
import '../../kid/presentation/kid_widgets.dart';
import '../../notifications/application/notifications_controller.dart';
import '../../notifications/presentation/inbox_screen.dart';
import '../../tasks/presentation/task_form_screen.dart';
import '../application/hub_providers.dart';
import '../data/hub_models.dart';
import 'challenges_screen.dart';
import 'child_hub_screen.dart';
import 'child_picker.dart';
import 'hub_widgets.dart';
import 'pairing_sheet.dart';
import 'planner_screen.dart';
import 'praise_sheet.dart';
import 'recap_screen.dart';
import 'requests_inbox_screen.dart';

/// Parent home: what needs attention now, how each child's day is going,
/// what's planned, and the shortest path to the common actions.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  String? _selectedChildId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    final user = ref.watch(currentUserProvider);
    final pulse = ref.watch(pulseProvider);
    final inbox = ref.watch(familyInboxProvider(null));
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? l.todayGreetingMorning(user?.firstName ?? '')
        : hour < 17
        ? l.todayGreetingAfternoon(user?.firstName ?? '')
        : l.todayGreetingEvening(user?.firstName ?? '');
    final dateLine = DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(DateTime.now());
    Future<void> refresh() async {
      ref
        ..invalidate(pulseProvider)
        ..invalidate(familyInboxProvider)
        ..invalidate(challengesProvider)
        ..invalidate(unreadCountProvider)
        ..invalidate(plannerProvider);
    }

    return SafeArea(
      bottom: false,
      child: AppContentFrame(
        maxWidth: 860,
        child: RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxxl,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [Color(0xFF7357D6), Color(0xFFA18AF0)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF7357D6).withValues(alpha: 0.20),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting,
                            style: context.type.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            dateLine,
                            style: context.type.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l.notifInboxTitle,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NotificationInboxScreen(),
                        ),
                      ),
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text('$unread'),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // Offline: say so up front, not only under the pulse cards.
              if (inbox.valueOrNull?.fromCache == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: FreshnessLine(
                    fetchedAt: inbox.value!.fetchedAt,
                    fromCache: true,
                  ),
                ),
              // ---- Needs you -------------------------------------------------
              inbox.when(
                loading: () =>
                    const SizedBox(height: 120, child: LoadingView()),
                error: (e, _) => ErrorRetryView(error: e, onRetry: refresh),
                data: (fresh) => _NeedsYou(inbox: fresh.value),
              ),
              // ---- Family pulse --------------------------------------------------
              SectionHeader(
                title: l.todayFamilyPulse,
                padding: const EdgeInsets.only(
                  top: AppSpacing.xl,
                  bottom: AppSpacing.md,
                ),
              ),
              pulse.when(
                skipLoadingOnRefresh: true,
                loading: () =>
                    const SizedBox(height: 160, child: LoadingView()),
                error: (e, _) => ErrorRetryView(error: e, onRetry: refresh),
                data: (fresh) {
                  if (fresh.value.children.isEmpty) {
                    return EmptyView(
                      icon: Icons.child_care_rounded,
                      message: l.todayNoChildren,
                      action: FilledButton.icon(
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l.todayAddChild),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ChildFormScreen(),
                          ),
                        ),
                      ),
                    );
                  }
                  final children = fresh.value.children;
                  final selected = children.firstWhere(
                    (child) => child.childId == _selectedChildId,
                    orElse: () => children.first,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final child in children)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 10,
                                ),
                                child: ChoiceChip(
                                  label: Text(
                                    child.name,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF493777),
                                    ),
                                  ),
                                  avatar: ChildAvatar(
                                    name: child.name,
                                    avatarKey: child.avatarKey,
                                    colorHex: child.avatarColor,
                                    seed: child.childId,
                                    size: 36,
                                  ),
                                  selected: child.childId == selected.childId,
                                  showCheckmark: false,
                                  selectedColor: const Color(0xFFE9DFFF),
                                  backgroundColor: Colors.white,
                                  side: BorderSide(
                                    width: 1.5,
                                    color: child.childId == selected.childId
                                        ? const Color(0xFF8965E8)
                                        : const Color(0xFFE7E0F4),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 14,
                                  ),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.padded,
                                  onSelected: (_) => setState(
                                    () => _selectedChildId = child.childId,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _ScreenTimeHero(child: selected),
                      const SizedBox(height: AppSpacing.md),
                      _ChildOverviewTiles(child: selected),
                      const SizedBox(height: AppSpacing.sm),
                      FreshnessLine(
                        fetchedAt: fresh.fetchedAt,
                        fromCache: fresh.fromCache,
                      ),
                      SectionHeader(
                        title: l.todayPlan,
                        actionLabel: l.commonSeeAll,
                        onAction: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PlannerScreen(),
                          ),
                        ),
                        padding: const EdgeInsets.only(
                          top: AppSpacing.xl,
                          bottom: AppSpacing.md,
                        ),
                      ),
                      _TodayPlan(date: fresh.value.localDate),
                    ],
                  );
                },
              ),
              // ---- Challenges + recap --------------------------------------------
              const _ActiveChallenges(),
              const SizedBox(height: AppSpacing.md),
              NavTile(
                icon: Icons.auto_graph_rounded,
                tone: AppTone.info,
                title: l.recapTitle,
                subtitle: l.discoverRecapBody,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RecapScreen()),
                ),
              ),
              // ---- Quick actions -------------------------------------------------
              SectionHeader(
                title: l.todayQuickActions,
                padding: const EdgeInsets.only(
                  top: AppSpacing.xl,
                  bottom: AppSpacing.md,
                ),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _QuickAction(
                    icon: Icons.add_task_rounded,
                    label: l.quickAddTask,
                    onTap: () async {
                      final child = await pickChild(
                        context,
                        ref,
                        title: l.quickAddTask,
                      );
                      if (child != null && context.mounted) {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const TaskFormScreen(),
                          ),
                        );
                      }
                    },
                  ),
                  _QuickAction(
                    icon: Icons.favorite_rounded,
                    label: l.quickSendPraise,
                    onTap: () async {
                      final child = await pickChild(
                        context,
                        ref,
                        title: l.quickSendPraise,
                      );
                      if (child != null && context.mounted) {
                        await showPraiseSheet(
                          context,
                          childId: child.id,
                          childName: child.name,
                        );
                      }
                    },
                  ),
                  _QuickAction(
                    icon: Icons.event_rounded,
                    label: l.quickNewEvent,
                    onTap: () => showEventSheet(context),
                  ),
                  _QuickAction(
                    icon: Icons.groups_rounded,
                    label: l.quickNewChallenge,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChallengeFormScreen(),
                      ),
                    ),
                  ),
                  _QuickAction(
                    icon: Icons.qr_code_2_rounded,
                    label: l.quickPairDevice,
                    onTap: () async {
                      final child = await pickChild(
                        context,
                        ref,
                        title: l.quickPairDevice,
                      );
                      if (child != null && context.mounted) {
                        await showPairingSheet(
                          context,
                          childId: child.id,
                          childName: child.name,
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l.pulseDeviceExplain,
                style: context.type.bodySmall?.copyWith(color: c.ink3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NeedsYou extends StatelessWidget {
  const _NeedsYou({required this.inbox});
  final FamilyInbox inbox;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    final count = inbox.items.length;
    if (count == 0) {
      return AppCard(
        color: c.success.background,
        child: Row(
          children: [
            const Text('🌤️', style: TextStyle(fontSize: 30)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(l.todayAllClear, style: context.type.titleSmall),
            ),
          ],
        ),
      );
    }
    final top = inbox.items.take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: c.brand.background,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const RequestsInboxScreen(),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.action,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$count',
                  style: context.type.titleMedium?.copyWith(color: c.onAction),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.todayNeedsYou,
                      style: context.type.labelLarge?.copyWith(
                        color: c.brand.foreground,
                      ),
                    ),
                    Text(
                      l.todayNeedsYouCount(count),
                      style: context.type.titleMedium,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.brand.foreground),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final item in top) ...[
          InboxItemCard(item: item, compact: true),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _ScreenTimeHero extends StatelessWidget {
  const _ScreenTimeHero({required this.child});

  final PulseChild child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final st = child.screenTime;
    final measured = st['state'] == 'measured';
    final used = measured ? (st['used_minutes'] as num?)?.toInt() : null;
    final limit = (st['limit_minutes'] as num?)?.toInt();
    final hasProgress = used != null && used >= 0 && limit != null && limit > 0;
    final progress = hasProgress
        ? (used / limit).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final screenLine = measured && used != null
        ? limit == null
              ? l.pulseScreenMeasuredNoLimit(used)
              : l.pulseScreenMeasured(used, limit)
        : l.pulseScreenNotReported;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFECE5FA)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7964C9).withValues(alpha: 0.10),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2EDFF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.timer_outlined,
                  color: Color(0xFF7357D6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  child.name,
                  style: context.type.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: child.name,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChildHubScreen(childId: child.childId),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ProgressRing(
                value: progress,
                size: 96,
                stroke: 9,
                color: const Color(0xFF8965E8),
                semanticsLabel: screenLine,
                center: Icon(
                  measured ? Icons.timer_rounded : Icons.timer_off_outlined,
                  size: 36,
                  color: const Color(0xFF7357D6),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      screenLine,
                      style: context.type.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF423466),
                      ),
                    ),
                    if (hasProgress) ...[
                      const SizedBox(height: 8),
                      Text(
                        '${(progress * 100).round()}%',
                        style: context.type.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF7357D6),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Compact child overview; the screen-time hero above owns screen-time data.
/// These tiles deliberately avoid repeating the child's large profile card.
class _ChildOverviewTiles extends StatelessWidget {
  const _ChildOverviewTiles({required this.child});

  final PulseChild child;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    final taskLine = child.tasksTotal == 0
        ? l.pulseNoTasksToday
        : l.pulseTasks(child.tasksDone, child.tasksTotal);

    void openChild() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChildHubScreen(childId: child.childId),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final tileWidth = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: tileWidth,
                  child: _OverviewTile(
                    icon: Icons.task_alt_rounded,
                    title: taskLine,
                    detail: child.tasksTotal > 0
                        ? '${child.tasksDone}/${child.tasksTotal}'
                        : null,
                    onTap: openChild,
                  ),
                ),
                SizedBox(
                  width: tileWidth,
                  child: _OverviewTile(
                    icon: Icons.stars_rounded,
                    title: '⭐ ${child.pointsBalance}',
                    detail: child.name,
                    onTap: openChild,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFECE5FA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FreshnessBadge(
                state: child.deviceState,
                lastContactAt: child.lastContactAt,
              ),
              if (child.pendingApprovals > 0) ...[
                const SizedBox(height: 8),
                StatusPill(
                  label: l.pulseToReview(child.pendingApprovals),
                  tone: AppTone.brand,
                  icon: Icons.how_to_reg_rounded,
                ),
              ],
              if (child.routine != null) ...[
                const SizedBox(height: 8),
                Text(
                  _routineText(context, child.routine!),
                  style: context.type.bodySmall?.copyWith(color: c.ink2),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                child.lastCheckin == null
                    ? l.pulseNoCheckin
                    : l.pulseCheckin(
                        moodLabel(l, child.lastCheckin!['mood'] as String),
                        child.lastCheckin!['created_at'] == null
                            ? ''
                            : relativeTime(
                                context,
                                DateTime.parse(
                                  child.lastCheckin!['created_at'] as String,
                                ).toLocal(),
                              ),
                      ),
                style: context.type.bodySmall?.copyWith(color: c.ink2),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _routineText(BuildContext context, Map<String, dynamic> routine) {
    final l = context.l10n;
    final title = routine['title'] as String? ?? '';
    if (routine['state'] == 'in_progress') return l.pulseRoutineNow(title);
    final time = routine['start_time'];
    return time is String
        ? l.pulseRoutineNext(title, time)
        : l.pulseRoutineNextNoTime(title);
  }
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.detail,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 104),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFECE5FA)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF7357D6), size: 22),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.type.titleSmall,
            ),
            if (detail != null)
              Text(
                detail!,
                style: context.type.bodySmall?.copyWith(
                  color: context.mamily.ink2,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _TodayPlan extends ConsumerWidget {
  const _TodayPlan({required this.date});
  final String date;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    if (date.isEmpty) return const SizedBox.shrink();
    final async = ref.watch(
      plannerProvider((from: date, to: date, childId: null)),
    );
    return async.when(
      loading: () => const SizedBox(height: 80, child: LoadingView()),
      error: (e, _) => ErrorRetryView(
        error: e,
        onRetry: () async => ref.invalidate(plannerProvider),
      ),
      data: (fresh) => fresh.value.isEmpty
          ? AppCard(child: Text(l.todayNoPlan, style: context.type.bodyMedium))
          : Column(
              children: [
                for (final item in fresh.value.take(6)) PlannerRow(item: item),
              ],
            ),
    );
  }
}

class _ActiveChallenges extends ConsumerWidget {
  const _ActiveChallenges();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final c = context.mamily;
    final async = ref.watch(challengesProvider);
    final active =
        async.valueOrNull
            ?.where((ch) => ch.status == 'active' || ch.status == 'achieved')
            .toList() ??
        const <FamilyChallenge>[];
    if (active.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: l.challengesTitle,
          actionLabel: l.commonSeeAll,
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ChallengesScreen()),
          ),
          padding: const EdgeInsets.only(
            top: AppSpacing.xl,
            bottom: AppSpacing.md,
          ),
        ),
        for (final ch in active.take(2))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: AppCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChallengeDetailScreen(challengeId: ch.id),
                ),
              ),
              child: Row(
                children: [
                  ProgressRing(
                    value: ch.progress,
                    size: 52,
                    stroke: 6,
                    color: c.accent.foreground,
                    semanticsLabel: ch.title,
                    center: const Text('🤝'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ch.title, style: context.type.titleSmall),
                        Text(
                          '${ch.progressValue}/${ch.targetValue}${ch.unitLabel == null ? '' : ' ${ch.unitLabel}'}',
                          style: context.type.bodySmall?.copyWith(
                            color: c.ink2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (ch.status == 'achieved')
                    StatusPill(
                      label: l.challengeStatusAchieved,
                      tone: AppTone.success,
                      icon: Icons.emoji_events_rounded,
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ActionChip(
    avatar: Icon(icon, size: 20, color: const Color(0xFF7357D6)),
    label: Text(label),
    backgroundColor: Colors.white,
    side: const BorderSide(color: Color(0xFFE5DCFF)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    onPressed: onTap,
  );
}
