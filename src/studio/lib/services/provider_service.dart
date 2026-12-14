import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:quanttide_consult/quanttide_consult.dart';

/// 方案数据面客户端：实现标准库 `SolutionRepository` Port。
///
/// 读公开；写要身份云 Bearer 令牌，令牌缺了就说清楚，不发注定 401 的请求。
class ProviderService implements SolutionRepository {
  /// 构造客户端。
  ProviderService({required this.baseUrl, this.token, http.Client? client})
    : _client = client ?? http.Client();

  /// provider 基址。
  final String baseUrl;

  /// 登录拿到的令牌；读公开不传，写操作缺令牌直接报错。
  final String? token;

  final http.Client _client;

  /// 带令牌的写请求头：没登录就不发请求，免得发一个注定 401 的请求。
  Map<String, String> _writeHeaders() {
    final value = token;
    if (value == null || value.isEmpty) {
      throw const RepositoryRejectedError('写操作要登录身份云');
    }
    return {
      'Authorization': 'Bearer $value',
      'Content-Type': 'application/json; charset=utf-8',
    };
  }

  @override
  Future<List<Solution>> list({String? parent}) async {
    final query = parent == null || parent.isEmpty ? null : {'parent': parent};
    final res = await _send(
      () => _client.get(_uri('/solutions', query: query)),
    );
    if (res.statusCode != 200) {
      throw _error(res);
    }
    return _decodeList(res.body);
  }

  @override
  Future<Solution?> get(String id) async {
    final res = await _send(() => _client.get(_uri('/solutions/$id')));
    if (res.statusCode == 404) {
      return null;
    }
    if (res.statusCode != 200) {
      throw _error(res);
    }
    return _decodeOne(res.body);
  }

  @override
  Future<Solution> create(Solution solution) async {
    final res = await _send(
      () => _client.post(
        _uri('/solutions'),
        headers: _writeHeaders(),
        body: jsonEncode(solution.toJson()),
      ),
    );
    _ensureSuccess(res);
    return _decodeOne(res.body);
  }

  @override
  Future<Solution> update(String id, Solution solution) async {
    final payload = Solution(
      id: id,
      name: solution.name,
      parent: solution.parent,
      title: solution.title,
      description: solution.description,
      content: solution.content,
    );
    final res = await _send(
      () => _client.put(
        _uri('/solutions/$id'),
        headers: _writeHeaders(),
        body: jsonEncode(payload.toJson()),
      ),
    );
    if (res.statusCode == 404) {
      throw RepositoryNotFoundError(id);
    }
    _ensureSuccess(res);
    return _decodeOne(res.body);
  }

  @override
  Future<void> delete(String id) async {
    final res = await _send(
      () => _client.delete(
        _uri('/solutions/$id'),
        headers: _writeHeaders(),
      ),
    );
    if (res.statusCode == 404) {
      throw RepositoryNotFoundError(id);
    }
    _ensureSuccess(res);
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

  void _ensureSuccess(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw _error(res);
    }
  }

  List<Solution> _decodeList(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! List) {
        throw const FormatException('响应不是方案数组');
      }
      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('清单里有不是对象的条目');
        }
        return Solution.fromJson(item);
      }).toList(growable: false);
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
