import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/solution.dart';

/// provider 接口错误：HTTP 状态码 + 服务端 `error.message`。
class ProviderException implements Exception {
  /// 构造错误。
  const ProviderException(this.status, this.message);

  /// HTTP 状态码；本地解析失败时为 0。
  final int status;

  /// 给人看的错误文案。
  final String message;

  @override
  String toString() => message;
}

/// 方案数据面客户端。读公开；写要身份云 Bearer。
class ProviderService {
  /// 构造客户端。
  ProviderService({required this.baseUrl, this.token, http.Client? client})
    : _client = client ?? http.Client();

  /// provider 基址。
  final String baseUrl;

  /// 登录拿到的令牌；为空按匿名发，写接口会被 401 挡住。
  final String? token;

  final http.Client _client;

  /// 带令牌的请求头：没登录就不加，免得发一个假的 Bearer。
  Map<String, String> get _headers =>
      token == null || token!.isEmpty
      ? const {}
      : {'Authorization': 'Bearer $token'};

  /// 列方案：`GET /solutions`，服务端已按 `name` 排好。
  Future<List<Solution>> fetchSolutions() async {
    final res = await _client.get(_uri('/solutions'), headers: _headers);
    if (res.statusCode != 200) {
      throw _error(res);
    }
    final body = jsonDecode(res.body);
    if (body is! List) {
      throw const ProviderException(0, '响应不是方案数组');
    }
    return body
        .map((item) => Solution.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Uri _uri(String path) {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$base$path');
  }

  ProviderException _error(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final error = body['error'];
        if (error is Map<String, dynamic>) {
          final message = error['message'];
          if (message is String && message.isNotEmpty) {
            return ProviderException(res.statusCode, message);
          }
        }
      }
    } on FormatException {
      // 错误体不是 JSON 时按状态码回，不掩盖原始失败。
    }
    return ProviderException(res.statusCode, '请求失败（${res.statusCode}）');
  }
}
