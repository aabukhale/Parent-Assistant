import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../application/learn_providers.dart';
import '../data/learn_models.dart';
import '../data/learn_repository.dart';

final _lessonProvider = FutureProvider.autoDispose
    .family<LessonContent, (String, String)>(
      (ref, ids) => ref.watch(kidLearnApiProvider).lesson(ids.$1, ids.$2),
    );

/// A lesson: one block at a time (text or question), resumes where the
/// child left off; progress is saved as they go.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({
    super.key,
    required this.courseId,
    required this.lessonId,
  });
  final String courseId;
  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final lesson = ref.watch(_lessonProvider((courseId, lessonId)));
    return Scaffold(
      appBar: AppBar(title: Text(lesson.valueOrNull?.title ?? l.learnLesson)),
      body: SafeArea(
        child: AppContentFrame(
          child: lesson.when(
            loading: () => const LoadingView(),
            error: (e, _) => e is CourseLockedException
                ? EmptyView(
                    icon: Icons.lock_rounded,
                    message: l.learnLockedBody,
                  )
                : ErrorRetryView(
                    error: e,
                    onRetry: () async =>
                        ref.invalidate(_lessonProvider((courseId, lessonId))),
                  ),
            data: (c) => _LessonBody(content: c),
          ),
        ),
      ),
    );
  }
}

class _LessonBody extends ConsumerStatefulWidget {
  const _LessonBody({required this.content});
  final LessonContent content;

  @override
  ConsumerState<_LessonBody> createState() => _LessonBodyState();
}

class _LessonBodyState extends ConsumerState<_LessonBody> {
  late int _i = widget.content.completed
      ? 0
      : widget.content.blockIndex.clamp(0, widget.content.blocks.length - 1);
  int? _answer;
  bool _finished = false;

  LessonContent get c => widget.content;

  Future<void> _save({bool completed = false}) async {
    try {
      await ref
          .read(kidLearnApiProvider)
          .saveProgress(c.courseId, c.id, blockIndex: _i, completed: completed);
      if (completed) ref.read(courseSignalProvider.notifier).state++;
    } catch (_) {
      // Offline: progress is re-sent on the next step.
    }
  }

  void _next() {
    if (_i + 1 >= c.blocks.length) {
      setState(() => _finished = true);
      _save(completed: true);
      return;
    }
    setState(() {
      _i++;
      _answer = null;
    });
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (c.blocks.isEmpty) {
      return EmptyView(
        icon: Icons.menu_book_rounded,
        message: l.learnEmptyLesson,
      );
    }
    if (_finished) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.celebration_rounded,
              size: 96,
              color: context.mamily.accent.foreground,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l.learnLessonDone,
              style: context.type.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xxl),
            if (c.nextLessonId != null)
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => LessonScreen(
                      courseId: c.courseId,
                      lessonId: c.nextLessonId!,
                    ),
                  ),
                ),
                child: Text(l.learnNextLesson),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l.learnBackToCourse),
            ),
          ],
        ),
      );
    }
    final b = c.blocks[_i];
    final isQuestion = b['type'] == 'question';
    final options = [for (final o in (b['options'] as List? ?? const [])) '$o'];
    final right = (b['answer'] as num?)?.toInt();
    final answered = _answer != null;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(
          l.learnStepOf(_i + 1, c.blocks.length),
          style: context.type.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadii.smallAll,
          child: LinearProgressIndicator(
            value: (_i + 1) / c.blocks.length,
            minHeight: 6,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (!isQuestion) ...[
          if (b['title'] != null)
            Text('${b['title']}', style: context.type.titleLarge),
          const SizedBox(height: AppSpacing.md),
          Text('${b['body'] ?? ''}', style: context.type.bodyLarge),
        ] else ...[
          Text('${b['prompt'] ?? ''}', style: context.type.titleLarge),
          const SizedBox(height: AppSpacing.lg),
          for (var k = 0; k < options.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppListTile(
                leading: Icon(
                  !answered
                      ? Icons.radio_button_unchecked_rounded
                      : k == right
                      ? Icons.check_circle_rounded
                      : k == _answer
                      ? Icons.cancel_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: answered && k == right
                      ? context.mamily.success.foreground
                      : answered && k == _answer
                      ? context.mamily.danger.foreground
                      : null,
                ),
                title: options[k],
                onTap: answered && _answer == right
                    ? null
                    : () => setState(() => _answer = k),
              ),
            ),
          if (answered) ...[
            const SizedBox(height: AppSpacing.sm),
            NoticeBanner(
              tone: _answer == right ? AppTone.success : AppTone.warning,
              message: _answer == right
                  ? '${b['explain'] ?? l.learnRight}'
                  : l.learnTryAgain,
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          onPressed: isQuestion && _answer != right ? null : _next,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizes.minTouchTargetKid),
          ),
          child: Text(_i + 1 >= c.blocks.length ? l.learnFinish : l.learnNext),
        ),
      ],
    );
  }
}
