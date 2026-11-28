import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/l10n.dart';
import '../application/kid_providers.dart';
import 'kid_requests_screen.dart';

const _ink = Color(0xFF39236D);
const _purple = Color(0xFF7651BA);
const _lilac = Color(0xFFF8F5FF);

class KidScreenTimeDetailsScreen extends ConsumerWidget {
  const KidScreenTimeDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(kidScreenTimeProvider);
    return Scaffold(
      backgroundColor: _lilac,
      appBar: AppBar(
        title: const Text('وقت الشاشة'),
        backgroundColor: _lilac,
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(kidScreenTimeProvider),
          ),
        ],
      ),
      body: state.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _purple)),
        error: (error, _) => _StatusView(
          icon: Icons.wifi_off_rounded,
          title: 'ما قدرنا نحمّل وقت الشاشة',
          detail: 'تأكدي من اتصال التطبيق بالسيرفر، وجربي مرة ثانية.',
          onRetry: () => ref.invalidate(kidScreenTimeProvider),
        ),
        data: (fresh) {
          final s = fresh.value;
          final measured = s.usageSource == 'measured';
          final used = measured ? s.usedMinutes : null;
          final limit = s.limitMinutes;
          final bonus = s.bonusMinutes ?? 0;
          final total = limit == null ? null : limit + bonus;
          final remaining = measured ? s.remainingMinutes : null;
          final progress = total == null || total <= 0 || used == null
              ? null
              : (used / total).clamp(0.0, 1.0);
          return RefreshIndicator(
            color: _purple,
            onRefresh: () async {
              ref.invalidate(kidScreenTimeProvider);
              try {
                await ref.read(kidScreenTimeProvider.future);
              } catch (_) {}
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE9DFFF), Color(0xFFF6F0FF)],
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.hourglass_top_rounded,
                        size: 35,
                        color: _purple,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'وقتي اليوم',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        measured
                            ? 'هيك استخدمت وقت الشاشة اليوم'
                            : 'بانتظار بيانات الاستخدام من الجهاز',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF71638A)),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 190,
                        height: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 15,
                                backgroundColor: Colors.white,
                                color: _purple,
                                strokeCap: StrokeCap.round,
                              ),
                            ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  used == null ? '—' : '$used',
                                  style: const TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.w900,
                                    color: _purple,
                                  ),
                                ),
                                Text(
                                  used == null
                                      ? 'لا توجد قراءة بعد'
                                      : 'دقيقة مستخدمة',
                                  style: const TextStyle(color: _ink),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),
                      Row(
                        children: [
                          Expanded(
                            child: _Metric(
                              icon: Icons.timer_outlined,
                              label: 'الحد اليومي',
                              value: limit == null
                                  ? 'غير محدد'
                                  : '$limit دقيقة',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _Metric(
                              icon: Icons.auto_awesome_rounded,
                              label: 'الوقت المتبقي',
                              value: remaining == null
                                  ? 'غير متوفر'
                                  : '$remaining دقيقة',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (bonus > 0) ...[
                  _InfoTile(
                    icon: Icons.stars_rounded,
                    title: 'وقت إضافي',
                    subtitle: '$bonus دقيقة إضافية تمت الموافقة عليها',
                  ),
                  const SizedBox(height: 12),
                ],
                if (s.restrictionKind != null) ...[
                  _InfoTile(
                    icon: Icons.pause_circle_rounded,
                    title: 'وقت استراحة',
                    subtitle: s.restrictionName == null
                        ? 'وقت الشاشة موقوف حاليًا'
                        : 'وقت الشاشة موقوف: ${s.restrictionName}',
                  ),
                  const SizedBox(height: 12),
                ],
                _InfoTile(
                  icon: measured
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
                  title: measured
                      ? 'بيانات الاستخدام متوفرة'
                      : 'استخدام الجهاز غير مُبلّغ عنه',
                  subtitle: measured
                      ? 'الوقت المعروض مبني على القراءة القادمة من السيرفر.'
                      : 'السيرفر لم يستلم قراءة استخدام من الجهاز بعد. الرقم صفر لا يعني بالضرورة عدم الاستخدام.',
                ),
                if (limit == null) ...[
                  const SizedBox(height: 12),
                  const _InfoTile(
                    icon: Icons.family_restroom_rounded,
                    title: 'الحد اليومي غير محدد',
                    subtitle:
                        'يمكن للأهل تحديد حد يومي من إعدادات وقت الشاشة في تطبيقهم.',
                  ),
                ],
                if (fresh.fromCache) ...[
                  const SizedBox(height: 12),
                  const _InfoTile(
                    icon: Icons.cloud_off_rounded,
                    title: 'بيانات محفوظة',
                    subtitle:
                        'هذه آخر بيانات محفوظة على الجهاز، وليست تحديثًا مباشرًا.',
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: s.pending == null
                      ? () => askForMoreTime(context, ref)
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: _purple,
                    minimumSize: const Size.fromHeight(55),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.more_time_rounded),
                  label: Text(
                    s.pending == null
                        ? context.l10n.kidAskMoreTime
                        : context.l10n.kidWaitingParent,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        Icon(icon, color: _purple),
        const SizedBox(height: 8),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF766A8C)),
        ),
      ],
    ),
  );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: const Color(0xFFE9DFFF)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFF0E7FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: _purple),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF71638A), height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StatusView extends StatelessWidget {
  const _StatusView({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onRetry,
  });
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _purple, size: 55),
          const SizedBox(height: 15),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(detail, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: onRetry,
            child: const Text('حاولي مرة ثانية'),
          ),
        ],
      ),
    ),
  );
}
