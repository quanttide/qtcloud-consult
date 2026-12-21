import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/consultation.dart';

/// 咨询清单仓储 Port。
abstract interface class ConsultationRepository {
  /// 列咨询单；按状态或关联方案过滤时可传参数。
  Future<List<Consultation>> list({String? status, String? solution});
}

/// 咨询清单读不出来时抛出，页面按文案展示。
class ConsultationException implements Exception {
  /// 构造错误。
  const ConsultationException(this.message);

  /// 给人看的错误文案。
  final String message;

  @override
  String toString() => message;
}

/// 对着 provider `/consultations` 的 HTTP 仓储。
class HttpConsultationRepository implements ConsultationRepository {
  /// 构造仓储。
  HttpConsultationRepository({
    required this.baseUrl,
    this.token,
    http.Client? client,
  }) : _client = client ?? http.Client();

  /// provider 基址。
  final String baseUrl;

  /// 登录令牌；读公开，这里只读，令牌可空。
  final String? token;

  final http.Client _client;

  Map<String, String> get _headers {
    final value = token;
    if (value == null || value.isEmpty) {
      return const {};
    }
    return {'Authorization': 'Bearer $value'};
  }

  @override
  Future<List<Consultation>> list({String? status, String? solution}) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    if (solution != null && solution.isNotEmpty) {
      query['solution'] = solution;
    }

    final http.Response res;
    try {
      res = await _client.get(_uri('/consultations', query), headers: _headers);
    } catch (error) {
      throw ConsultationException('咨询清单拉不到：$error');
    }
    if (res.statusCode != 200) {
      throw ConsultationException('咨询清单拉不到（${res.statusCode}）');
    }
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is! List) {
        throw const FormatException('响应不是咨询数组');
      }
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) Consultation.fromJson(item),
      ];
    } catch (error) {
      throw ConsultationException('咨询清单读不出来：$error');
    }
  }

  Uri _uri(String path, Map<String, String> query) {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base$path');
    if (query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }
}
