import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quanttide_consult/quanttide_consult.dart';
import 'package:qtcloud_consult_studio/core/studio_routes.dart';
import 'package:qtcloud_consult_studio/data/consultation_repository.dart';
import 'package:qtcloud_consult_studio/domain/consultation.dart';
import 'package:qtcloud_consult_studio/screens/consultation_detail_screen.dart';
import 'package:qtcloud_consult_studio/state/consultations_controller.dart';
import 'package:qtcloud_consult_studio/state/solutions_controller.dart';

class _FakeConsultationRepo implements ConsultationRepository {
  _FakeConsultationRepo(List<Consultation> items) : _items = [...items];

  final List<Consultation> _items;
  final List<String> deletedIds = [];
  Consultation? lastUpdated;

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
    _items.add(consultation);
    return consultation;
  }

  @override
  Future<Consultation> update(
    String id,
    Consultation consultation, {
    bool force = false,
  }) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _items[index] = consultation;
    }
    lastUpdated = consultation;
    return consultation;
  }

  @override
  Future<void> delete(String id) async {
    deletedIds.add(id);
    _items.removeWhere((item) => item.id == id);
  }
}

class _FakeSolutionRepo implements SolutionRepository {
  _FakeSolutionRepo(this.solutions);

  final List<Solution> solutions;

  @override
  Future<List<Solution>> list({String? parent}) async => solutions;

  @override
  Future<Solution?> get(String id) async {
    for (final solution in solutions) {
      if (solution.id == id) {
        return solution;
      }
    }
    return null;
  }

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
  content:
      '## 处方\n\n1. **跑通仓库**——照手册启动\n2. **写手册**——写清步骤\n\n## 反馈\n\n- [ ] 仓库能跑\n- [ ] 手册能照做\n',
);

Future<(ConsultationsController, SolutionsController)> _controllers(
  _FakeConsultationRepo repo,
) async {
  final consultations = ConsultationsController(repository: repo);
  final solutions = SolutionsController(
    repository: _FakeSolutionRepo([_solution]),
  );
  await consultations.ensureLoaded();
  await solutions.ensureLoaded();
  return (consultations, solutions);
}

