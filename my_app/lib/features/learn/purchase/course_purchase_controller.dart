import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/offline_cache.dart';
import '../../../core/errors/api_exception.dart';
import '../application/learn_providers.dart';
import '../data/learn_models.dart';
import '../data/learn_repository.dart';
import 'store_gateway.dart';

enum PurchasePhase {
  idle,
  preparing,
  inStore,
  pending,
  verifying,
  done,
  cancelled,
  failed,
}

class PurchaseFlow {
  const PurchaseFlow(this.phase, {this.message});
  final PurchasePhase phase;
  final String? message;

  bool get busy => const {
    PurchasePhase.preparing,
    PurchasePhase.inStore,
    PurchasePhase.verifying,
  }.contains(phase);
}

String purchaseKey(String courseId, String childId) => '$courseId/$childId';

String storePlatform() =>
    defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

/// Parent purchase flow for one child:
///   intent (server) → store sheet → store update → server verifies with
///   the store → finish the store transaction → access shows for that child.
///
/// Access is never granted on the device. Unverified transactions are left
/// unfinished, so the store re-delivers them (next launch, or "Restore").
/// Intents are kept locally so a purchase that completes later (Ask to Buy,
/// slow card, app killed) is matched and verified when it arrives.
class CoursePurchaseController
    extends StateNotifier<Map<String, PurchaseFlow>> {
  CoursePurchaseController(
    this._api,
    this._store,
    this._cache,
    this._onAccessChanged,
  ) : super(const {});

  final ParentLearnApi _api;
  final StoreGateway _store;
  final OfflineCache _cache;
  final void Function() _onAccessChanged;
  StreamSubscription<List<StorePurchase>>? _sub;

  static const _scope = 'course_purchases';
  static const _key = 'pending_intents';

  void start() {
    _sub ??= _store.updates.listen(_onUpdates, onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _set(String key, PurchaseFlow f) {
    if (mounted) state = {...state, key: f};
  }

  Future<List<CoursePurchaseInfo>> _intents() async {
    final v = await _cache.read(_scope, _key);
    return [
      for (final m in (v?.data as List? ?? const []).whereType<Map>())
        CoursePurchaseInfo.fromJson(m.cast<String, dynamic>()),
    ];
  }

  Future<void> _saveIntents(List<CoursePurchaseInfo> l) =>
      _cache.write(_scope, _key, [for (final i in l) i.toJson()]);

  Future<void> buy({
    required CourseSummary course,
    required String childId,
    required StoreProduct? product,
  }) async {
    final key = purchaseKey(course.id, childId);
    if (state[key]?.busy ?? false) return; // double tap
    if (product == null) {
      _set(
        key,
        const PurchaseFlow(PurchasePhase.failed, message: 'store_unavailable'),
      );
      return;
    }
    _set(key, const PurchaseFlow(PurchasePhase.preparing));
    try {
      final intent = await _api.intent(
        courseId: course.id,
        childId: childId,
        platform: storePlatform(),
      );
      final intents =
          (await _intents()).where((i) => i.id != intent.id).toList()
            ..add(intent);
      await _saveIntents(intents);
      _set(key, const PurchaseFlow(PurchasePhase.inStore));
      final started = await _store.buy(
        product,
        accountToken: intent.accountToken,
      );
      if (!started) {
        _set(
          key,
          const PurchaseFlow(PurchasePhase.failed, message: 'store_refused'),
        );
      }
    } on ApiException catch (e) {
      _set(
        key,
        PurchaseFlow(
          PurchasePhase.failed,
          message: e.rawMessage ?? e.kind.name,
        ),
      );
    } catch (e) {
      // The store throws if another purchase of this product is unfinished.
      _set(key, PurchaseFlow(PurchasePhase.failed, message: '$e'));
    }
  }

  Future<void> _onUpdates(List<StorePurchase> list) async {
    for (final p in list) {
      await handle(p);
    }
  }

  /// Visible for tests.
  Future<void> handle(StorePurchase p) async {
    final intents = await _intents();
    final intent = intents.where((i) => i.productId == p.productId).lastOrNull;
    final key = intent == null
        ? null
        : purchaseKey(intent.courseId, intent.childId);

    switch (p.status) {
      case StorePurchaseStatus.pending:
        if (key != null) _set(key, const PurchaseFlow(PurchasePhase.pending));
      case StorePurchaseStatus.canceled:
        if (intent != null) {
          await _api.cancel(intent.id).catchError((_) {});
          await _saveIntents(intents.where((i) => i.id != intent.id).toList());
          _set(key!, const PurchaseFlow(PurchasePhase.cancelled));
        }
        await _store.complete(p);
      case StorePurchaseStatus.error:
        if (key != null) {
          _set(key, PurchaseFlow(PurchasePhase.failed, message: p.error));
        }
        await _store.complete(p);
      case StorePurchaseStatus.purchased || StorePurchaseStatus.restored:
        await _verify(p, intent, intents);
    }
  }

  Map<String, Object?> _payload(StorePurchase p, CoursePurchaseInfo? intent) =>
      storePlatform() == 'ios'
      ? {
          'transaction_id': p.transactionId,
          'signed_transaction': p.serverVerificationData,
          'account_token': ?intent?.accountToken,
        }
      : {
          'purchase_token': p.serverVerificationData,
          'product_id': p.productId,
          'account_token': ?intent?.accountToken,
        };

  Future<void> _verify(
    StorePurchase p,
    CoursePurchaseInfo? intent,
    List<CoursePurchaseInfo> intents,
  ) async {
    final key = intent == null
        ? null
        : purchaseKey(intent.courseId, intent.childId);
    if (key != null) _set(key, const PurchaseFlow(PurchasePhase.verifying));
    try {
      var verified = false;
      if (intent != null) {
        final r = await _api.verify(intent.id, _payload(p, intent));
        verified = r.status == 'verified';
        if (r.status == 'pending') {
          _set(key!, const PurchaseFlow(PurchasePhase.pending));
          return; // leave unfinished; the store will update it
        }
        if (r.status == 'failed' || r.status == 'cancelled') {
          _set(
            key!,
            PurchaseFlow(PurchasePhase.failed, message: r.failureReason),
          );
        }
      } else {
        // Reinstall / another phone: the server finds the intent from the
        // store's own account token.
        final rs = await _api.restore(storePlatform(), [_payload(p, null)]);
        verified = rs.any((r) => r['status'] == 'verified');
      }
      if (verified) {
        await _store.complete(p);
        if (intent != null) {
          await _saveIntents(intents.where((i) => i.id != intent.id).toList());
          _set(key!, const PurchaseFlow(PurchasePhase.done));
        }
        _onAccessChanged();
      }
    } on ApiException catch (e) {
      // Never finish a transaction the server didn't verify: iOS keeps
      // re-delivering it (retry / Restore) and Google Play refunds an
      // unacknowledged purchase after 3 days — the parent is never charged
      // for access they didn't get.
      if (key != null) {
        _set(
          key,
          PurchaseFlow(
            PurchasePhase.failed,
            message: e.rawMessage ?? e.kind.name,
          ),
        );
      }
    }
  }
}

final storeGatewayProvider = Provider<StoreGateway>(
  (_) => InAppPurchaseGateway(),
);

final coursePurchaseControllerProvider =
    StateNotifierProvider<CoursePurchaseController, Map<String, PurchaseFlow>>((
      ref,
    ) {
      final c = CoursePurchaseController(
        ref.watch(parentLearnApiProvider),
        ref.watch(storeGatewayProvider),
        ref.watch(offlineCacheProvider),
        () => ref
          ..invalidate(parentCoursesProvider)
          ..invalidate(parentCourseProvider),
      );
      c.start();
      return c;
    });

final storeProductsProvider = FutureProvider.autoDispose
    .family<Map<String, StoreProduct>, String>((ref, idsCsv) {
      final ids = idsCsv.split(',').where((s) => s.isNotEmpty).toSet();
      return ref.watch(storeGatewayProvider).products(ids);
    });
