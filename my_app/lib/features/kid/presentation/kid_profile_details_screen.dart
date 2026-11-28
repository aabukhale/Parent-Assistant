import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../application/kid_providers.dart';

const _ink = Color(0xFF39236D);
const _purple = Color(0xFF7651BA);

class KidProfileDetailsScreen extends ConsumerWidget {
  const KidProfileDetailsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(childSessionProvider);
    final dayState = ref.watch(kidMyDayProvider);
    final name = session?.name ?? '';
    final displayName = name.trim().isEmpty ? 'ملفي' : name;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        title: const Text('ملفي'),
        backgroundColor: const Color(0xFFF8F5FF),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(kidMyDayProvider),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _purple,
        onRefresh: () async {
          ref.invalidate(kidMyDayProvider);
          try {
            await ref.read(kidMyDayProvider.future);
          } catch (_) {}
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
          children: [
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE7DBFF), Color(0xFFF4EEFF)],
                ),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 51,
                        backgroundColor: Colors.white,
                        child: Text(
                          name.isEmpty
                              ? '?'
                              : name.characters.first.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 43,
                            fontWeight: FontWeight.w900,
                            color: _purple,
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: -4,
                        right: -8,
                        child: Icon(
                          Icons.star_rounded,
                          size: 34,
                          color: Color(0xFFFFCB54),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    displayName,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'ملفي في Mamily',
                    style: TextStyle(color: Color(0xFF71638A)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'إنجازاتي',
              style: TextStyle(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            dayState.when(
              loading: () => const _MessageCard(
                icon: Icons.hourglass_empty_rounded,
                message: 'جاري تحميل إنجازاتك...',
              ),
              error: (error, _) => Column(
                children: [
                  const _MessageCard(
                    icon: Icons.wifi_off_rounded,
                    message: 'تعذر تحميل الإنجازات من السيرفر.',
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => ref.invalidate(kidMyDayProvider),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
              data: (fresh) {
                final day = fresh.value;
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _Stat(
                            icon: Icons.star_rounded,
                            label: 'نقاطي',
                            value: '${day.pointsBalance}',
                            accent: const Color(0xFFFFCA54),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Stat(
                            icon: Icons.task_alt_rounded,
                            label: 'مهامي',
                            value: '${day.tasksDone}',
                            accent: _purple,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Stat(
                            icon: Icons.flag_rounded,
                            label: 'أهدافي',
                            value: '${day.goals.length}',
                            accent: _purple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _MessageCard(
                      icon: Icons.emoji_events_outlined,
                      message: day.tasksTotal == 0
                          ? 'ما في مهام مسجلة لليوم بعد.'
                          : 'أنجزت ${day.tasksDone} من ${day.tasksTotal} مهام اليوم.',
                    ),
                    if (fresh.fromCache) ...[
                      const SizedBox(height: 12),
                      const _MessageCard(
                        icon: Icons.cloud_off_rounded,
                        message:
                            'الإنجازات المعروضة محفوظة من آخر اتصال، وقد تكون قديمة.',
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            const _MessageCard(
              icon: Icons.person_outline_rounded,
              message:
                  'العمر والاهتمامات والمعلومات الإضافية مش متاحة حاليًا في بيانات ملف الطفل المرسلة لهذه الصفحة.',
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: const Color(0xFFE9DFFF)),
    ),
    child: Column(
      children: [
        Icon(icon, color: accent, size: 28),
        const SizedBox(height: 9),
        Text(
          value,
          style: const TextStyle(
            color: _ink,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Color(0xFF71638A))),
      ],
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.icon, required this.message});
  final IconData icon;
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE9DFFF)),
    ),
    child: Row(
      children: [
        Icon(icon, color: _purple),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: _ink, height: 1.5),
          ),
        ),
      ],
    ),
  );
}
