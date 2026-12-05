import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../../kid/presentation/kid_widgets.dart';
import '../application/learn_providers.dart';
import '../data/learn_models.dart';
import 'course_icon.dart';
import 'kid_course_screen.dart';

/// Child Learn tab: courses I can open, courses a parent can unlock, and
/// where I left off. No buying here.
class KidLearnScreen extends ConsumerWidget {
  const KidLearnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final courses = ref.watch(kidCoursesProvider);
    Future<void> refresh() async => ref.invalidate(kidCoursesProvider);

    return SafeArea(
      bottom: false,
      child: AppContentFrame(
        maxWidth: 720,
        child: courses.when(
          skipLoadingOnRefresh: true,
          loading: () => const LoadingView(),
          error: (e, _) => ErrorRetryView(error: e, onRetry: refresh),
          data: (list) {
            final mine = list.where((c) => c.available).toList();
            final locked = list.where((c) => !c.available).toList();
            return RefreshIndicator(
              onRefresh: refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.xxxl,
                ),
                children: [
                  Text(l.kidTabLearn, style: context.type.headlineSmall),
                  KidSectionTitle(l.learnMyCourses),
                  if (mine.isEmpty)
                    EmptyView(
                      icon: Icons.school_rounded,
                      message: l.learnNoCourses,
                    )
                  else
                    for (final c in mine) _CourseCard(course: c),
                  if (locked.isNotEmpty) ...[
                    KidSectionTitle(l.learnAskParent),
                    for (final c in locked) _CourseCard(course: c),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course});
  final CourseSummary course;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.mamily;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: KidCard(
        semanticLabel: course.available
            ? null
            : '${course.title}. ${l.learnLockedShort}',
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                KidCourseScreen(courseId: course.id, title: course.title),
          ),
        ),
        child: Row(
          children: [
            IconTile(
              icon: courseIcon(course.icon),
              size: 56,
              fill: course.available ? null : c.surfaceMuted,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title, style: context.type.titleMedium),
                  const SizedBox(height: AppSpacing.xs),
                  if (course.available) ...[
                    Text(
                      l.learnLessonsDone(
                        course.completedLessons,
                        course.lessonCount,
                      ),
                      style: context.type.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ClipRRect(
                      borderRadius: AppRadii.smallAll,
                      child: LinearProgressIndicator(
                        value: course.progress,
                        minHeight: 6,
                      ),
                    ),
                  ] else
                    Row(
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: AppSizes.iconSm,
                          color: c.ink3,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            l.learnLockedShort,
                            style: context.type.bodySmall,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.ink3),
          ],
        ),
      ),
    );
  }
}
