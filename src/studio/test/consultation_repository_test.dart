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
}
