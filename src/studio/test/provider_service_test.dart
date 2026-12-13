import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/services/provider_service.dart';

const List<Map<String, String>> _solutions = [
  {
    'id': '00000000-0000-4000-8000-000000000001',
    'name': 'vibe-coding',
    'parent': '',
    'title': 'AI 编程',
    'description': '新员工照着手册把仓库跑起来。',
    'content': '## 需求\n\n仓库要能跑。',
  },
  {
    'id': '00000000-0000-4000-8000-000000000002',
    'name': 'software-engineering-collect',
    'parent': 'software-engineering',
    'title': '问题收集',
    'description': '',
    'content': '',
  },
];

ProviderService _service({
  required int status,
  required Object body,
  String baseUrl = 'http://provider.test',
}) {
  final client = MockClient((request) async {
    expect(request.url.path, '/solutions');
    return http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  return ProviderService(baseUrl: baseUrl, client: client);
}

void main() {
  test('列出方案，子方案带 parent', () async {
    final solutions = await _service(
      status: 200,
      body: _solutions,
    ).fetchSolutions();

    expect(solutions, hasLength(2));
    expect(solutions.first.title, 'AI 编程');
    expect(solutions.first.isChild, isFalse);
    expect(solutions.last.parent, 'software-engineering');
    expect(solutions.last.isChild, isTrue);
  });

  test('基址末尾带斜杠也能拼出正确路径', () async {
    final solutions = await _service(
      status: 200,
      body: _solutions,
      baseUrl: 'http://provider.test/',
    ).fetchSolutions();

    expect(solutions, hasLength(2));
  });

  test('非 200 取服务端 error.message', () async {
    final service = _service(
      status: 503,
      body: {
        'error': {'code': 'internal', 'message': '服务内部错误'},
      },
    );

    expect(
      service.fetchSolutions(),
      throwsA(
        isA<ProviderException>()
            .having((e) => e.status, 'status', 503)
            .having((e) => e.message, 'message', '服务内部错误'),
      ),
    );
  });

  test('错误体不是 JSON 时按状态码回话', () async {
    final client = MockClient((_) async => http.Response('gateway down', 502));
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );

    expect(
      service.fetchSolutions(),
      throwsA(
        isA<ProviderException>()
            .having((e) => e.status, 'status', 502)
            .having((e) => e.message, 'message', '请求失败（502）'),
      ),
    );
  });
}
