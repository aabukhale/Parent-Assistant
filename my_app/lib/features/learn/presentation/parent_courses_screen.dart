import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../application/learn_providers.dart';
import '../purchase/course_purchase_controller.dart';
import 'course_icon.dart';
import 'parent_course_screen.dart';

/// Parent: the course catalog and which child has which course.
class ParentCoursesScreen extends ConsumerWidget {
  const ParentCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    // Start listening for store updates (unfinished / late purchases).
    ref.watch(coursePurchaseControllerProvider);
    final courses = ref.watch(parentCoursesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.learnCoursesTitle)),
      body: SafeArea(
        child: AppContentFrame(
          child: courses.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              error: e,
              onRetry: () async => ref.invalidate(parentCoursesProvider),
            ),
            data: (list) => RefreshIndicator(
              onRefresh: () async => ref.invalidate(parentCoursesProvider),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Text(l.learnCoursesIntro, style: context.type.bodyMedium),
                  const SizedBox(height: AppSpacing.lg),
                  for (final c in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: AppListTile(
                        leading: Icon(courseIcon(c.icon)),
                        title: c.title,
                        subtitle: c.isFree
                            ? l.learnFree
                            : l.learnUnlockedFor(
                                c.children.where((x) => x.hasAccess).length,
                                c.children.length,
                              ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ParentCourseScreen(courseId: c.id),
                          ),
                        ),
                      ),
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
