import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qtcloud_consult_studio/data/consultation_repository.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/state/consultations_controller.dart';

class _FakeRepo implements ConsultationRepository {
  _FakeRepo(this.items);

  final List<Consultation> items;

  @override
  Future<List<Consultation>> list({String? status, String? solution}) async =>
      items;

  @override
  Future<Consultation?> get(String id) async {
    for (final item in items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<Consultation> create(Consultation consultation) async {
    items.insert(0, consultation);
    return consultation;
  }

  @override
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  }) async {
    final index = items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      items[index] = consultation;
    }
    return consultation;
  }

  @override
  Future<void> delete(String id) async {
    items.removeWhere((item) => item.id == id);
  }
}

void main() {
  test('读 /consultations，状态与实施字段还原', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/consultations');
      return http.Response(
        jsonEncode([
          {
            'id': '00000000-0000-4000-8000-000000000001',
            'question': '新秘书怎么快速弄清职责？',
            'hope': '打开清单就知道今天跟进谁',
            'background': '邮件里散着安排',
            'status': 'in_progress',
            'solution': 'devops-engineering',
            'owner': '咨询顾问',
            'urgent': true,
            'checks': [true, false],
            'steps': ['列职责', '建入口'],
            'delivery': '清单已整理',
            'feedback': [
              {'result': 'resolved', 'note': '能按清单跟进', 'proof': '链接'},
            ],
          },
        ]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      client: client,
    );

    final list = await repo.list();

    expect(list, hasLength(1));
    final item = list.single;
    expect(item.status, ConsultationStatus.inProgress);
    expect(item.solution, 'devops-engineering');
    expect(item.owner, '咨询顾问');
    expect(item.urgent, isTrue);
    expect(item.checkedCount, 1);
    expect(item.steps, ['列职责', '建入口']);
    expect(item.delivery, '清单已整理');
    expect(item.feedback.single.note, '能按清单跟进');
  });

  test('status 与 solution 过滤走查询参数', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters, {
        'status': 'pending',
        'solution': 'devops-engineering',
      });
      return http.Response(
        '[]',
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      client: client,
    );

    expect(
      await repo.list(status: 'pending', solution: 'devops-engineering'),
      isEmpty,
    );
  });

  test('非 200 抛 ConsultationException', () async {
    final client = MockClient((_) async => http.Response('bad', 503));
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      client: client,
    );

    await expectLater(repo.list(), throwsA(isA<ConsultationException>()));
  });

  test('engagements 只留有关联方案的咨询', () async {
    final controller = ConsultationsController(
      repository: _FakeRepo([
        const Consultation(id: 'a', question: 'q1', hope: 'h1'),
        const Consultation(
          id: 'b',
          question: 'q2',
          hope: 'h2',
          solution: 'devops-engineering',
        ),
      ]),
    );

    await controller.ensureLoaded();

    expect(controller.engagements, hasLength(1));
    expect(controller.engagements.single.id, 'b');
  });

  test('认不出的状态按待响应', () {
    expect(ConsultationStatusX.parse('flying'), ConsultationStatus.pending);
    expect(ConsultationStatusX.parse(null), ConsultationStatus.pending);
    expect(ConsultationStatusX.parse('resolved'), ConsultationStatus.resolved);
  });

  test('create 带登录令牌与完整 JSON，记住 ETag', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({...body, 'id': '00000000-0000-4000-8000-000000000009'}),
        201,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'etag': '"v1"',
        },
      );
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );

    final created = await repo.create(
      const Consultation(
        id: '',
        question: '新秘书怎么快速弄清职责？',
        hope: '打开清单就知道今天跟进谁',
        solution: 'devops-engineering',
        urgent: true,
        steps: ['列职责'],
      ),
    );

    expect(created.id, '00000000-0000-4000-8000-000000000009');
    expect(requests.single.method, 'POST');
    expect(requests.single.url.path, '/consultations');
    expect(requests.single.headers['Authorization'], 'Bearer qtpat_test');
    expect(
      requests.single.headers['Content-Type'],
      contains('application/json'),
    );
    final sent = jsonDecode(requests.single.body) as Map<String, dynamic>;
    expect(sent['question'], '新秘书怎么快速弄清职责？');
    expect(sent['hope'], '打开清单就知道今天跟进谁');
    expect(sent['solution'], 'devops-engineering');
    expect(sent['urgent'], isTrue);
    expect(sent['steps'], ['列职责']);
    expect(sent['status'], 'pending');
    expect(repo.etagOf(created.id), '"v1"');
  });

  test('get 404 回 null；解放 ETag，update 带 If-Match', () async {
    final ifMatches = <String?>[];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          '{"id":"00000000-0000-4000-8000-000000000001","question":"问题","hope":"期望","status":"pending"}',
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'etag': '"v1"',
          },
        );
      }
      ifMatches.add(request.headers['If-Match'] ?? request.headers['if-match']);
      return http.Response(
        '{"id":"00000000-0000-4000-8000-000000000001","question":"问题","hope":"期望","status":"in_progress"}',
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'etag': '"v2"',
        },
      );
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );

    final fetched = await repo.get('00000000-0000-4000-8000-000000000001');
    expect(fetched?.question, '问题');
    expect(repo.etagOf(fetched!.id), '"v1"');

    final saved = await repo.update(
      fetched.id,
      fetched.copyWith(status: ConsultationStatus.inProgress),
    );
    expect(saved.status, ConsultationStatus.inProgress);
    expect(ifMatches, ['"v1"']);
    expect(repo.etagOf(saved.id), '"v2"');

    final missing = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      client: MockClient((_) async => http.Response('not found', 404)),
    );
    expect(await missing.get('00000000-0000-4000-8000-000000000002'), isNull);
  });

  test('412 冲突抛带状态码的 ConsultationException；force 时不发 If-Match', () async {
    final ifMatches = <String?>[];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          '{"id":"00000000-0000-4000-8000-000000000001","question":"问题","hope":"期望","status":"pending"}',
          200,
          headers: {
            'content-type': 'application/json; charset=utf-8',
            'etag': '"v1"',
          },
        );
      }
      ifMatches.add(request.headers['If-Match'] ?? request.headers['if-match']);
      if (ifMatches.last == '"v1"') {
        return http.Response(
          '{"error":{"code":"precondition_failed","message":"咨询已被其他人修改"}}',
          412,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        '{"id":"00000000-0000-4000-8000-000000000001","question":"问题","hope":"期望","status":"in_progress"}',
        200,
        headers: {
          'content-type': 'application/json; charset=utf-8',
          'etag': '"v2"',
        },
      );
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );
    final fetched = await repo.get('00000000-0000-4000-8000-000000000001');

    await expectLater(
      repo.update(fetched!.id, fetched.copyWith(question: '改过')),
      throwsA(
        isA<ConsultationException>()
            .having((e) => e.status, 'status', 412)
            .having((e) => e.isConflict, 'isConflict', isTrue)
            .having((e) => e.message, 'message', '咨询已被其他人修改'),
      ),
    );

    await repo.update(
      fetched.id,
      fetched.copyWith(question: '改过'),
      force: true,
    );
    expect(ifMatches, ['"v1"', null]);
    expect(repo.etagOf(fetched.id), '"v2"');
  });

  test('delete 走 DELETE /consultations/{id}，带令牌', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response('{"deleted":"x"}', 200);
    });
    final repo = HttpConsultationRepository(
      baseUrl: 'http://provider.test',
      token: 'qtpat_test',
      client: client,
    );

    await repo.delete('00000000-0000-4000-8000-000000000001');

    expect(captured.method, 'DELETE');
    expect(
      captured.url.path,
      '/consultations/00000000-0000-4000-8000-000000000001',
    );
    expect(captured.headers['Authorization'], 'Bearer qtpat_test');
  });

  test('controller 新建插入缓存、更新替换同一条并重排', () async {
    final repo = _FakeRepo([
      const Consultation(
        id: 'b',
        question: '已解决的',
        hope: 'h',
        status: ConsultationStatus.resolved,
      ),
    ]);
    final controller = ConsultationsController(repository: repo);
    await controller.ensureLoaded();

    final created = await controller.create(
      const Consultation(id: 'a', question: '新问题', hope: 'h'),
    );
    expect(controller.items.first.id, 'a');

    await controller.update(created.copyWith(question: '改过的'));
    expect(controller.byId('a')?.question, '改过的');
  });

  test('清单没加载过就新建：回拉全量，不只显示刚建的一条', () async {
    final repo = _FakeRepo([
      const Consultation(id: 'old', question: '旧问题', hope: 'h'),
    ]);
    final controller = ConsultationsController(repository: repo);

    final created = await controller.create(
      const Consultation(id: 'new', question: '新问题', hope: 'h'),
    );

    expect(created.id, 'new');
    expect(
      controller.items.map((item) => item.id),
      containsAll(<String>['old', 'new']),
    );
  });
}
