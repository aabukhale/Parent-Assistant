/// Learning / course models.
library;

class CourseSummary {
  const CourseSummary({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isFree,
    required this.lessonCount,
    required this.minutes,
    this.available = false,
    this.completedLessons = 0,
    this.nextLessonId,
    this.hasPreview = false,
    this.appleProductId,
    this.googleProductId,
    this.children = const [],
  });

  final String id;
  final String title;
  final String? description;
  final String? icon;
  final bool isFree;
  final int lessonCount;
  final int minutes;

  // Child view
  final bool available;
  final int completedLessons;
  final String? nextLessonId;
  final bool hasPreview;

  // Parent view
  final String? appleProductId;
  final String? googleProductId;
  final List<ChildAccess> children;

  double get progress => lessonCount == 0 ? 0 : completedLessons / lessonCount;

  factory CourseSummary.fromJson(Map<String, dynamic> j) => CourseSummary(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String?,
    icon: j['icon'] as String?,
    isFree: j['is_free'] as bool? ?? false,
    lessonCount: (j['lesson_count'] as num?)?.toInt() ?? 0,
    minutes: (j['minutes'] as num?)?.toInt() ?? 0,
    available: j['available'] as bool? ?? false,
    completedLessons: (j['completed_lessons'] as num?)?.toInt() ?? 0,
    nextLessonId: j['next_lesson_id'] as String?,
    hasPreview: j['has_preview'] as bool? ?? false,
    appleProductId: j['apple_product_id'] as String?,
    googleProductId: j['google_product_id'] as String?,
    children: [
      for (final c in (j['children'] as List? ?? const []).whereType<Map>())
        ChildAccess.fromJson(c.cast<String, dynamic>()),
    ],
  );
}

class ChildAccess {
  const ChildAccess({
    required this.id,
    required this.name,
    required this.hasAccess,
  });
  final String id;
  final String name;
  final bool hasAccess;

  factory ChildAccess.fromJson(Map<String, dynamic> j) => ChildAccess(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    hasAccess: j['has_access'] as bool? ?? false,
  );
}

class LessonOutline {
  const LessonOutline({
    required this.id,
    required this.position,
    required this.title,
    required this.summary,
    required this.minutes,
    required this.locked,
    required this.completed,
    required this.isPreview,
  });

  final String id;
  final int position;
  final String title;
  final String? summary;
  final int minutes;
  final bool locked;
  final bool completed;
  final bool isPreview;

  factory LessonOutline.fromJson(Map<String, dynamic> j) => LessonOutline(
    id: j['id'] as String,
    position: (j['position'] as num?)?.toInt() ?? 0,
    title: j['title'] as String? ?? '',
    summary: j['summary'] as String?,
    minutes: (j['minutes'] as num?)?.toInt() ?? 0,
    locked: j['locked'] as bool? ?? true,
    completed: j['completed'] as bool? ?? false,
    isPreview: j['is_preview'] as bool? ?? false,
  );
}

class CourseDetail {
  const CourseDetail({
    required this.course,
    required this.lessons,
    this.lockedMessage,
  });
  final CourseSummary course;
  final List<LessonOutline> lessons;
  final String? lockedMessage;

  factory CourseDetail.fromJson(Map<String, dynamic> j) => CourseDetail(
    course: CourseSummary.fromJson(j),
    lessons: [
      for (final l in (j['lessons'] as List? ?? const []).whereType<Map>())
        LessonOutline.fromJson(l.cast<String, dynamic>()),
    ],
    lockedMessage: j['locked_message'] as String?,
  );
}

class LessonContent {
  const LessonContent({
    required this.id,
    required this.courseId,
    required this.title,
    required this.blocks,
    required this.blockIndex,
    required this.completed,
    this.nextLessonId,
  });

  final String id;
  final String courseId;
  final String title;
  final List<Map<String, dynamic>> blocks;
  final int blockIndex;
  final bool completed;
  final String? nextLessonId;

  factory LessonContent.fromJson(Map<String, dynamic> j) => LessonContent(
    id: j['id'] as String,
    courseId: j['course_id'] as String,
    title: j['title'] as String? ?? '',
    blocks: [
      for (final b in (j['blocks'] as List? ?? const []).whereType<Map>())
        b.cast<String, dynamic>(),
    ],
    blockIndex: (j['block_index'] as num?)?.toInt() ?? 0,
    completed: j['completed'] as bool? ?? false,
    nextLessonId: j['next_lesson_id'] as String?,
  );
}

class CoursePurchaseInfo {
  const CoursePurchaseInfo({
    required this.id,
    required this.courseId,
    required this.childId,
    required this.platform,
    required this.productId,
    required this.accountToken,
    required this.status,
    this.failureReason,
  });

  final String id;
  final String courseId;
  final String childId;
  final String platform;
  final String productId;
  final String accountToken;

  /// pending | verified | failed | cancelled | refunded
  final String status;
  final String? failureReason;

  factory CoursePurchaseInfo.fromJson(Map<String, dynamic> j) =>
      CoursePurchaseInfo(
        id: j['id'] as String,
        courseId: j['course_id'] as String,
        childId: j['child_id'] as String,
        platform: j['platform'] as String,
        productId: j['product_id'] as String,
        accountToken: j['account_token'] as String,
        status: j['status'] as String,
        failureReason: j['failure_reason'] as String?,
      );

  Map<String, Object?> toJson() => {
    'id': id,
    'course_id': courseId,
    'child_id': childId,
    'platform': platform,
    'product_id': productId,
    'account_token': accountToken,
    'status': status,
  };
}
