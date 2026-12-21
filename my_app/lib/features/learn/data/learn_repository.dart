import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/errors/api_exception.dart';
import '../../../core/providers.dart';
import '../../auth/application/auth_controller.dart';
import 'learn_models.dart';

/// Child side: browse, open (server-enforced access), save progress.
class KidLearnApi {
  KidLearnApi(this._client);
  final ApiClient _client;

  Future<List<CourseSummary>> courses() async => [
    for (final c in (await _client.get(
      '/child/courses',
    )).dataList.whereType<Map>())
      CourseSummary.fromJson(c.cast<String, dynamic>()),
  ];

  Future<CourseDetail> course(String id) async =>
      CourseDetail.fromJson((await _client.get('/child/courses/$id')).dataMap);

  /// Throws [CourseLockedException] when the server says the lesson is locked.
  Future<LessonContent> lesson(String courseId, String lessonId) async {
    try {
      return LessonContent.fromJson(
        (await _client.get(
          '/child/courses/$courseId/lessons/$lessonId',
        )).dataMap,
      );
    } on ApiException catch (e) {
      if (e.kind == ApiErrorKind.forbidden) throw const CourseLockedException();
      rethrow;
    }
  }

  Future<void> saveProgress(
    String courseId,
    String lessonId, {
    required int blockIndex,
    bool completed = false,
  }) async {
    await _client.post(
      '/child/courses/$courseId/lessons/$lessonId/progress',
      body: {'block_index': blockIndex, 'completed': completed},
    );
  }
}

class CourseLockedException implements Exception {
  const CourseLockedException();
}

/// Parent side: details, per-child access, purchase intents, verification.
class ParentLearnApi {
  ParentLearnApi(this._client, this._familyId);
  final ApiClient _client;
  final String _familyId;

  String get _base => '/families/$_familyId';

  Future<List<CourseSummary>> courses() async => [
    for (final c in (await _client.get(
      '$_base/courses',
    )).dataList.whereType<Map>())
      CourseSummary.fromJson(c.cast<String, dynamic>()),
  ];

  Future<CourseDetail> course(String id) async =>
      CourseDetail.fromJson((await _client.get('$_base/courses/$id')).dataMap);

  Future<CoursePurchaseInfo> intent({
    required String courseId,
    required String childId,
    required String platform,
  }) async => CoursePurchaseInfo.fromJson(
    (await _client.post(
      '$_base/course-purchases',
      body: {'course_id': courseId, 'child_id': childId, 'platform': platform},
    )).dataMap,
  );

  Future<CoursePurchaseInfo> verify(
    String purchaseId,
    Map<String, Object?> payload,
  ) async => CoursePurchaseInfo.fromJson(
    (await _client.post(
      '$_base/course-purchases/$purchaseId/verify',
      body: payload,
    )).dataMap,
  );

  Future<void> cancel(String purchaseId) async {
    await _client.post('$_base/course-purchases/$purchaseId/cancel');
  }

  Future<List<Map<String, dynamic>>> restore(
    String platform,
    List<Map<String, Object?>> transactions,
  ) async {
    final d = (await _client.post(
      '$_base/course-purchases/restore',
      body: {'platform': platform, 'transactions': transactions},
    )).dataMap;
    return [
      for (final r in (d['results'] as List? ?? const []).whereType<Map>())
        r.cast<String, dynamic>(),
    ];
  }
}

final kidLearnApiProvider = Provider<KidLearnApi>(
  (ref) => KidLearnApi(ref.watch(apiClientProvider)),
);

final parentLearnApiProvider = Provider<ParentLearnApi>(
  (ref) => ParentLearnApi(
    ref.watch(apiClientProvider),
    ref.watch(activeFamilyIdProvider) ?? 'none',
  ),
);
