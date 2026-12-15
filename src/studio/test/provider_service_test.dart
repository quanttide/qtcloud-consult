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

  test('带令牌读请求随带 Bearer，无令牌则匿名', () async {
    final authorizations = <String?>[];
    final client = MockClient((request) async {
      authorizations.add(request.headers['Authorization']);
      return http.Response(
        jsonEncode(_solutions),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final withToken = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    await withToken.list();
    expect(authorizations.last, 'Bearer qtpat_test');

    final anonymous = ProviderService(
      baseUrl: 'http://provider.test',
      client: client,
    );
    await anonymous.list();
    expect(authorizations.last, isNull);
  });

  test('update 走 PUT /solutions/{id}，带 Bearer 与完整 JSON', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'id': '00000000-0000-4000-8000-000000000001',
          'name': 'vibe-coding',
          'title': 'AI 编程 2',
          'description': '新摘要',
          'content': '新正文',
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程 2',
      description: '新摘要',
      content: '新正文',
    );

    final saved = await service.update(solution.id, solution);

    expect(saved.title, 'AI 编程 2');
    expect(requests, hasLength(1));
    expect(requests.single.method, 'PUT');
    expect(requests.single.url.path, '/solutions/${solution.id}');
    expect(requests.single.headers['Authorization'], 'Bearer qtpat_test');
    expect(
      requests.single.headers['Content-Type'],
      contains('application/json'),
    );
    expect(jsonDecode(requests.single.body), solution.toJson());
  });

  test('update 404 收成 RepositoryNotFoundError', () async {
    final client = MockClient((_) async {
      return http.Response(
        '{"error":{"message":"方案不存在"}}',
        404,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '正文',
    );

    await expectLater(
      service.update(solution.id, solution),
      throwsA(
        isA<RepositoryNotFoundError>().having((e) => e.id, 'id', solution.id),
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

  test('get 记住 ETag，update 带上 If-Match；成功响应的新 ETag 接着记住', () async {
    final ifMatches = <String?>[];
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode(_solutions.first),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'etag': '"v1"',
          },
        );
      }
      ifMatches.add(request.headers['If-Match'] ?? request.headers['if-match']);
      return http.Response(
        jsonEncode(_solutions.first),
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'etag': '"v2"',
        },
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '正文',
    );

    await service.get(solution.id);
    expect(service.etagOf(solution.id), '"v1"');
    await service.update(solution.id, solution);
    expect(ifMatches, ['"v1"']);
    expect(service.etagOf(solution.id), '"v2"');
    expect(calls, 2);
  });

  test('没读过就拿不到 ETag，update 不发 If-Match', () async {
    final ifMatches = <String?>[];
    final client = MockClient((request) async {
      ifMatches.add(request.headers['If-Match'] ?? request.headers['if-match']);
      return http.Response(
        jsonEncode(_solutions.first),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '正文',
    );

    await service.update(solution.id, solution);
    expect(ifMatches, [null]);
  });

  test('412 冲突收成带状态码的 RepositoryRejectedError；force 时不发 If-Match', () async {
    final ifMatches = <String?>[];
    final client = MockClient((request) async {
      ifMatches.add(request.headers['If-Match'] ?? request.headers['if-match']);
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode(_solutions.first),
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'etag': '"v1"',
          },
        );
      }
      if (request.method == 'PUT' && ifMatches.last == '"v1"') {
        return http.Response(
          '{"error":{"code":"precondition_failed","message":"方案已被其他人修改"}}',
          412,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode(_solutions.first),
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'etag': '"v2"',
        },
      );
    });
    final service = ProviderService(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    const solution = Solution(
      id: '00000000-0000-4000-8000-000000000001',
      name: 'vibe-coding',
      title: 'AI 编程',
      description: '',
      content: '正文',
    );

    await service.get(solution.id);
    await expectLater(
      service.update(solution.id, solution),
      throwsA(
        isA<RepositoryRejectedError>()
            .having((e) => e.status, 'status', 412)
            .having((e) => e.message, 'message', '方案已被其他人修改'),
      ),
    );

    await service.update(solution.id, solution, force: true);
    expect(ifMatches, [null, '"v1"', null]);
    expect(service.etagOf(solution.id), '"v2"');
  });
}
