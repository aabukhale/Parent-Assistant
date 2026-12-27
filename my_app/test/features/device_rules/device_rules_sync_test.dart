import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/api/api_client.dart';
import 'package:my_app/core/api/api_envelope.dart';
import 'package:my_app/features/device_rules/application/device_rules_sync.dart';
import 'package:my_app/features/device_rules/application/native_enforcement.dart';

import '../../support/memory_offline_cache.dart';

/// Server double: the policy version the parent last saved.
class _Server extends ApiClient {
  _Server() : super(Dio());

  int version = 1;
  final reports = <Map<String, Object?>>[];

  @override
  Future<ApiEnvelope> get(
    String path, {
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    if (path == '/child/device-policy') {
      return ApiEnvelope.fromJson({
        'success': true,
        'data': {'version': version, 'restrict_now': version.isOdd ? {} : null},
      });
    }
    return ApiEnvelope.fromJson({'success': true, 'data': <Object>[]});
  }

  @override
  Future<ApiEnvelope> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) async {
    if (body is Map) reports.add(body.cast<String, Object?>());
    return ApiEnvelope.fromJson({'success': true, 'data': <String, Object>{}});
  }
}

/// Native double whose apply() can be held open to simulate the gap
/// between fetching a policy and the OS applying it.
class _Native extends NativeEnforcement {
  _Native();

  final applied = <int>[];
  Completer<void>? hold;

  @override
  Future<Map<String, String>> capabilities() async => {
    'app_blocking': 'available',
  };

  @override
  Future<({String status, List<Map<String, String>> results, String? error})>
  apply(Map<String, dynamic> policy) async {
    final gate = hold;
    if (gate != null) await gate.future;
    applied.add((policy['version'] as num).toInt());
    return (
      status: 'applied',
      results: const <Map<String, String>>[],
      error: null,
    );
  }

  @override
  Future<bool> verify(int version) async => true;

  @override
  Future<List<Map<String, String>>> installedApps() async => const [];
}

void main() {
  test(
    'a trigger during a running sync is not dropped: rapid lock → unlock ends unlocked',
    () async {
      final server = _Server();
      final native = _Native()..hold = Completer<void>();
      final sync = DeviceRulesSync(
        server,
        MemoryOfflineCache(),
        'child_x',
        native,
      );

      // Push for v1 (lock) starts a sync that fetches v1, then waits on the OS.
      final first = sync.sync();
      await Future<void>.delayed(Duration.zero);
      expect(sync.isSyncing, isTrue);

      // Parent unlocks (v2) and the push arrives while v1 is still applying.
      server.version = 2;
      final second = sync.sync();
      final third = sync.sync(); // duplicate push — collapses into one pass

      native.hold!.complete();
      native.hold = null;
      await Future.wait([first, second, third]);

      expect(native.applied, [1, 2], reason: 'exactly one extra pass');
      final lastApplied = server.reports.lastWhere(
        (r) => r['applied_version'] != null,
      );
      expect(lastApplied['applied_version'], 2);
      expect(sync.isSyncing, isFalse);
    },
  );

  test('an older policy never replaces a newer applied one', () async {
    final server = _Server()..version = 4;
    final native = _Native();
    final sync = DeviceRulesSync(
      server,
      MemoryOfflineCache(),
      'child_x',
      native,
    );
    await sync.sync();
    expect(native.applied, [4]);

    // A stale cache/server replica answers with v3 (out-of-order delivery).
    server.version = 3;
    await sync.sync();
    expect(native.applied, [4], reason: 'v3 is not applied over v4');
    expect(server.reports.last['received_version'], 4);
  });
}
