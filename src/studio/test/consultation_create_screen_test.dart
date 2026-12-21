import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/core/studio_routes.dart';
import 'package:qtcloud_consult_studio/data/consultation_repository.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/state/consultations_controller.dart';
import 'package:qtcloud_consult_studio/state/solutions_controller.dart';

class _FakeConsultationRepo implements ConsultationRepository {
  _FakeConsultationRepo(List<Consultation> items) : _items = [...items];

  final List<Consultation> _items;
  Consultation? created;
  int createCalls = 0;

  @override
  Future<List<Consultation>> list({String? status, String? solution}) async =>
      _items;

  @override
  Future<Consultation?> get(String id) async {
    for (final item in _items) {
      if (item.id == id) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<Consultation> create(Consultation consultation) async {
    createCalls++;
    created = consultation.copyWith(id: '00000000-0000-4000-8000-000000000021');
    _items.add(created!);
    return created!;
  }

  @override
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  }) async => consultation;

  @override
  Future<void> delete(String id) async {}
}

class _FakeSolutionRepo implements SolutionRepository {
  _FakeSolutionRepo(this.solutions);

  final List<Solution> solutions;

  @override
  Future<List<Solution>> list({String? parent}) async => solutions;

  @override
  Future<Solution?> get(String id) async => null;

  @override
  Future<Solution> create(Solution solution) async => solution;

  @override
  Future<Solution> update(String id, Solution solution) async => solution;

  @override
  Future<void> delete(String id) async {}
}

const _solution = Solution(
  id: '00000000-0000-4000-8000-000000000001',
  name: 'vibe-coding',
  title: 'AI 编程',
  description: '新员工照着手册把仓库跑起来。',
  content: '## 反馈\n\n- [ ] 仓库能跑\n',
);

Future<void> _openCreate(
  WidgetTester tester, {
  required ConsultationsController consultations,
  required SolutionsController solutions,
  String? initialSolution,
  String owner = '',
  void Function(Consultation?)? onClosed,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () async {
                final created = await StudioRoutes.openConsultationCreate(
                  context,
                  consultations: consultations,
                  solutions: solutions,
                  initialSolution: initialSolution,
                  owner: owner,
                );
                onClosed?.call(created);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('填写问题与期望并提交，带意向方案进入待响应', (tester) async {
    final repo = _FakeConsultationRepo([]);
    final consultations = ConsultationsController(repository: repo);
    final solutions = SolutionsController(
      repository: _FakeSolutionRepo([_solution]),
    );
    await solutions.ensureLoaded();
    Consultation? popped;

    await _openCreate(
      tester,
      consultations: consultations,
      solutions: solutions,
      initialSolution: 'vibe-coding',
      owner: 'tester',
      onClosed: (created) => popped = created,
    );

    expect(find.text('提出问题'), findsOneWidget);
    expect(find.text('AI 编程'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('consultation-question-field')),
      '新秘书怎么快速弄清职责？',
    );
    await tester.enterText(
      find.byKey(const Key('consultation-hope-field')),
      '打开清单就知道今天跟进谁',
    );
    await tester.enterText(
      find.byKey(const Key('consultation-background-field')),
      '邮件里散着安排',
    );
    await tester.tap(find.byKey(const Key('consultation-urgent-checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('consultation-create-submit')));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 1);
    expect(repo.created?.question, '新秘书怎么快速弄清职责？');
    expect(repo.created?.hope, '打开清单就知道今天跟进谁');
    expect(repo.created?.background, '邮件里散着安排');
    expect(repo.created?.urgent, isTrue);
    expect(repo.created?.solution, 'vibe-coding');
    expect(repo.created?.owner, 'tester');
    expect(repo.created?.status, ConsultationStatus.pending);
    expect(popped?.id, '00000000-0000-4000-8000-000000000021');
    expect(
      consultations.byId('00000000-0000-4000-8000-000000000021'),
      isNotNull,
    );
  });

  testWidgets('必填校验阻止提交', (tester) async {
    final repo = _FakeConsultationRepo([]);
    final consultations = ConsultationsController(repository: repo);
    final solutions = SolutionsController(
      repository: _FakeSolutionRepo([_solution]),
    );
    await solutions.ensureLoaded();

    await _openCreate(
      tester,
      consultations: consultations,
      solutions: solutions,
    );

    await tester.tap(find.byKey(const Key('consultation-create-submit')));
    await tester.pumpAndSettle();

    expect(find.text('请填写问题'), findsOneWidget);
    expect(find.text('请填写期望'), findsOneWidget);
    expect(repo.createCalls, 0);
  });
}
