import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/consultation.dart';

/// 咨询清单仓储 Port：读公开，写要登录令牌。
abstract interface class ConsultationRepository {
  /// 列咨询单；按状态或关联方案过滤时可传参数。
  Future<List<Consultation>> list({String? status, String? solution});

  /// 取单条；不存在回 null。
  Future<Consultation?> get(String id);

  /// 新建一条；`id` 为空时由服务端生成。
  Future<Consultation> create(Consultation consultation);

  /// 整条替换；[force] 为 true 时不带 If-Match，用于冲突后确认覆盖。
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  });

  /// 删除一条。
  Future<void> delete(String id);
}

/// 咨询清单读不出来或写不进去时抛出，页面按文案展示。
class ConsultationException implements Exception {
  /// 构造错误。
  const ConsultationException(this.message, {this.status});

  /// 给人看的错误文案。
  final String message;

  /// 服务端状态码；网络错误等没有状态码时为 null。
  final int? status;

  /// 是不是条件更新冲突（412）。
  bool get isConflict => status == 412;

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

  /// 登录令牌；读公开，写要带它。
  final String? token;

  final http.Client _client;

  /// 最近一次读到的各咨询 ETag：条件更新时随 PUT 发 If-Match。
  final Map<String, String> _etags = {};

  /// 咨询单当前版本标识；没读过就是 null。
  String? etagOf(String id) => _etags[id];

  void _rememberETag(String id, http.Response res) {
    final value = res.headers['etag'];
    if (value == null || value.isEmpty) {
      _etags.remove(id);
    } else {
      _etags[id] = value;
    }
  }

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
  Future<List<Consultation>> list({String? status, String? solution}) async {
    final query = <String, String>{};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    if (solution != null && solution.isNotEmpty) {
      query['solution'] = solution;
    }

    final res = await _send(
      () => _client.get(_uri('/consultations', query), headers: _headers),
    );
    if (res.statusCode != 200) {
      throw _error(res);
    }
    return _decodeList(res.body);
  }

  @override
  Future<Consultation?> get(String id) async {
    final res = await _send(
      () => _client.get(_uri('/consultations/$id'), headers: _headers),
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
  Future<Consultation> create(Consultation consultation) async {
    final res = await _send(
      () => _client.post(
        _uri('/consultations'),
        headers: _jsonHeaders,
        body: jsonEncode(consultation.toJson()),
      ),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw _error(res);
    }
    final created = _decodeOne(res.body);
    _rememberETag(created.id, res);
    return created;
  }

  @override
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  }) async {
    final etag = force ? null : _etags[id];
    final res = await _send(
      () => _client.put(
        _uri('/consultations/$id'),
        headers: {..._jsonHeaders, 'If-Match': ?etag},
        body: jsonEncode(consultation.toJson()),
      ),
    );
    if (res.statusCode != 200) {
      throw _error(res);
    }
    final saved = _decodeOne(res.body);
    _rememberETag(id, res);
    return saved;
  }

  @override
  Future<void> delete(String id) async {
    final res = await _send(
      () => _client.delete(_uri('/consultations/$id'), headers: _headers),
    );
    if (res.statusCode != 200) {
      throw _error(res);
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request();
    } catch (error) {
      throw ConsultationException('咨询数据面连不上：$error');
    }
  }

  List<Consultation> _decodeList(String body) {
    try {
      final decoded = jsonDecode(body);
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

  Consultation _decodeOne(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('响应不是咨询对象');
      }
      return Consultation.fromJson(decoded);
    } catch (error) {
      throw ConsultationException('咨询单读不出来：$error');
    }
  }

  Uri _uri(String path, [Map<String, String> query = const {}]) {
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$base$path');
    if (query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  ConsultationException _error(http.Response res) {
    return ConsultationException(_message(res), status: res.statusCode);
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
