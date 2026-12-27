import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// A store product with the price exactly as the store formats it.
class StoreProduct {
  const StoreProduct({required this.id, required this.price, this.raw});
  final String id;
  final String price;
  final Object? raw;
}

enum StorePurchaseStatus { pending, purchased, restored, canceled, error }

class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.status,
    this.transactionId,
    this.serverVerificationData,
    this.error,
    this.raw,
  });

  final String productId;
  final StorePurchaseStatus status;

  /// iOS: StoreKit transaction id. Android: order id (may be null).
  final String? transactionId;

  /// iOS (StoreKit 2): signed transaction JWS. Android: purchase token.
  final String? serverVerificationData;
  final String? error;
  final Object? raw;
}

/// Thin seam over `in_app_purchase` so the purchase flow can be tested
/// without a store.
abstract class StoreGateway {
  Future<bool> isAvailable();
  Future<Map<String, StoreProduct>> products(Set<String> ids);

  /// Starts the store's purchase sheet. [accountToken] is the server's UUID
  /// for this intent: StoreKit appAccountToken / Play obfuscatedAccountId.
  Future<bool> buy(StoreProduct product, {required String accountToken});
  Stream<List<StorePurchase>> get updates;

  /// Finish (iOS) / acknowledge (Android) — only after the server verified.
  Future<void> complete(StorePurchase purchase);
}

class InAppPurchaseGateway implements StoreGateway {
  InAppPurchaseGateway([InAppPurchase? iap])
    : _iap = iap ?? InAppPurchase.instance;
  final InAppPurchase _iap;

  @override
  Future<bool> isAvailable() async {
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Map<String, StoreProduct>> products(Set<String> ids) async {
    if (ids.isEmpty || !await isAvailable()) return const {};
    final r = await _iap.queryProductDetails(ids);
    return {
      for (final p in r.productDetails)
        p.id: StoreProduct(id: p.id, price: p.price, raw: p),
    };
  }

  @override
  Future<bool> buy(StoreProduct product, {required String accountToken}) {
    final details = product.raw! as ProductDetails;
    // Consumable: the same course can be bought again for a sibling. The
    // server keeps each child's access (and is what "restore" reads).
    // Android consumption is done by the server after verification.
    return _iap.buyConsumable(
      purchaseParam: PurchaseParam(
        productDetails: details,
        applicationUserName: accountToken,
      ),
      autoConsume: false,
    );
  }

  @override
  Stream<List<StorePurchase>> get updates => _iap.purchaseStream.map(
    (list) => [
      for (final p in list)
        StorePurchase(
          productId: p.productID,
          status: switch (p.status) {
            PurchaseStatus.pending => StorePurchaseStatus.pending,
            PurchaseStatus.purchased => StorePurchaseStatus.purchased,
            PurchaseStatus.restored => StorePurchaseStatus.restored,
            PurchaseStatus.canceled => StorePurchaseStatus.canceled,
            PurchaseStatus.error => StorePurchaseStatus.error,
          },
          transactionId: p.purchaseID,
          serverVerificationData: p.verificationData.serverVerificationData,
          error: p.error?.message,
          raw: p,
        ),
    ],
  );

  @override
  Future<void> complete(StorePurchase purchase) async {
    final p = purchase.raw;
    if (p is! PurchaseDetails || !p.pendingCompletePurchase) return;
    try {
      await _iap.completePurchase(p);
    } catch (e) {
      // Android: already consumed (and so acknowledged) by the server.
      debugPrint('completePurchase: ${e.runtimeType}');
    }
  }
}
