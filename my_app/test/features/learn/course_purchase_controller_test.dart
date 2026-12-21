import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/api_exception.dart';
import 'package:my_app/features/learn/data/learn_models.dart';
import 'package:my_app/features/learn/data/learn_repository.dart';
import 'package:my_app/features/learn/purchase/course_purchase_controller.dart';
import 'package:my_app/features/learn/purchase/store_gateway.dart';

import '../../support/fake_api_client.dart';
import '../../support/memory_offline_cache.dart';

class _Store implements StoreGateway {
  final updatesCtrl = StreamController<List<StorePurchase>>.broadcast();
  final bought = <String>[];
  final completed = <StorePurchase>[];

  @override
  Future<bool> buy(StoreProduct product, {required String accountToken}) async {
    bought.add(accountToken);
    return true;
  }

  @override
  Future<void> complete(StorePurchase purchase) async =>
      completed.add(purchase);

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Map<String, StoreProduct>> products(Set<String> ids) async => {
    for (final i in ids) i: StoreProduct(id: i, price: '\$2.99'),
  };

  @override
  Stream<List<StorePurchase>> get updates => updatesCtrl.stream;
}

const _course = CourseSummary(
  id: 'c1',
  title: 'Money Smart Kids',
  description: null,
  icon: null,
  isFree: false,
  lessonCount: 4,
  minutes: 20,
  appleProductId: 'mamily.course.money_smart',
  googleProductId: 'mamily.course.money_smart',
);

Map<String, Object?> _purchase(String status) => {
  'id': 'p1',
  'course_id': 'c1',
  'child_id': 'sara',
  'platform': 'android',
  'product_id': 'mamily.course.money_smart',
  'account_token': '11111111-1111-4111-8111-111111111111',
  'status': status,
};

StorePurchase _tx(StorePurchaseStatus s) => StorePurchase(
  productId: 'mamily.course.money_smart',
  status: s,
  transactionId: 'GPA.1',
  serverVerificationData: 'token-1',
);

void main() {
  const product = StoreProduct(
    id: 'mamily.course.money_smart',
    price: '\$2.99',
  );

  test('double tap creates one intent and opens the store once', () async {
    final hold = Completer<void>();
    final client = FakeApiClient((m, p, b) => _purchase('pending'));
    final store = _Store();
    var refreshed = 0;
    final c = CoursePurchaseController(
      ParentLearnApi(client, 'f1'),
      store,
      MemoryOfflineCache(),
      () => refreshed++,
    );
    final a = c.buy(course: _course, childId: 'sara', product: product);
    final b = c.buy(course: _course, childId: 'sara', product: product);
    await Future.wait([a, b]);
    hold.complete();
    expect(
      client.calls.where((x) => x.$2 == '/families/f1/course-purchases').length,
      1,
    );
    expect(store.bought, ['11111111-1111-4111-8111-111111111111']);
    expect(c.state[purchaseKey('c1', 'sara')]!.phase, PurchasePhase.inStore);
  });

  test(
    'a store purchase is finished only after the server verified it',
    () async {
      var verify = 'verified';
      final client = FakeApiClient(
        (m, p, b) =>
            p.endsWith('/verify') ? _purchase(verify) : _purchase('pending'),
      );
      final store = _Store();
      var refreshed = 0;
      final c = CoursePurchaseController(
        ParentLearnApi(client, 'f1'),
        store,
        MemoryOfflineCache(),
        () => refreshed++,
      );
      await c.buy(course: _course, childId: 'sara', product: product);

      // Ask to Buy: pending → nothing finished, nothing unlocked.
      await c.handle(_tx(StorePurchaseStatus.pending));
      expect(c.state[purchaseKey('c1', 'sara')]!.phase, PurchasePhase.pending);
      expect(store.completed, isEmpty);

      await c.handle(_tx(StorePurchaseStatus.purchased));
      expect(store.completed, hasLength(1));
      expect(refreshed, 1);
      expect(c.state[purchaseKey('c1', 'sara')]!.phase, PurchasePhase.done);
      final verifyBody =
          client.calls.lastWhere((x) => x.$2.endsWith('/verify')).$3! as Map;
      expect(verifyBody['purchase_token'], 'token-1');
      verify = 'verified';
    },
  );

  test(
    'failed verification never finishes the transaction (store retries / refunds)',
    () async {
      final client = FakeApiClient((m, p, b) {
        if (p.endsWith('/verify')) {
          throw apiError(
            ApiErrorKind.unavailable,
            'Could not reach Google Play.',
          );
        }
        return _purchase('pending');
      });
      final store = _Store();
      final c = CoursePurchaseController(
        ParentLearnApi(client, 'f1'),
        store,
        MemoryOfflineCache(),
        () {},
      );
      await c.buy(course: _course, childId: 'sara', product: product);
      await c.handle(_tx(StorePurchaseStatus.purchased));
      expect(store.completed, isEmpty);
      expect(c.state[purchaseKey('c1', 'sara')]!.phase, PurchasePhase.failed);
    },
  );

  test(
    'cancel in the store cancels the intent; reinstall uses server restore',
    () async {
      final client = FakeApiClient(
        (m, p, b) => p.endsWith('/restore')
            ? {
                'results': [
                  {'index': 0, ..._purchase('verified')},
                ],
              }
            : _purchase('pending'),
      );
      final store = _Store();
      var refreshed = 0;
      final c = CoursePurchaseController(
        ParentLearnApi(client, 'f1'),
        store,
        MemoryOfflineCache(),
        () => refreshed++,
      );
      await c.buy(course: _course, childId: 'sara', product: product);
      await c.handle(_tx(StorePurchaseStatus.canceled));
      expect(client.calls.any((x) => x.$2.endsWith('/p1/cancel')), isTrue);
      expect(
        c.state[purchaseKey('c1', 'sara')]!.phase,
        PurchasePhase.cancelled,
      );

      // Fresh install: no local intent; the store re-delivers the purchase.
      final fresh = CoursePurchaseController(
        ParentLearnApi(client, 'f1'),
        store,
        MemoryOfflineCache(),
        () => refreshed++,
      );
      await fresh.handle(_tx(StorePurchaseStatus.restored));
      expect(client.calls.last.$2, '/families/f1/course-purchases/restore');
      expect(refreshed, 1);
    },
  );

  test('no store product → no intent, honest failure', () async {
    final client = FakeApiClient((m, p, b) => _purchase('pending'));
    final c = CoursePurchaseController(
      ParentLearnApi(client, 'f1'),
      _Store(),
      MemoryOfflineCache(),
      () {},
    );
    await c.buy(course: _course, childId: 'sara', product: null);
    expect(client.calls, isEmpty);
    expect(c.state[purchaseKey('c1', 'sara')]!.message, 'store_unavailable');
  });
}