void main() {
  testWidgets('待响应选方案并开始实施，逐步勾选、交付、反馈到已解决', (tester) async {
    const item = Consultation(
      id: '00000000-0000-4000-8000-000000000011',
      question: '新秘书怎么快速弄清职责？',
      hope: '打开清单就知道今天跟进谁',
      solution: 'vibe-coding',
    );
    final repo = _FakeConsultationRepo([item]);
    final (consultations, solutions) = await _controllers(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: ConsultationDetailScreen(
          consultation: item,
          consultations: consultations,
          solutions: solutions,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('顾问响应'), findsOneWidget);
    expect(find.text('新员工照着手册把仓库跑起来。'), findsOneWidget);

    await tester.tap(find.byKey(const Key('consultation-adopt-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('consultation-steps-field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('consultation-steps-confirm')));
    await tester.pumpAndSettle();

    expect(repo.lastUpdated?.status, ConsultationStatus.inProgress);
    expect(repo.lastUpdated?.solution, 'vibe-coding');
    expect(repo.lastUpdated?.steps, ['跑通仓库——照手册启动', '写手册——写清步骤']);
    expect(repo.lastUpdated?.checks, [false, false]);
    expect(find.text('提交交付物'), findsOneWidget);
    expect(find.text('跑通仓库——照手册启动'), findsOneWidget);

    // 未勾完就提交交付物会被拦住。
    await tester.tap(find.byKey(const Key('consultation-deliver-button')));
    await tester.pumpAndSettle();
    expect(find.text('请先核对并勾选已完成的步骤'), findsOneWidget);
    expect(find.text('提交交付物'), findsOneWidget);

    await tester.tap(find.byKey(const Key('consultation-step-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('consultation-step-1')));
    await tester.pumpAndSettle();
    expect(repo.lastUpdated?.checks, [true, true]);

    await tester.tap(find.byKey(const Key('consultation-deliver-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('delivery-field')), '权限清单已整理');
    await tester.tap(find.text('提交验证'));
    await tester.pumpAndSettle();

    expect(repo.lastUpdated?.status, ConsultationStatus.verifying);
    expect(repo.lastUpdated?.delivery, '权限清单已整理');
    expect(find.textContaining('权限清单已整理'), findsOneWidget);

    await tester.tap(find.byKey(const Key('consultation-feedback-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('feedback-note-field')),
      '能按清单独立跟进',
    );
    await tester.tap(find.text('提交反馈'));
    await tester.pumpAndSettle();

    expect(repo.lastUpdated?.status, ConsultationStatus.resolved);
    expect(repo.lastUpdated?.feedback.single.result, 'resolved');
    expect(find.text('反馈 · 已解决'), findsOneWidget);
  });

  testWidgets('待响应可直接答复，进入待验证', (tester) async {
    const item = Consultation(
      id: '00000000-0000-4000-8000-000000000012',
      question: '交接怎么确认新人拿到了权限？',
      hope: '接手人能独立打开工作资料并完成一次操作',
    );
    final repo = _FakeConsultationRepo([item]);
    final (consultations, solutions) = await _controllers(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: ConsultationDetailScreen(
          consultation: item,
          consultations: consultations,
          solutions: solutions,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('consultation-reply-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('reply-field')), '按权限核对表逐项确认');
    await tester.tap(find.text('请提问人验证'));
    await tester.pumpAndSettle();

    expect(repo.lastUpdated?.status, ConsultationStatus.verifying);
    expect(repo.lastUpdated?.solution, '');
    expect(repo.lastUpdated?.reply, '按权限核对表逐项确认');
    expect(repo.lastUpdated?.delivery, '按权限核对表逐项确认');
    expect(find.text('顾问回复'), findsOneWidget);
    expect(find.text('反馈效果'), findsOneWidget);
  });

  testWidgets('待验证时验收标准不可再勾选', (tester) async {
    const item = Consultation(
      id: '00000000-0000-4000-8000-000000000013',
      question: '团队备忘能不能做出可试用原型？',
      hope: '同事能独立新建、编辑并找回一条备忘',
      status: ConsultationStatus.verifying,
      solution: 'vibe-coding',
      checks: [true, true],
      delivery: '原型已上线',
    );
    final repo = _FakeConsultationRepo([item]);
    final (consultations, solutions) = await _controllers(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: ConsultationDetailScreen(
          consultation: item,
          consultations: consultations,
          solutions: solutions,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tile = tester.widget<CheckboxListTile>(
      find.byKey(const Key('consultation-step-0')),
    );
    expect(tile.onChanged, isNull);
    expect(find.textContaining('原型已上线'), findsOneWidget);
    expect(find.text('反馈效果'), findsOneWidget);
  });

  testWidgets('实施中可编辑实施清单，勾选按位置保留', (tester) async {
    const item = Consultation(
      id: '00000000-0000-4000-8000-000000000015',
      question: '交接时怎么确认新人拿到了权限？',
      hope: '接手人能独立打开工作资料并完成一次操作',
      status: ConsultationStatus.inProgress,
      solution: 'vibe-coding',
      steps: ['列权限清单', '开通权限'],
      checks: [true, false],
    );
    final repo = _FakeConsultationRepo([item]);
    final (consultations, solutions) = await _controllers(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: ConsultationDetailScreen(
          consultation: item,
          consultations: consultations,
          solutions: solutions,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('consultation-steps-edit-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('consultation-steps-field')),
      '列权限清单\n开通权限\n复核一次操作',
    );
    await tester.tap(find.byKey(const Key('consultation-steps-confirm')));
    await tester.pumpAndSettle();

    expect(repo.lastUpdated?.steps, ['列权限清单', '开通权限', '复核一次操作']);
    expect(repo.lastUpdated?.checks, [true, false, false]);
    expect(find.text('复核一次操作'), findsOneWidget);
  });

  testWidgets('详情页可删除咨询，确认后回到上一页并从缓存移除', (tester) async {
    const item = Consultation(
      id: '00000000-0000-4000-8000-000000000014',
      question: 'ces',
      hope: 'ces',
      background: 'ces',
      urgent: true,
    );
    final repo = _FakeConsultationRepo([item]);
    final (consultations, solutions) = await _controllers(repo);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => StudioRoutes.openConsultationDetail(
                  context,
                  consultation: item,
                  consultations: consultations,
                  solutions: solutions,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('consultation-delete-button')));
    await tester.pumpAndSettle();
    expect(find.text('删除这条咨询？'), findsOneWidget);

    await tester.tap(find.byKey(const Key('consultation-delete-confirm')));
    await tester.pumpAndSettle();

    expect(repo.deletedIds, [item.id]);
    expect(consultations.byId(item.id), isNull);
    expect(find.text('删除这条咨询？'), findsNothing);
    expect(find.text('open'), findsOneWidget);
    expect(find.text('已删除咨询'), findsOneWidget);
  });
}
