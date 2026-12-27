import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/learn_models.dart';
import '../data/learn_repository.dart';

/// Bumped by a `sync_courses` push or a pulse change (a parent unlocked or
/// a refund revoked a course) so Learn screens re-fetch at once.
final courseSignalProvider = StateProvider<int>((_) => 0);

final kidCoursesProvider = FutureProvider.autoDispose<List<CourseSummary>>((
  ref,
) {
  ref.watch(courseSignalProvider);
  return ref.watch(kidLearnApiProvider).courses();
});

final kidCourseProvider = FutureProvider.autoDispose
    .family<CourseDetail, String>((ref, id) {
      ref.watch(courseSignalProvider);
      return ref.watch(kidLearnApiProvider).course(id);
    });

final parentCoursesProvider = FutureProvider.autoDispose<List<CourseSummary>>(
  (ref) => ref.watch(parentLearnApiProvider).courses(),
);

final parentCourseProvider = FutureProvider.autoDispose
    .family<CourseDetail, String>(
      (ref, id) => ref.watch(parentLearnApiProvider).course(id),
    );
