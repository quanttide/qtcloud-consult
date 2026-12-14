import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/services/provider_service.dart';

const List<Map<String, String>> _solutions = [
  {
    'id': '00000000-0000-4000-8000-000000000001',
    'name': 'vibe-coding',
    'parent': '',
    'title': 'AI 编程',
    'description': '新员工照着手册把仓库跑起来。',
    'content': '## 反馈\n\n仓库要能跑。',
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
      body is String ? body : jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });
  return ProviderService(baseUrl: baseUrl, client: client);
}

void main() {
  test('列出方案，顶层 parent 归 null，子方案带 parent', () async {
    final solutions = await _service(status: 200, body: _solutions).list();

    expect(solutions, hasLength(2));
    expect(solutions.first.title, 'AI 编程');
    expect(solutions.first.parent, isNull);
    expect(solutions.last.parent, 'software-engineering');
  });

  test('基址末尾带斜杠也能拼出正确路径', () async {
    final solutions = await _service(
      status: 200,
      body: _solutions,
      baseUrl: 'http://provider.test/',
    ).list();

    expect(solutions, hasLength(2));
  });

  test('parent 过滤走查询参数', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/solutions');
      expect(request.url.queryParameters, {'parent': 'software-engineering'});
      return http.Response(
        jsonEncode(_solutions),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );

    expect(await service.list(parent: 'software-engineering'), hasLength(2));
  });

  test('非 200 收成 RepositoryRejectedError，带状态码与服务端 message', () async {
    final service = _service(
      status: 503,
      body: {
        'error': {'code': 'internal', 'message': '服务内部错误'},
      },
    );

    expect(
      service.list(),
      throwsA(
        isA<RepositoryRejectedError>()
            .having((e) => e.status, 'status', 503)
            .having((e) => e.message, 'message', '服务内部错误'),
      ),
    );
  });

  test('错误体不是 JSON 时按状态码回话', () async {
    final service = _service(status: 502, body: 'gateway down');

    expect(
      service.list(),
      throwsA(
        isA<RepositoryRejectedError>()
            .having((e) => e.status, 'status', 502)
            .having((e) => e.message, 'message', '请求失败（502）'),
      ),
    );
  });

  test('清单读不出来转 RepositoryUnavailableError', () async {
    final service = _service(status: 200, body: {'not': 'a list'});

    expect(service.list(), throwsA(isA<RepositoryUnavailableError>()));
  });

  test('get 404 回 null，其余错误照报', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      expect(request.url.path, '/solutions/abc');
      if (calls == 1) {
        return http.Response(
          '{"error":{"message":"方案不存在"}}',
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        '{"error":{"message":"服务不可用"}}',
        503,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );

    expect(await service.get('abc'), isNull);
    await expectLater(
      service.get('abc'),
      throwsA(
        isA<RepositoryRejectedError>().having((e) => e.status, 'status', 503),
      ),
    );
  });

  test('写操作缺令牌直接拒绝，不发请求', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return http.Response('{}', 200);
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );

    await expectLater(
      service.create(
        const Solution(
          id: '',
          name: 'vibe-coding',
          title: 'AI 编程',
          description: '',
          content: '## 反馈\n',
        ),
      ),
      throwsA(isA<RepositoryRejectedError>()),
    );
    expect(called, isFalse);
  });

  test('带令牌新建与更新走写法，404 转 RepositoryNotFoundError', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.method == 'DELETE') {
        return http.Response(
          '{"error":{"message":"方案不存在"}}',
          404,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode({
          'id': '00000000-0000-4000-8000-000000000001',
          'name': 'vibe-coding',
          'title': 'AI 编程',
          'description': '',
          'content': '## 反馈\n',
        }),
        request.method == 'POST' ? 201 : 200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const input = Solution(
      id: '',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '## 反馈\n',
    );

    final created = await service.create(input);
    expect(created.id, '00000000-0000-4000-8000-000000000001');
    expect(requests.last.method, 'POST');
    expect(requests.last.headers['Authorization'], 'Bearer qtpat_test');
    expect(jsonDecode(requests.last.body), input.toJson());

    final updated = await service.update(created.id, input);
    expect(updated.id, created.id);
    expect(requests.last.method, 'PUT');
    expect(requests.last.headers['Authorization'], 'Bearer qtpat_test');
    expect(jsonDecode(requests.last.body)['id'], created.id);

    await expectLater(
      service.delete(created.id),
      throwsA(
        isA<RepositoryNotFoundError>().having((e) => e.id, 'id', created.id),
      ),
    );
  });

  test('网络失败转 RepositoryUnavailableError', () async {
    final client = MockClient((_) async {
      throw http.ClientException('connection refused');
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );

    expect(service.list(), throwsA(isA<RepositoryUnavailableError>()));
  });
}
