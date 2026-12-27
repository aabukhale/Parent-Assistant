import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system.dart';
import '../../../core/localization/l10n.dart';
import '../application/learn_providers.dart';
import '../purchase/course_purchase_controller.dart';
import '../purchase/store_gateway.dart';

/// Parent: course details with the store's price; buy for one child; see
/// that child's access update once the server has verified the purchase.
class ParentCourseScreen extends ConsumerStatefulWidget {
  const ParentCourseScreen({super.key, required this.courseId});
  final String courseId;

  @override
  ConsumerState<ParentCourseScreen> createState() => _ParentCourseScreenState();
}

class _ParentCourseScreenState extends ConsumerState<ParentCourseScreen> {
  String? _childId;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final detail = ref.watch(parentCourseProvider(widget.courseId));
    final flows = ref.watch(coursePurchaseControllerProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(detail.valueOrNull?.course.title ?? l.learnCoursesTitle),
      ),
      body: SafeArea(
        child: AppContentFrame(
          child: detail.when(
            loading: () => const LoadingView(),
            error: (e, _) => ErrorRetryView(
              error: e,
              onRetry: () async =>
                  ref.invalidate(parentCourseProvider(widget.courseId)),
            ),
            data: (d) {
              final course = d.course;
              final productId = storePlatform() == 'ios'
                  ? course.appleProductId
                  : course.googleProductId;
              final products = productId == null
                  ? null
                  : ref.watch(storeProductsProvider(productId));
              final product = products?.valueOrNull?[productId];
              final need = course.children.where((c) => !c.hasAccess).toList();
              final selected =
                  need.where((c) => c.id == _childId).firstOrNull ??
                  need.firstOrNull;
              final flow = selected == null
                  ? null
                  : flows[purchaseKey(course.id, selected.id)];
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (course.description != null)
                    Text(course.description!, style: context.type.bodyLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l.learnCourseMeta(course.lessonCount, course.minutes),
                    style: context.type.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: l.learnWhoHasIt),
                  for (final c in course.children)
                    AppListTile(
                      leading: Icon(
                        c.hasAccess
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        color: c.hasAccess
                            ? context.mamily.success.foreground
                            : null,
                      ),
                      title: c.name,
                      subtitle: c.hasAccess
                          ? l.learnUnlocked
                          : l.learnLockedShort,
                    ),
                  if (!course.isFree && need.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.lg),
                    SectionHeader(title: l.learnBuyFor),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final c in need)
                          ChoiceChip(
                            label: Text(c.name),
                            selected: selected?.id == c.id,
                            onSelected: (_) => setState(() => _childId = c.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _PriceLine(
                      productId: productId,
                      products: products,
                      product: product,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (flow != null)
                      _FlowNotice(flow: flow, childName: selected?.name ?? ''),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton.icon(
                      onPressed:
                          product == null ||
                              selected == null ||
                              (flow?.busy ?? false) ||
                              flow?.phase == PurchasePhase.pending
                          ? null
                          : () => ref
                                .read(coursePurchaseControllerProvider.notifier)
                                .buy(
                                  course: course,
                                  childId: selected.id,
                                  product: product,
                                ),
                      icon: (flow?.busy ?? false)
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_open_rounded),
                      label: Text(
                        selected == null
                            ? l.learnBuy
                            : l.learnBuyForChild(
                                selected.name,
                                product?.price ?? '',
                              ),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          AppSizes.minTouchTarget,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(l.learnPurchaseNote, style: context.type.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SectionHeader(title: l.learnLessons),
                  for (final lesson in d.lessons)
                    AppListTile(
                      leading: CircleAvatar(child: Text('${lesson.position}')),
                      title: lesson.title,
                      subtitle: lesson.isPreview
                          ? l.learnFreePreview
                          : lesson.summary,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  const _PriceLine({
    required this.productId,
    required this.products,
    required this.product,
  });
  final String? productId;
  final AsyncValue<Map<String, StoreProduct>>? products;
  final StoreProduct? product;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (productId == null) {
      return NoticeBanner(tone: AppTone.warning, message: l.learnNotOnSale);
    }
    if (products == null || products!.isLoading) {
      return const LinearProgressIndicator();
    }
    if (product == null) {
      return NoticeBanner(
        tone: AppTone.warning,
        message: l.learnStoreUnavailable,
      );
    }
    return Text(
      l.learnStorePrice(product!.price),
      style: context.type.titleMedium,
    );
  }
}

class _FlowNotice extends StatelessWidget {
  const _FlowNotice({required this.flow, required this.childName});
  final PurchaseFlow flow;
  final String childName;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (tone, text) = switch (flow.phase) {
      PurchasePhase.preparing ||
      PurchasePhase.inStore => (AppTone.info, l.learnFlowInStore),
      PurchasePhase.verifying => (AppTone.info, l.learnFlowVerifying),
      PurchasePhase.pending => (AppTone.warning, l.learnFlowPending),
      PurchasePhase.done => (AppTone.success, l.learnFlowDone(childName)),
      PurchasePhase.cancelled => (AppTone.neutral, l.learnFlowCancelled),
      PurchasePhase.failed => (
        AppTone.danger,
        l.learnFlowFailed(flow.message ?? ''),
      ),
      PurchasePhase.idle => (AppTone.neutral, ''),
    };
    if (text.isEmpty) return const SizedBox.shrink();
    return NoticeBanner(tone: tone, message: text, liveRegion: true);
  }
}
