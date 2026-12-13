// 身份云客户端：账号密码换令牌。
//
// 端点（qtcloud-auth，OAuth2 password 模式）：
//   POST /oauth/token  form: grant_type=password&username=&password=
//   → {"access_token": "...", "token_type": "Bearer", ...}
// 返回的 token 用于访问 provider 的写接口（Authorization: Bearer）。
import 'dart:convert';

import 'package:http/http.dart' as http;

/// 登录失败：把人话文案带出来，页面直接显示。
class AuthException implements Exception {
  /// 构造错误。
  const AuthException(this.message);

  /// 给人看的错误文案。
  final String message;

  @override
  String toString() => message;
}

/// 身份云客户端：只管登录换令牌，不存状态。
class AuthClient {
  /// 构造客户端。
  AuthClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  /// 身份云基址，形如 `https://api.quanttide.com/qtcloud-auth`。
  final String baseUrl;

  final http.Client _client;

  /// 账号密码登录，返回 access token。
  Future<String> login({
    required String username,
    required String password,
  }) async {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final res = await _client.post(
      Uri.parse('$base/oauth/token'),
      body: {
        'grant_type': 'password',
        'username': username,
        'password': password,
      },
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
    );

    if (res.statusCode != 200) {
      throw AuthException('登录失败（${res.statusCode}）：${_message(res.body)}');
    }
    final body = jsonDecode(res.body);
    if (body is! Map<String, dynamic>) {
      throw const AuthException('登录响应不是对象');
    }
    final token = body['access_token'];
    if (token is! String || token.isEmpty) {
      throw const AuthException('登录响应缺少 access_token');
    }
    return token;
  }

  /// 从错误体里取 `error_description` 或 `error`，取不到给原文。
  String _message(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        for (final key in const ['error_description', 'error', 'message']) {
          final value = decoded[key];
          if (value is String && value.isNotEmpty) {
            return value;
          }
        }
      }
    } on FormatException {
      // 不是 JSON 就给原文，不掩盖服务端的说法。
    }
    return body.isEmpty ? '无响应体' : body;
  }
}
