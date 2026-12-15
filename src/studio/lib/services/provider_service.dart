import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:quanttide_consult/quanttide_consult.dart';

/// 方案数据面客户端：实现标准库的 `SolutionRepository` 读写 Port。
///
/// 读公开；写要登录令牌，随请求带 `Authorization: Bearer`。
class ProviderService implements SolutionRepository {
  /// 构造客户端。
  ProviderService({required this.baseUrl, this.token, http.Client? client})
    : _client = client ?? http.Client();

  /// provider 基址。
  final String baseUrl;

  /// 登录拿到的令牌；为空按匿名发。
  final String? token;

  final http.Client _client;

  /// 最近一次读到的各方案 ETag：条件更新时随 PUT 发 If-Match，避免覆盖别人的改动。
  final Map<String, String> _etags = {};

  /// 方案当前版本标识；没读过就是 null。
  String? etagOf(String id) => _etags[id];

  void _rememberETag(String id, http.Response res) {
    final value = res.headers['etag'];
    if (value == null || value.isEmpty) {
      _etags.remove(id);
    } else {
      _etags[id] = value;
    }
  }

  /// 带令牌的请求头：没登录就不加，免得发一个假的 Bearer。
  Map<String, String> get _headers {
    final value = token;
    if (value == null || value.isEmpty) {
      return const {};
    }
    return {'Authorization': 'Bearer $value'};
  }

  Map<String, String> get _jsonHeaders => {
    ..._headers,
    'Content-Type': 'application/json; charset=utf-8',
  };

  @override
  Future<List<Solution>> list({String? parent}) async {
    final query = parent == null || parent.isEmpty ? null : {'parent': parent};
    final res = await _send(
      () => _client.get(_uri('/solutions', query: query), headers: _headers),
    );
    if (res.statusCode != 200) {
      throw _error(res);
    }
    return _decodeList(res.body);
  }

  @override
  Future<Solution?> get(String id) async {
    final res = await _send(
      () => _client.get(_uri('/solutions/$id'), headers: _headers),
    );
    if (res.statusCode == 404) {
      return null;
    }
    if (res.statusCode != 200) {
      throw _error(res);
    }
    _rememberETag(id, res);
    return _decodeOne(res.body);
  }

  @override
  Future<Solution> create(Solution solution) async {
    final res = await _send(
      () => _client.post(
        _uri('/solutions'),
        headers: _jsonHeaders,
        body: jsonEncode(solution.toJson()),
      ),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw _error(res);
    }
    final created = _decodeOne(res.body);
    _rememberETag(created.id, res);
    return created;
  }

  /// 整条替换；默认带最近一次读到的 ETag 做条件更新。
  ///
  /// 远端先被别人改过时服务端回 412，转成带状态码的 `RepositoryRejectedError`；
  /// 调用方确认要覆盖时传 `force: true`，不发 If-Match（无条件替换）。
  @override
  Future<Solution> update(
    String id,
    Solution solution, {
    bool force = false,
  }) async {
    final etag = force ? null : _etags[id];
    final res = await _send(
      () => _client.put(
        _uri('/solutions/$id'),
        headers: {..._jsonHeaders, 'If-Match': ?etag},
        body: jsonEncode(solution.toJson()),
      ),
    );
    if (res.statusCode == 404) {
      throw RepositoryNotFoundError(id);
    }
    if (res.statusCode != 200) {
      throw _error(res);
    }
    _rememberETag(id, res);
    return _decodeOne(res.body);
  }

  @override
  Future<void> delete(String id) async {
    final res = await _send(
      () => _client.delete(_uri('/solutions/$id'), headers: _headers),
    );
    if (res.statusCode == 404) {
      throw RepositoryNotFoundError(id);
    }
    if (res.statusCode != 200) {
      throw _error(res);
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } on RepositoryError {
      rethrow;
    } catch (error) {
      throw RepositoryUnavailableError('$error');
    }
  }

  List<Solution> _decodeList(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! List) {
        throw const FormatException('响应不是方案数组');
      }
      return decoded
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('清单里有不是对象的条目');
            }
            return Solution.fromJson(item);
          })
          .toList(growable: false);
    } catch (error) {
      throw RepositoryUnavailableError('数据面给的清单读不出来：$error');
    }
  }

  Solution _decodeOne(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('响应不是方案对象');
      }
      return Solution.fromJson(decoded);
    } catch (error) {
      throw RepositoryUnavailableError('数据面给的方案读不出来：$error');
    }
  }

  Uri _uri(String path, {Map<String, String>? query}) {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  RepositoryRejectedError _error(http.Response res) {
    return RepositoryRejectedError(_message(res), status: res.statusCode);
  }

  String _message(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final error = body['error'];
        if (error is Map<String, dynamic>) {
          final message = error['message'];
          if (message is String && message.isNotEmpty) {
            return message;
          }
        }
      }
    } on FormatException {
      // 错误体不是 JSON 时按状态码回，不掩盖原始失败。
    }
    return '请求失败（${res.statusCode}）';
  }
}
