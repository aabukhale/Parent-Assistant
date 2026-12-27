import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../application/learn_providers.dart';
import 'lesson_screen.dart';

/// A course's lessons. Locked lessons explain that a parent can unlock the
/// course; there is no checkout on the child's side.
class KidCourseScreen extends ConsumerWidget {
  const KidCourseScreen({
    super.key,
    required this.courseId,
    required this.title,
  });
  final String courseId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final detail = ref.watch(kidCourseProvider(courseId));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: AppContentFrame(
          child: detail.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              error: e,
              onRetry: () async => ref.invalidate(kidCourseProvider(courseId)),
            ),
            data: (d) {
              final resume = d.lessons
                  .where((x) => !x.locked && !x.completed)
                  .firstOrNull;
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (d.course.description != null)
                    Text(d.course.description!, style: context.type.bodyLarge),
                  const SizedBox(height: AppSpacing.md),
                  if (!d.course.available)
                    NoticeBanner(
                      tone: AppTone.info,
                      icon: Icons.lock_rounded,
                      title: l.learnLockedTitle,
                      message: l.learnLockedBody,
                    ),
                  if (resume != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    FilledButton.icon(
                      onPressed: () => _open(context, resume.id),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        d.lessons.any((x) => x.completed)
                            ? l.learnContinue
                            : l.learnStart,
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSizes.minTouchTargetKid,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  for (final lesson in d.lessons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppListTile(
                        leading: Icon(
                          lesson.locked
                              ? Icons.lock_rounded
                              : lesson.completed
                              ? Icons.check_circle_rounded
                              : Icons.play_circle_outline_rounded,
                          color: lesson.completed
                              ? context.mamily.success.foreground
                              : null,
                        ),
                        title: l.learnLessonN(lesson.position, lesson.title),
                        subtitle: lesson.locked
                            ? l.learnLockedShort
                            : (lesson.isPreview && !d.course.available
                                  ? l.learnFreePreview
                                  : l.learnMinutes(lesson.minutes)),
                        onTap: lesson.locked
                            ? null
                            : () => _open(context, lesson.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, String lessonId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LessonScreen(courseId: courseId, lessonId: lessonId),
        ),
      );
}
