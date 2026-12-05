import 'package:dio/dio.dart';
import 'package:my_app/core/api/api_client.dart';
import 'package:my_app/core/api/api_envelope.dart';
import 'package:my_app/core/errors/api_exception.dart';

typedef FakeHandler =
    Object? Function(String method, String path, Object? body);

/// ApiClient double: [handler] returns the `data` payload, or throws an
/// [ApiException] to simulate a server error.
class FakeApiClient extends ApiClient {
  FakeApiClient(this.handler) : super(Dio());

  final FakeHandler handler;
  final calls = <(String, String, Object?)>[];

  Future<ApiEnvelope> _do(String m, String p, Object? b) async {
    calls.add((m, p, b));
    final data = handler(m, p, b);
    return ApiEnvelope.fromJson({'success': true, 'data': data});
  }

  @override
  Future<ApiEnvelope> get(
    String path, {
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) => _do('GET', path, query);

  @override
  Future<ApiEnvelope> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    CancelToken? cancelToken,
  }) => _do('POST', path, body);
}

ApiException apiError(ApiErrorKind kind, [String? message]) =>
    ApiException(kind: kind, rawMessage: message);
