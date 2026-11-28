import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/kid_providers.dart';
import 'routine_run_screen.dart';
import 'together_screen.dart';

/// A child-friendly entry point for real routines and family challenges.
/// Does not invent server points or create tasks without parental approval.
class KidDiscoverScreen extends ConsumerWidget {
  const KidDiscoverScreen({super.key});

  static const _purple = Color(0xFF7651BA);
  static const _ink = Color(0xFF39236D);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routines = ref.watch(kidRoutinesProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5FF),
      appBar: AppBar(
        title: const Text('اكتشف وروتيني'),
        backgroundColor: const Color(0xFFF8F5FF),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(kidRoutinesProvider);
              ref.invalidate(kidChallengesProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(kidRoutinesProvider);
          ref.invalidate(kidChallengesProvider);
          try {
            await ref.read(kidRoutinesProvider.future);
          } catch (_) {}
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE5D8FF), Color(0xFFF4EDFF)],
                ),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Column(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: _purple, size: 38),
                  SizedBox(height: 10),
                  Text(
                    'كل يوم إنجاز جديد!',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    'تابع روتينك وشارك عيلتك التحديات',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _ink),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'روتيني اليومي',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            const SizedBox(height: 12),
            routines.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) =>
                  const _Hint('ما قدرنا نحمل الروتين. جرّب التحديث.'),
              data: (fresh) {
                final items = fresh.value
                    .where((r) => r.isActive && r.scheduledToday != false)
                    .toList();
                if (items.isEmpty) {
                  return const _Hint(
                    'ما في روتين محدد لليوم. الأهل بقدروا يضيفوا روتين جديد.',
                  );
                }
                return Column(
                  children: [
                    for (final r in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          color: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: Color(0xFFE6DCFF)),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFFF0E7FF),
                              child: Icon(
                                Icons.checklist_rounded,
                                color: _purple,
                              ),
                            ),
                            title: Text(
                              r.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _ink,
                              ),
                            ),
                            subtitle: Text(
                              '${r.doneCount} من ${r.steps.length} خطوات مكتملة',
                            ),
                            trailing: const Icon(
                              Icons.chevron_left_rounded,
                              color: _purple,
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    RoutineRunScreen(routineId: r.id),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 22),
            const Text(
              'تحديات عائلتي',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            const SizedBox(height: 10),
            const _Hint('شارك في تحديات عائلتك وشوف التقدم مع بعض.'),
            const SizedBox(height: 10),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _purple,
                padding: const EdgeInsets.all(16),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const Scaffold(body: SafeArea(child: TogetherScreen())),
                ),
              ),
              icon: const Icon(Icons.groups_rounded),
              label: const Text('افتح تحديات العائلة'),
            ),
            const SizedBox(height: 20),
            const _Hint(
              'النقاط والمكافآت تُحسب من السيرفر فقط، بعد تنفيذ المهام أو موافقة الأهل.',
            ),
          ],
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6DCFF)),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Color(0xFF39236D), height: 1.5),
    ),
  );
}
